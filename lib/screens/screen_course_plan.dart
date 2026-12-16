import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/google_attribution.dart';
import 'package:pj_trip/components/ui/guard_draft.dart';
import 'package:pj_trip/components/ui/plan_fields.dart';
import 'package:pj_trip/components/ui/pin_route_sketch.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/course_plan.dart';
import 'package:pj_trip/domain/day_plan.dart';
import 'package:pj_trip/domain/visit_time.dart';
import 'package:pj_trip/domain/day_route.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_manual_pin.dart';
import 'package:pj_trip/services/course_matcher.dart';
import 'package:pj_trip/services/course_reader.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';
import 'package:pj_trip/services/service_navigation.dart';
import 'package:pj_trip/services/service_search.dart';
import 'package:pj_trip/store/pods_place_view.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:pj_trip/store/map_sdk.dart';
import 'package:pj_trip/utils/geo.dart';
import 'package:pj_trip/utils/route_distance.dart';
import 'package:pj_trip/utils/search_error_message.dart';

PlaceCandidate courseCityFromTravel(ModelTravel travel) => PlaceCandidate(
  title: travel.placeName,
  address: '',
  lat: travel.lat,
  lng: travel.lng,
  bounds: travel.bounds,
);

Future<Map<int, NewPlace>> pickMissingPlaces(
  BuildContext context,
  ModelTravel travel,
  List<ModelPlace> places,
) async {
  final result = await planCourse(
    context,
    course: TravelCourse(
      title: travel.travelName,
      city: travel.placeName,
      days: [
        CourseDay(
          1,
          places.map(
            (p) => CourseStop(
              NewPlace.fromSaved(p),
              time: p.visitTime,
              estimated: p.timeEstimated,
            ),
          ),
        ),
      ],
    ),
    city: courseCityFromTravel(travel),
    allowDays: false,
    linksOnly: true,
  );
  if (result == null) return {};
  return {
    for (final (i, s) in result.stops.indexed)
      if (s.linked) places[i].id: s.place,
  };
}

Future<TravelCourse?> planCourse(
  BuildContext context, {
  required TravelCourse course,
  required PlaceCandidate city,
  bool allowDays = true,
  bool linksOnly = false,
  int initialDays = 1,
  int firstDayNumber = 1,
  int dayLimit = maxTripDays,
  bool allowOriginal = false,
  DateTime? startDate,
}) => Navigator.of(context).push<TravelCourse>(
  MaterialPageRoute(
    builder: (_) => ScreenCoursePlan(
      course: course,
      city: city,
      allowDays: allowDays,
      linksOnly: linksOnly,
      initialDays: initialDays,
      firstDayNumber: firstDayNumber,
      dayLimit: dayLimit,
      allowOriginal: allowOriginal,
      startDate: startDate,
    ),
  ),
);

/// 새 일정과 후보는 여러 날에 나누어 넣을 수 있다.
/// 기존 여행의 링크 보완에서는 행 순서와 방문 기록을 그대로 둔다.
class ScreenCoursePlan extends ConsumerStatefulWidget {
  const ScreenCoursePlan({
    super.key,
    required this.course,
    required this.city,
    this.allowDays = true,
    this.linksOnly = false,
    this.initialDays = 1,
    this.firstDayNumber = 1,
    this.startDate,
    this.dayLimit = maxTripDays,
    this.allowOriginal = false,
  });
  final TravelCourse course;
  final PlaceCandidate city;
  final bool allowDays;
  final bool linksOnly;
  final int initialDays;
  final int firstDayNumber;
  final DateTime? startDate;
  final int dayLimit;
  final bool allowOriginal;
  @override
  ConsumerState<ScreenCoursePlan> createState() => _ScreenCoursePlanState();
}

class _Row {
  _Row(this.stop) : original = stop;
  final CourseStop original;
  CourseStop stop;
  List<MatchOption> options = [];
  MatchOption? chosen;
  GeoPoint? resolved;
  bool manual = false;
  bool tried = false;
  bool get linked => chosen != null || (!manual && stop.linked);
  GeoPoint? get point =>
      chosen?.point ?? resolved ?? (!manual ? stop.place.pin : null);
  CourseStop get output => chosen == null
      ? manual && stop.linked
            ? CourseStop(
                NewPlace.nameOnly(stop.name),
                plan: stop.plan,
                time: stop.time,
                estimated: stop.estimated,
              )
            : stop
      : CourseStop(
          chosen!.link.withName(stop.name),
          plan: stop.plan,
          time: stop.time,
          estimated: stop.estimated,
        );
}

class _ScreenCoursePlanState extends ConsumerState<ScreenCoursePlan> {
  late final _rows = widget.course.stops.map(_Row.new).toList();
  late final CourseMatcher _matcher;
  bool _started = false;
  bool _loading = true;
  bool _running = false;
  int _generation = 0;
  int _total = 0;
  int _done = 0;
  late final int _initialDays =
      widget.allowDays && widget.course.days.length == 1
      ? widget.initialDays.clamp(1, math.min(widget.dayLimit, _rows.length))
      : 1;
  late int _days = _initialDays;
  int? _hotel;
  final _fixedDays = <int, int>{};
  bool _suggest = false;
  String? _error;
  final _pending = <int>{};
  ({List<GeoPoint?> points, int days, int? hotel, CoursePlan? result})?
  _lastPlan;

  // 후보 보관함에서는 첫날이 여행의 2일차 이후일 수 있다.
  String _dayLabel(int relative) {
    final name = AppLocalizations.of(
      context,
    ).dayLabel(widget.firstDayNumber + relative - 1);
    final start = widget.startDate;
    if (start == null) return name;
    final date = DateTime(start.year, start.month, start.day + relative - 1);
    final local = MaterialLocalizations.of(context);
    return '$name · ${local.formatShortDate(date)}';
  }

  CoursePlan? _propose(List<GeoPoint?> points) {
    // 장소별 예약 시각은 이 화면에서 바뀌지 않는다. 위치, 일수, 숙소만
    // 같으면 키보드나 테마 변경 등으로 다시 그릴 때도 기존 순서를 쓴다.
    final previous = _lastPlan;
    if (previous != null &&
        previous.days == _days &&
        previous.hotel == _hotel &&
        listEquals(previous.points, points)) {
      return previous.result;
    }
    final result = planCourseDays(
      stops: _rows.map((r) => r.output).toList(),
      schedule: widget.course.days.single
          .project(
            widget.course.days.single.indices,
            _rows.map((r) => r.output).toList(),
          )
          .schedule,
      points: points,
      days: _days,
      hotel: _hotel,
      fixedDays: _fixedDays,
      startDate: widget.startDate,
    );
    _lastPlan = (points: points, days: _days, hotel: _hotel, result: result);
    return result;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _matcher = CourseMatcher(
      widget.city,
      ref.read(serviceSearchProvider),
      Localizations.localeOf(context).languageCode,
    );
    _load();
  }

  Future<void> _load() async {
    final cache = ref.read(sessionPlaceCacheProvider);
    for (final row in _rows) {
      final link = row.stop.place;
      if (link.providerPlaceId != null) {
        row.resolved = cache
            .get(
              link.provider,
              link.providerPlaceId!,
              languageCode: _matcher.language,
            )
            ?.point;
      }
    }
    final saved = await ref
        .read(travelListProvider.future)
        .onError((_, _) => const <ModelTravel>[]);
    if (!mounted) return;
    _matcher.indexSaved(saved);
    for (final row in _rows.where((r) => !r.linked)) {
      row.options = _matcher.saved(row.stop.name);
    }
    setState(() => _loading = false);
  }

  List<int> get _work {
    final pending = [
      for (final (i, r) in _rows.indexed)
        if ((!r.manual && !r.linked && r.options.isEmpty) ||
            (!widget.linksOnly && r.linked && r.point == null))
          i,
    ];
    // 12개씩 처리할 때 결과 없는 행을 계속 재시도해 뒤쪽 행을 막지 않는다.
    return [
      ...pending.where((i) => !_rows[i].tried),
      ...pending.where((i) => _rows[i].tried),
    ];
  }

  Future<void> _search() async {
    final work = _work;
    if (_running || work.isEmpty) return;
    final tasks = <Object, List<int>>{};
    for (final i in work) {
      final r = _rows[i];
      final link = r.output.place;
      final Object key = r.linked
          ? (link.provider, link.providerPlaceId)
          : matchKey(r.stop.name);
      if (tasks.length < courseSearchBatch || tasks.containsKey(key)) {
        (tasks[key] ??= []).add(i);
      }
    }
    final token = ++_generation;
    bool active() => mounted && token == _generation;
    final l = AppLocalizations.of(context);
    setState(() {
      _running = true;
      _error = null;
      _total = tasks.length;
      _done = 0;
      _pending.addAll(tasks.values.expand((v) => v));
    });
    try {
      for (final group in tasks.values) {
        if (!active()) break;
        final row = _rows[group.first];
        if (row.linked) {
          final p = row.output.place;
          final result = await ref
              .read(placeResolverProvider)
              .resolve(
                ResolveRequest(
                  provider: p.provider,
                  providerPlaceId: p.providerPlaceId,
                  userQuery: p.userQuery,
                  userLabel: p.userLabel,
                  needTitle: false,
                  center: GeoPoint(widget.city.lat, widget.city.lng),
                  languageCode: _matcher.language,
                ),
              );
          if (!active()) break;
          if (result is QuotaExceeded) {
            throw const SearchException(
              'quota',
              failure: SearchFailure.quotaExceeded,
            );
          }
          for (final i in group) {
            _rows[i].resolved = result.point;
            _rows[i].tried = true;
          }
        } else {
          final options = await _matcher.find(row.stop.name);
          if (!active()) break;
          for (final i in group) {
            final item = _rows[i];
            item.options = options;
            item.tried = true;
            item.chosen = _matcher.suggest(item.stop.name, options);
          }
        }
        setState(() {
          _pending.removeAll(group);
          _done++;
        });
      }
    } on SearchException catch (e) {
      if (active()) _error = searchErrorMessage(l, e);
    } catch (_) {
      if (active()) _error = l.searchFailed;
    } finally {
      if (active()) _stop();
    }
  }

  void _stop() => setState(() {
    _generation++;
    _running = false;
    _pending.clear();
  });

  Future<void> _pick(_Row row) async {
    final result = await showModalBottomSheet<({MatchOption? option})>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => _PickLocation(
        row: row,
        matcher: _matcher,
        mapReady: ref.read(mapRetryProvider(_matcher.domestic)) == null,
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      final restore = identical(result.option?.link, row.stop.place);
      row.chosen = restore ? null : result.option;
      row.manual = !restore;
      row.tried = false;
      final link = row.output.place;
      row.resolved = link.providerPlaceId == null
          ? null
          : ref
                .read(sessionPlaceCacheProvider)
                .get(
                  link.provider,
                  link.providerPlaceId!,
                  languageCode: _matcher.language,
                )
                ?.point;
      _suggest = false;
    });
  }

  Future<void> _reviewSaved(List<_Row> rows) async {
    final l = AppLocalizations.of(context);
    final selected = rows.toSet();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          scrollable: true,
          title: Text(l.coursePlanSavedReview(rows.length)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.coursePlanSavedCheck),
              for (final row in rows)
                CheckboxListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: selected.contains(row),
                  title: Text(row.stop.name),
                  subtitle: Text(l.coursePlanSaved(row.options.single.trip!)),
                  onChanged: (value) => update(() {
                    if (value == true) {
                      selected.add(row);
                    } else {
                      selected.remove(row);
                    }
                  }),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.cancel),
            ),
            TextButton(
              key: const ValueKey('connect-reviewed'),
              onPressed: selected.isEmpty
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: Text(l.coursePlanSavedAccept(selected.length)),
            ),
          ],
        ),
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      for (final row in selected) {
        row.chosen = row.options.single;
        row.manual = true;
      }
    });
  }

  Future<void> _finish(CoursePlan? plan) async {
    if (plan != null && plan.conflicts.isNotEmpty) {
      final l = AppLocalizations.of(context);
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: Text(l.timedCourseConfirm),
          content: Text(
            plan.unknown
                ? l.timedUnknown
                : l.timedCourseConflict(
                    plan.conflicts.map(_dayLabel).join(', '),
                  ),
          ),
          actions: [
            TextButton(
              key: const ValueKey('plan-continue'),
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.timedEditOrder),
            ),
            TextButton(
              key: const ValueKey('plan-order-only'),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.timedKeepOrder),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    final cache = ref.read(sessionPlaceCacheProvider);
    for (final r in _rows) {
      r.chosen?.remember(cache, _matcher.language);
    }
    var offset = 0;
    final days = plan == null
        ? [
            for (final d in widget.course.days)
              d.project(d.indices, [
                for (final _ in d.stops) _rows[offset++].output,
              ]),
          ]
        : [
            for (final (i, indices) in plan.days.indexed)
              if (plan.days.length == 1 && _hotel == null)
                widget.course.days.single.project(
                  indices,
                  indices.map((j) => _rows[j].output.afterReorder).toList(),
                )
              else
                CourseDay(i + 1, [
                  for (final (pos, j) in indices.indexed)
                    if (j == _hotel && pos == 0)
                      _rows[j].output.afterReorder.withPlan(
                        const StopPlan(stay: 0),
                      )
                    else if (j == _hotel && _rows[j].output.plan.stay == null)
                      _rows[j].output.afterReorder.withPlan(
                        _rows[j].output.plan.withStay(15),
                      )
                    else
                      _rows[j].output.afterReorder,
                ]),
          ];
    Navigator.pop(context, widget.course.withDays(days));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final linked = _rows.where((r) => r.linked).length;
    final points = [for (final row in _rows) row.point];
    final before = dayRouteMeters(points);
    final canPlan =
        !widget.linksOnly &&
        widget.course.days.length == 1 &&
        _rows.length >= 2 &&
        before != null;
    final proposed = canPlan && _suggest ? _propose(points) : null;
    final work = _work;
    final needsSearch = work.isNotEmpty && _matcher.canSearch;
    final ordered = [
      ..._rows.where((r) => !r.linked),
      ..._rows.where((r) => r.linked),
    ];
    final hasPick = _rows.any(
      (r) =>
          r.chosen != null ||
          (r.manual && r.stop.linked) ||
          r.stop.plan != r.original.plan,
    );
    final saved = _rows
        .where(
          (r) =>
              !r.linked &&
              !r.manual &&
              r.options.length == 1 &&
              r.options.single.trip != null,
        )
        .toList();
    final ready = linked == _rows.length;
    final hotelCandidates = [
      for (final (i, r) in _rows.indexed)
        if (r.stop.time == null) i,
    ];
    final maxDays = math.min(
      math.min(widget.dayLimit, _rows.length - (_hotel == null ? 0 : 1)),
      _hotel == null ? maxTripDays : (maxCourseStops - _rows.length + 1) ~/ 2,
    );
    return GuardDraft<TravelCourse>(
      dirty:
          hasPick ||
          _suggest ||
          _hotel != null ||
          _days != _initialDays ||
          _rows.any((r) => r.tried || r.manual),
      onStop: _running ? _stop : null,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.linksOnly ? l.coursePlanLookUp : l.coursePlanner),
        ),
        body: SafeArea(
          top: false,
          child: _loading
              ? const Center(child: CupertinoActivityIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.s,
                    AppSpacing.screen,
                    AppSpacing.xxl,
                  ),
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.ink,
                        borderRadius: BorderRadius.circular(AppRadius.ticket),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.l),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              widget.city.title,
                              style: AppTextStyles.subStrong.copyWith(
                                color: c.onInk,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              l.coursePlanOverview(linked, _rows.length),
                              style: AppTextStyles.panelTitle.copyWith(
                                color: c.onInk,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.m),
                            LinearProgressIndicator(
                              value: linked / _rows.length,
                              color: c.coral,
                              backgroundColor: c.inkMuted,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.m),
                            Text(
                              ready ? l.coursePlanReady : l.coursePlanPending,
                              style: AppTextStyles.subRegular.copyWith(
                                color: c.onInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.m),
                    if (saved.length > 1) ...[
                      WeakButton(
                        key: const ValueKey('review-saved'),
                        icon: Icons.history,
                        label: l.coursePlanSavedReview(saved.length),
                        onPressed: _running ? null : () => _reviewSaved(saved),
                      ),
                      const SizedBox(height: AppSpacing.s),
                    ],
                    if (needsSearch || _running) ...[
                      Text(
                        l.coursePlanConsent(
                          _matcher.domestic ? 'Kakao' : 'Google',
                        ),
                        style: AppTextStyles.caption.copyWith(color: c.inkSub),
                      ),
                      const SizedBox(height: AppSpacing.s),
                      WeakButton(
                        key: const ValueKey('batch-find'),
                        label: _running
                            ? '${l.coursePlanBusy(_done, _total)}  ·  ${l.coursePlanStop}'
                            : l.coursePlanSearch(
                                math.min(work.length, courseSearchBatch),
                              ),
                        icon: _running
                            ? CupertinoIcons.stop_circle
                            : CupertinoIcons.search,
                        onPressed: _running ? _stop : _search,
                      ),
                    ] else if (!_matcher.canSearch && !ready)
                      Text(
                        l.coursePlanLocal,
                        style: AppTextStyles.subRegular.copyWith(
                          color: c.inkSub,
                        ),
                      ),
                    if (_error != null)
                      Text(
                        _error!,
                        style: AppTextStyles.subRegular.copyWith(
                          color: c.danger,
                        ),
                      ),
                    if (!_matcher.domestic &&
                        _rows.any((r) => r.chosen?.result != null))
                      const GoogleAttribution(),
                    if (canPlan) ...[
                      SwitchListTile.adaptive(
                        key: const ValueKey('plan-order'),
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l.coursePlanOrder,
                          style: AppTextStyles.headline,
                        ),
                        subtitle: Text(
                          proposed == null
                              ? l.coursePlanOriginal
                              : _days == 1 && _hotel == null
                              ? l.coursePlanDistance(
                                  '${routeDistance(before)} → ${routeDistance(proposed.meters)}',
                                )
                              : l.coursePlanDistance(
                                  routeDistance(proposed.meters),
                                ),
                        ),
                        value: _suggest,
                        onChanged: (value) => setState(() => _suggest = value),
                      ),
                      if (_suggest && proposed == null && _fixedDays.isNotEmpty)
                        TextButton(
                          onPressed: () => setState(() {
                            _fixedDays.clear();
                            _lastPlan = null;
                          }),
                          child: Text(l.resetBookingDays),
                        ),
                      if (proposed != null) ...[
                        if (proposed.checked)
                          Text(
                            proposed.unknown
                                ? l.timedUnknown
                                : proposed.conflicts.isEmpty
                                ? l.timedCourse
                                : l.timedCourseConflict(
                                    proposed.conflicts
                                        .map(_dayLabel)
                                        .join(', '),
                                  ),
                            style: AppTextStyles.subStrong.copyWith(
                              color: proposed.conflicts.isEmpty
                                  ? c.coralText
                                  : c.danger,
                            ),
                          ),
                        if (proposed.adjustedForHours)
                          Text(
                            l.planOpenDays,
                            style: AppTextStyles.subStrong.copyWith(
                              color: c.ink,
                            ),
                          ),
                        if (proposed.uncheckedDays)
                          Text(
                            l.unverifiedClosedDays,
                            style: AppTextStyles.caption.copyWith(
                              color: c.inkSub,
                            ),
                          ),
                        if (_hotel != null)
                          Text(
                            l.timedCourseHotel,
                            style: AppTextStyles.caption.copyWith(
                              color: c.inkSub,
                            ),
                          ),
                        if ((_hotel != null || _days > 1) &&
                            !widget.course.days.single.schedule.isEmpty)
                          Text(
                            l.planDayCopyReset,
                            style: AppTextStyles.subStrong.copyWith(
                              color: c.coralText,
                            ),
                          ),
                        if (widget.allowDays && maxDays > 1)
                          Row(
                            children: [
                              Expanded(child: Text(l.coursePlanTripDays)),
                              IconButton(
                                tooltip: l.decreaseDay,
                                onPressed: _days <= 1
                                    ? null
                                    : () => setState(() {
                                        _days--;
                                        _fixedDays.removeWhere(
                                          (k, v) => v > _days,
                                        );
                                        _lastPlan = null;
                                      }),
                                icon: const Icon(CupertinoIcons.minus_circle),
                              ),
                              Text(
                                l.tripDayCount(_days),
                                style: AppTextStyles.subStrong,
                              ),
                              IconButton(
                                tooltip: l.increaseDay,
                                onPressed: _days >= maxDays
                                    ? null
                                    : () => setState(() => _days++),
                                icon: const Icon(CupertinoIcons.plus_circle),
                              ),
                            ],
                          ),
                        if (widget.allowDays &&
                            hotelCandidates.isNotEmpty &&
                            _days < _rows.length &&
                            _rows.length + 2 * _days - 1 <= maxCourseStops)
                          DropdownButtonFormField<int>(
                            initialValue: _hotel ?? -1,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: l.coursePlanLodge,
                            ),
                            items: [
                              DropdownMenuItem(
                                value: -1,
                                child: Text(l.coursePlanNoLodge),
                              ),
                              for (final i in hotelCandidates)
                                DropdownMenuItem(
                                  value: i,
                                  child: Text(
                                    '${i + 1}  ${_rows[i].stop.name}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (id) =>
                                setState(() => _hotel = id == -1 ? null : id),
                          ),
                        if (_days > 1)
                          for (final (i, r) in _rows.indexed)
                            if (r.stop.appointment != null)
                              DropdownButtonFormField<int>(
                                key: ValueKey(
                                  'booking-day-$i-$_days-${_fixedDays[i]}',
                                ),
                                isExpanded: true,
                                initialValue: _fixedDays[i] ?? 0,
                                decoration: InputDecoration(
                                  labelText:
                                      '${r.stop.appointment} · ${r.stop.name}',
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: 0,
                                    child: Text(l.bookingAuto),
                                  ),
                                  for (var d = 1; d <= _days; d++)
                                    DropdownMenuItem(
                                      value: d,
                                      child: Text(l.bookingFixed(_dayLabel(d))),
                                    ),
                                ],
                                onChanged: (day) => setState(() {
                                  if (day == null || day == 0) {
                                    _fixedDays.remove(i);
                                  } else {
                                    _fixedDays[i] = day;
                                  }
                                  _lastPlan = null;
                                }),
                              ),
                        if (_rows.any((r) => r.stop.appointment != null))
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.s),
                            child: Text(
                              l.coursePlanTimeNote,
                              style: AppTextStyles.caption.copyWith(
                                color: c.inkSub,
                              ),
                            ),
                          ),
                        if (_rows.any((r) => r.stop.estimated))
                          Text(
                            l.paceRecalculate,
                            style: AppTextStyles.caption.copyWith(
                              color: c.inkSub,
                            ),
                          ),
                        for (final (d, ids) in proposed.days.indexed)
                          _previewDay(d, ids, l, c, proposed.starts[d]),
                      ],
                    ] else if (!widget.linksOnly &&
                        _rows.length > 1 &&
                        widget.course.days.length == 1)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.s),
                        child: Text(
                          ready ? l.coursePlanNoCoords : l.coursePlanDone,
                          style: AppTextStyles.caption.copyWith(
                            color: c.inkSub,
                          ),
                        ),
                      ),
                    if (proposed == null) ...[
                      const SizedBox(height: AppSpacing.l),
                      Material(
                        color: c.ticket,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            for (final r in ordered)
                              _tile(r, _rows.indexOf(r), l, c),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.s,
            AppSpacing.screen,
            AppSpacing.l,
          ),
          child: PrimaryButton(
            key: const ValueKey('batch-apply'),
            label: proposed == null
                ? l.coursePlanUse
                : l.coursePlanUseRoute(_days),
            onPressed:
                _running ||
                    _loading ||
                    (_suggest && proposed == null) ||
                    (!widget.allowOriginal && !hasPick && proposed == null)
                ? null
                : () => _finish(proposed),
          ),
        ),
      ),
    );
  }

  Future<void> _duration(_Row row) async {
    final s = row.output;
    final link = s.place;
    final next = await editStopPlan(
      context,
      name: s.name,
      initial: s.plan,
      editStay: true,
      viewUri: PlaceLinkTarget(
        provider: link.provider,
        providerPlaceId: link.providerPlaceId,
        pin: link.pin,
        label: s.name,
      ).viewUri,
    );
    if (!mounted || next == null) return;
    setState(() {
      final stop = row.stop;
      row.stop = CourseStop(
        stop.place,
        time: stop.time,
        estimated: stop.estimated,
        fallbackName: stop.fallbackName,
        plan: next,
      );
      _lastPlan = null;
    });
  }

  Widget _previewDay(
    int day,
    List<int> ids,
    AppLocalizations l,
    AppColors c,
    int? first,
  ) {
    final meters = dayRouteMeters([for (final id in ids) _rows[id].point]);
    final pins = [
      for (final id in ids)
        if (_rows[id].output.place.pin case final point?) point,
    ];
    return Padding(
      key: ValueKey('day-preview-$day'),
      padding: const EdgeInsets.only(top: AppSpacing.l),
      child: Material(
        color: c.ticket,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.m),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.s,
                runSpacing: AppSpacing.s,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.ink,
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.m,
                        vertical: AppSpacing.xs,
                      ),
                      child: Text(
                        _dayLabel(day + 1),
                        style: AppTextStyles.subStrong.copyWith(color: c.onInk),
                      ),
                    ),
                  ),
                  if (meters != null)
                    Text(
                      l.coursePlanWaypoints(ids.length, routeDistance(meters)),
                      style: AppTextStyles.subRegular.copyWith(color: c.inkSub),
                    ),
                ],
              ),
            ),
            if (first != null &&
                first < 1440 &&
                _rows[ids.first].stop.appointment == null)
              Padding(
                padding: const EdgeInsets.only(
                  left: AppSpacing.m,
                  bottom: AppSpacing.s,
                ),
                child: Text(
                  l.timedStartBy(visitClock(first)),
                  style: AppTextStyles.subStrong.copyWith(color: c.coralText),
                ),
              ),
            if (pins.length == ids.length && ids.length > 1)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
                child: PinRouteSketch(
                  points: pins,
                  suggested: true,
                  height: 108,
                ),
              ),
            for (final (i, id) in ids.indexed)
              ListTile(
                key: ValueKey('preview-$day-$i'),
                leading: CircleAvatar(
                  radius: 13,
                  backgroundColor: c.ink,
                  foregroundColor: c.onInk,
                  child: Text(
                    '${i + 1}',
                    style: AppTextStyles.subStrong.copyWith(color: c.onInk),
                  ),
                ),
                minLeadingWidth: 26,
                title: Text(_rows[id].stop.name, style: AppTextStyles.rowTitle),
                subtitle: id == _hotel && i == 0
                    ? null
                    : Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: () => _duration(_rows[id]),
                          key: ValueKey('course-stay-$day-$i'),
                          icon: const Icon(CupertinoIcons.clock, size: 14),
                          label: Text(
                            [
                              l.paceVisit(
                                _rows[id].stop.plan.stay ??
                                    (id == _hotel ? 15 : 30),
                              ),
                              if (_rows[id].stop.plan.hasHours)
                                describeHours(context, _rows[id].stop.plan),
                            ].join(' · '),
                          ),
                        ),
                      ),
                trailing: id == _hotel
                    ? Text(
                        l.coursePlanHotel,
                        style: AppTextStyles.subStrong.copyWith(
                          color: c.coralText,
                        ),
                      )
                    : _rows[id].stop.appointment == null
                    ? const Icon(CupertinoIcons.chevron_forward, size: 16)
                    : Text(
                        _rows[id].stop.appointment!,
                        style: AppTextStyles.monoTime.copyWith(
                          color: c.coralText,
                        ),
                      ),
                onTap: () => _pick(_rows[id]),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tile(_Row row, int index, AppLocalizations l, AppColors c) {
    final pick = row.chosen;
    final subtitle = pick?.result != null
        ? [
            pick!.result!.title,
            pick.result!.address,
          ].where((s) => s.isNotEmpty).join(' · ')
        : pick?.trip != null
        ? l.coursePlanSaved(pick!.trip!)
        : row.linked
        ? (row.tried && row.point == null
              ? l.coursePlanNotFound
              : l.coursePlanReviewPin)
        : row.manual
        ? l.coursePlanNameOnly
        : row.options.isNotEmpty
        ? l.coursePlanChoose(row.options.length)
        : row.tried
        ? l.coursePlanNotFound
        : l.coursePlanSelect;
    final target = row.output.place;
    final uri = PlaceLinkTarget(
      provider: target.provider,
      providerPlaceId: target.providerPlaceId,
      pin: target.pin,
      label: row.stop.name,
    ).viewUri;
    return ListTile(
      key: ValueKey('batch-row-$index'),
      leading: _pending.contains(index)
          ? const CupertinoActivityIndicator()
          : Icon(
              row.linked
                  ? CupertinoIcons.checkmark_circle_fill
                  : CupertinoIcons.location,
              color: row.linked ? c.ink : c.coralText,
            ),
      title: Text(
        '${index + 1}. ${row.stop.name}',
        style: AppTextStyles.rowTitle,
      ),
      subtitle: Text(
        subtitle,
        style: AppTextStyles.caption.copyWith(
          color: row.linked ? c.inkSub : c.coralText,
        ),
      ),
      trailing: row.linked && uri != null
          ? IconButton(
              tooltip: l.openInMap,
              icon: const Icon(CupertinoIcons.arrow_up_right_square, size: 18),
              onPressed: _running
                  ? null
                  : () async {
                      if (!await openMapUri(uri) && mounted) {
                        showAppSnackBar(
                          context,
                          l.directionsFailed,
                          isError: true,
                        );
                      }
                    },
            )
          : const Icon(CupertinoIcons.chevron_forward, size: 16),
      onTap: _running ? null : () => _pick(row),
    );
  }
}

class _PickLocation extends StatefulWidget {
  const _PickLocation({
    required this.row,
    required this.matcher,
    required this.mapReady,
  });
  final _Row row;
  final CourseMatcher matcher;
  final bool mapReady;
  @override
  State<_PickLocation> createState() => _PickLocationState();
}

class _PickLocationState extends State<_PickLocation> {
  late final _input = TextEditingController(text: widget.row.stop.name);
  late List<MatchOption> _options = widget.row.options;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _input.text.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final found = await widget.matcher.find(_input.text);
      if (!mounted) return;
      _options = found;
      if (found.isEmpty) _error = l.noSearchResults;
    } on SearchException catch (e) {
      if (mounted) _error = searchErrorMessage(l, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _manual() async {
    final city = widget.matcher.city;
    final result = await Navigator.push<NewPlace>(
      context,
      MaterialPageRoute(
        builder: (_) => ScreenManualPinHook(
          travel: ModelTravel(
            id: 0,
            travelName: city.title,
            placeName: city.title,
            lat: city.lat,
            lng: city.lng,
            bounds: city.bounds,
          ),
        ),
      ),
    );
    if (result?.pin != null && mounted) {
      Navigator.pop(context, (option: MatchOption(link: result!)));
    } else if (result != null && mounted) {
      await _enterPosition();
    }
  }

  Future<void> _enterPosition() async {
    final l = AppLocalizations.of(context);
    final name = widget.row.stop.name;
    var raw = '';
    var invalid = false;
    final place = await showDialog<NewPlace>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) {
          void confirm() {
            final value = pastedMapPosition(raw, name);
            final point = value?.pin;
            final domestic = widget.matcher.domestic;
            if (value == null ||
                !CourseStop(value).compatibleWith(domestic) ||
                (point != null &&
                    isInKorea(point.lat, point.lng) != domestic)) {
              update(() => invalid = true);
              return;
            }
            Navigator.pop(ctx, value);
          }

          return AlertDialog(
            scrollable: true,
            title: Text(name),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.coursePinHelp, style: AppTextStyles.subRegular),
                const SizedBox(height: AppSpacing.m),
                TextField(
                  key: const ValueKey('pin-input'),
                  autofocus: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (text) => raw = text,
                  onSubmitted: (_) => confirm(),
                  decoration: InputDecoration(
                    hintText: l.coursePinPlaceholder,
                    errorMaxLines: 4,
                    errorText: invalid ? l.coursePinInvalid : null,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l.cancel),
              ),
              TextButton(
                key: const ValueKey('pin-confirm'),
                onPressed: confirm,
                child: Text(l.coursePinConnect),
              ),
            ],
          );
        },
      ),
    );
    if (place != null && mounted) {
      Navigator.pop(context, (option: MatchOption(link: place)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = AppColors.of(context);
    return BotSheetFrame(
      child: ListView(
        shrinkWrap: true,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          Text(widget.row.stop.name, style: AppTextStyles.title),
          const SizedBox(height: AppSpacing.m),
          if (widget.row.stop.linked)
            TextButton.icon(
              onPressed: _busy
                  ? null
                  : () => Navigator.pop(context, (
                      option: MatchOption(link: widget.row.stop.place),
                    )),
              icon: const Icon(CupertinoIcons.arrow_uturn_left),
              label: Text(l.coursePlanInput),
            ),
          if (widget.matcher.canSearch)
            TextField(
              controller: _input,
              maxLength: 100,
              enabled: !_busy,
              decoration: InputDecoration(
                labelText: l.coursePlanFindOther,
                counterText: '',
                suffixIcon: _busy
                    ? const CupertinoActivityIndicator()
                    : IconButton(
                        tooltip: l.searchPlace,
                        icon: const Icon(CupertinoIcons.search),
                        onPressed: _submit,
                      ),
              ),
              onSubmitted: (_) => _submit(),
              textInputAction: TextInputAction.search,
            ),
          if (_error != null)
            Text(
              _error!,
              style: AppTextStyles.subRegular.copyWith(color: c.danger),
            ),
          if (!widget.matcher.domestic && _options.any((o) => o.result != null))
            const GoogleAttribution(),
          for (final (i, item) in _options.indexed)
            ListTile(
              key: ValueKey('match-option-$i'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                item.result?.title ??
                    item.link.userLabel ??
                    widget.row.stop.name,
              ),
              subtitle: Text(
                item.trip != null
                    ? l.coursePlanSaved(item.trip!)
                    : item.result!.address,
              ),
              selected: item.identity == widget.row.chosen?.identity,
              trailing: IconButton(
                tooltip: l.openInMap,
                icon: const Icon(CupertinoIcons.map),
                onPressed: () async {
                  final url = PlaceLinkTarget(
                    provider: item.link.provider,
                    providerPlaceId: item.link.providerPlaceId,
                    pin: item.link.pin,
                    label: widget.row.stop.name,
                  ).viewUri;
                  if (!await openMapUri(url) && context.mounted) {
                    showAppSnackBar(context, l.directionsFailed, isError: true);
                  }
                },
              ),
              onTap: _busy
                  ? null
                  : () => Navigator.pop(context, (option: item)),
            ),
          if (widget.mapReady)
            TextButton.icon(
              key: const ValueKey('pick-pin'),
              onPressed: _busy ? null : _manual,
              icon: const Icon(CupertinoIcons.pin),
              label: Text(l.coursePlanManual),
            ),
          TextButton.icon(
            key: const ValueKey('paste-pin'),
            onPressed: _busy ? null : _enterPosition,
            icon: const Icon(CupertinoIcons.link),
            label: Text(l.coursePinPaste),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => Navigator.pop(context, (option: null as MatchOption?)),
            child: Text(l.coursePlanNameOnly),
          ),
        ],
      ),
    );
  }
}
