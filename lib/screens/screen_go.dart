import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_departure.dart';
import 'package:pj_trip/components/ui/bot_sheet_meeting.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/store/pods_place_view.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/departure.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/remaining_route.dart';
import 'package:pj_trip/domain/trip_pace.dart';
import 'package:pj_trip/domain/trip_recap.dart';
import 'package:pj_trip/screens/screen_story.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_journal.dart';
import 'package:pj_trip/screens/review_delay.dart';
import 'package:pj_trip/screens/screen_course_plan.dart';
import 'package:pj_trip/services/service_navigation.dart';
import 'package:pj_trip/services/trip_location.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/utils/route_distance.dart';
import 'package:pj_trip/utils/trip_label.dart';

/// 도착과 방문은 다르다. 사용자가 방문을 누르기 전에는 길찾기나
/// 위치 조회만으로 일기에 기록하거나 순서를 저장하지 않는다.
class ScreenGo extends ConsumerStatefulWidget {
  const ScreenGo({
    super.key,
    required this.travelId,
    required this.tripId,
    required this.points,
    required this.onSelected,
    this.initialId,
    this.locate = locateOnce,
  });
  final int travelId;
  final int tripId;
  final Map<int, GeoPoint> points;
  final ValueChanged<int?> onSelected;
  final int? initialId;
  final Future<GeoPoint> Function() locate;

  @override
  ConsumerState<ScreenGo> createState() => _ScreenGoState();
}

class _ScreenGoState extends ConsumerState<ScreenGo>
    with WidgetsBindingObserver {
  late int? _choice = widget.initialId;
  bool _saving = false;
  bool _finding = false;
  String? _warning;
  RemainingRoute? _plan;
  ({ModelTrip before, ModelTrip after})? _undo;
  // GPS는 비교 직후 버리고 이 화면에 필요한 도보 추정치만 잠시 남긴다.
  Map<int, int> _walks = {};
  ModelTrip? _walkDay;
  int _request = 0;
  AppLocalizations get l => AppLocalizations.of(context);
  AppColors get c => AppColors.of(context);
  bool get _busy => _saving || _finding;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && mounted) {
      setState(() {
        _request++;
        _finding = false;
        _walks = {};
        _plan = null;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _select(int? id) {
    _choice = id;
    widget.onSelected(id);
  }

  Future<void> _visit(ModelTrip day, ModelPlace place) async {
    if (_busy) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(currentTravelProvider.notifier)
          .setVisited(day.id, place.id, !place.visited);
      if (!mounted) return;
      _plan = null;
      _undo = null;
      _walks = {};
      _warning = null;
      _select(place.visited ? place.id : null);
    } catch (_) {
      if (mounted) showAppSnackBar(context, l.errorOccurred, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _connect(
    ModelTravel travel,
    ModelTrip day,
    ModelPlace current,
  ) async {
    final links = await pickMissingPlaces(context, travel, [current]);
    if (!mounted || links.isEmpty) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(currentTravelProvider.notifier)
          .connectMissingPlaces(day, links);
      _plan = null;
      _walks = {};
      _warning = null;
    } catch (error) {
      if (mounted) {
        showAppSnackBar(
          context,
          error is StaleDayRoute ? l.routeStale : l.errorOccurred,
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  GeoPoint? _point(ModelPlace place) {
    final known = place.pin ?? widget.points[place.id];
    if (known != null || place.providerPlaceId == null) return known;
    return ref
        .read(sessionPlaceCacheProvider)
        .get(
          place.provider,
          place.providerPlaceId!,
          languageCode: Localizations.localeOf(context).languageCode,
        )
        ?.point;
  }

  Future<void> _locate(ModelTrip day) async {
    if (_busy) return;
    final request = ++_request;
    bool active() => mounted && request == _request;
    setState(() {
      _finding = true;
      _warning = null;
      _plan = null;
      _walks = {};
    });
    try {
      final here = await widget.locate();
      if (!active()) return;
      final travel = ref.read(currentTravelProvider);
      final now = DateTime.now();
      final proposal = remainingRoute(
        day,
        {
          for (final p in day.places)
            if (_point(p) case final point?) p.id: point,
        },
        here,
        weekday: travel?.dateOfTrip(day.tripOrder)?.weekday,
        departure: travel?.dayIndexOn(now) == day.tripOrder - 1
            ? now.hour * 60 + now.minute
            : null,
      );
      _plan = proposal;
      _walkDay = day;
      if (proposal == null) _warning = l.goNeedsOthers;
      for (final p in day.places.where((p) => !p.visited)) {
        final walk = approximateWalk(here, _point(p));
        if (walk != null) _walks[p.id] = walk.minutes;
      }
    } on TripLocationError catch (e) {
      if (!active()) return;
      _warning = switch (e) {
        TripLocationError.disabled => l.goDisabled,
        TripLocationError.denied => l.goDenied,
        TripLocationError.blocked => l.goBlocked,
        TripLocationError.unavailable => l.goUnavailable,
      };
    } catch (_) {
      if (active()) _warning = l.goUnavailable;
    } finally {
      if (active()) setState(() => _finding = false);
    }
  }

  Future<void> _apply(
    ModelTrip expected,
    ModelTrip target, {
    bool undo = false,
  }) async {
    if (_busy) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(currentTravelProvider.notifier)
          .applyDayRoute(expected, target);
      if (!mounted) return;
      _select(null);
      _undo = undo ? null : (before: expected, after: target);
      _plan = null;
      _walkDay = target;
      showAppSnackBar(context, undo ? l.routeRestored : l.routeApplied);
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          e is StaleDayRoute ? l.routeStale : l.errorOccurred,
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delay(ModelTravel travel, ModelTrip day) async {
    if (_busy) return;
    setState(() => _saving = true);
    try {
      final notifier = ref.read(currentTravelProvider.notifier);
      final changed = await reviewDelay(
        context,
        travel: travel,
        day: day,
        points: {
          for (final p in day.places)
            if (_point(p) case final point?) p.id: point,
        },
        save: notifier.saveSchedule,
        move: notifier.applyPaceMove,
      );
      if (changed && mounted) {
        _plan = null;
        _undo = null;
        _walks = {};
        _warning = null;
        _select(null);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final travel = ref.watch(currentTravelProvider);
    final day = travel?.trips
        .where((day) => day.id == widget.tripId)
        .firstOrNull;
    if (travel == null ||
        travel.id != widget.travelId ||
        day == null ||
        day.places.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l.routeStale)),
      );
    }
    final numbers = {for (final (i, p) in day.places.indexed) p.id: i + 1};
    String label(ModelPlace p) =>
        p.userGivenName ?? l.placeLabel(numbers[p.id]!);
    final remaining = day.places.where((p) => !p.visited).toList();
    final seen = day.places.where((p) => p.visited).toList();
    final current =
        remaining.where((p) => p.id == _choice).firstOrNull ??
        remaining.firstOrNull;
    final recap = current == null ? TripRecap(travel, DateTime.now()) : null;
    final uri = current == null
        ? null
        : PlaceLinkTarget.ofPlace(
            current,
            fallbackLabel: label(current),
          ).directionsUri;
    final map = uri?.host == 'map.kakao.com' ? l.goDomestic : l.goAbroad;
    final order = _plan?.original.sameRoute(day) == true ? _plan : null;
    final undo = _undo?.after.sameRoute(day) == true ? _undo : null;
    final walk = _walkDay?.sameRoute(day) == true ? _walks[current?.id] : null;
    final time = current?.appointment;
    final canLink =
        current?.provider == PlaceProvider.unlinked &&
        current?.userGivenName != null;
    final leave = walk == null || time == null
        ? null
        : calculateDeparture(
            appointment: time,
            travelMinutes: walk,
            bufferMinutes: 10,
          );
    final hasRoute = remaining.every((p) => _point(p) != null);
    final dayLabel = formatTripLabel(
      dayLabel: l.dayLabel(day.tripOrder),
      date: travel.dateOfTrip(day.tripOrder),
      localeName: l.localeName,
    );

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.goMode),
          actions: [
            IconButton(
              icon: const Icon(CupertinoIcons.book),
              tooltip: l.journalName,
              onPressed: _busy
                  ? null
                  : () => openTravelJournal(context, travel, tripId: day.id),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.s,
              AppSpacing.screen,
              AppSpacing.xxl,
            ),
            children: [
              Text(
                travel.travelName,
                style: AppTextStyles.panelTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.s),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: AppSpacing.s,
                children: [
                  Text(dayLabel, style: AppTextStyles.subStrong),
                  Text(
                    l.goCount(seen.length, day.places.length),
                    style: AppTextStyles.subStrong.copyWith(color: c.inkSub),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s),
              LinearProgressIndicator(
                value: seen.length / day.places.length,
                color: c.coral,
                backgroundColor: c.line,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              const SizedBox(height: AppSpacing.l),
              Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: c.ink,
                  borderRadius: BorderRadius.circular(AppRadius.feature),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (current == null) ...[
                      Icon(
                        CupertinoIcons.check_mark_circled_solid,
                        color: c.onInk,
                        size: 36,
                      ),
                      const SizedBox(height: AppSpacing.s),
                      Text(
                        l.goComplete,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.title.copyWith(color: c.onInk),
                      ),
                      Text(
                        recap != null && recap.finished
                            ? l.recapProgress(recap.planned, recap.visited)
                            : l.goReady,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.body.copyWith(color: c.onInk),
                      ),
                      const SizedBox(height: AppSpacing.m),
                      if (recap != null && recap.finished) ...[
                        WeakButton(
                          key: const ValueKey('go-recap'),
                          label: l.storyTitle,
                          icon: CupertinoIcons.book,
                          onPressed: _busy
                              ? null
                              : () async {
                                  final id = await Navigator.push<int>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          ScreenStory(travelId: travel.id),
                                    ),
                                  );
                                  if (id != null && context.mounted) {
                                    await openTravelJournal(
                                      context,
                                      travel,
                                      tripId: id,
                                    );
                                  }
                                },
                        ),
                        const SizedBox(height: AppSpacing.s),
                      ],
                      WeakButton(
                        label: l.journalWrite,
                        onPressed: _busy
                            ? null
                            : () => openTravelJournal(
                                context,
                                travel,
                                tripId: day.id,
                              ),
                      ),
                    ] else ...[
                      Text(
                        [
                          l.goNext,
                          if (current.displayTime != null) current.displayTime!,
                        ].join('   ·   '),
                        style: AppTextStyles.subStrong.copyWith(color: c.onInk),
                      ),
                      const SizedBox(height: AppSpacing.s),
                      Text(
                        label(current),
                        key: const ValueKey('go-destination'),
                        style: AppTextStyles.largeTitle.copyWith(
                          color: c.onInk,
                        ),
                      ),
                      if (walk != null) ...[
                        const SizedBox(height: AppSpacing.s),
                        Text(
                          l.goEstimate(walk),
                          style: AppTextStyles.subRegular.copyWith(
                            color: c.onInk,
                          ),
                        ),
                        if (leave != null)
                          Text(
                            leave.previousDay
                                ? l.leavePrevDay(leave.clock)
                                : l.goLeave(leave.clock),
                            style: AppTextStyles.subStrong.copyWith(
                              color: c.onInk,
                            ),
                          ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      FilledButton.icon(
                        key: const ValueKey('go-directions'),
                        style: FilledButton.styleFrom(
                          backgroundColor: c.onInk,
                          foregroundColor: c.ink,
                          minimumSize: const Size(
                            0,
                            AppSizes.primaryButtonHeight,
                          ),
                          maximumSize: Size.infinite,
                        ),
                        onPressed: _busy
                            ? null
                            : () async {
                                if (uri == null) {
                                  _select(current.id);
                                  if (canLink) {
                                    await _connect(travel, day, current);
                                    return;
                                  }
                                  Navigator.pop(context);
                                  return;
                                }
                                if (!await openMapUri(uri) && context.mounted) {
                                  showAppSnackBar(
                                    context,
                                    l.directionsFailed,
                                    isError: true,
                                  );
                                }
                              },
                        icon: Icon(
                          uri == null
                              ? CupertinoIcons.map
                              : CupertinoIcons.arrow_turn_up_right,
                        ),
                        label: Text(
                          uri == null
                              ? (canLink ? l.goFind : l.goShow)
                              : l.goDirections(map),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s),
                      OutlinedButton.icon(
                        key: const ValueKey('go-visit'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: c.onInk,
                          backgroundColor: Colors.transparent,
                          minimumSize: const Size(0, 52),
                          maximumSize: Size.infinite,
                          side: BorderSide(
                            color: c.onInk.withValues(alpha: .48),
                          ),
                        ),
                        label: Text(l.goVisit, textAlign: TextAlign.center),
                        icon: const Icon(CupertinoIcons.checkmark_alt),
                        onPressed: _busy ? null : () => _visit(day, current),
                      ),
                    ],
                  ],
                ),
              ),

              if (current != null) ...[
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: AppSpacing.xs,
                  children: [
                    TextButton.icon(
                      key: const ValueKey('go-delay'),
                      label: Text(l.delayTitle),
                      icon: const Icon(CupertinoIcons.timer, size: 18),
                      onPressed: _busy ? null : () => _delay(travel, day),
                    ),
                    if (time != null)
                      TextButton.icon(
                        icon: const Icon(CupertinoIcons.clock, size: 17),
                        label: Text(l.goCheckLeave),
                        onPressed: _busy
                            ? null
                            : () => showDepartureSheet(
                                context,
                                stops: [current],
                                target: 0,
                              ),
                      ),
                    TextButton.icon(
                      icon: const Icon(CupertinoIcons.person_2, size: 18),
                      label: Text(l.meetingAction),
                      onPressed: _busy
                          ? null
                          : () => showMeetingNotice(
                              context,
                              travel: travel,
                              placeId: current.id,
                              onSchedule: ref
                                  .read(currentTravelProvider.notifier)
                                  .saveSchedule,
                              onSaveTimes: ref
                                  .read(currentTravelProvider.notifier)
                                  .updateDayTimes,
                            ),
                    ),
                  ],
                ),
                if (hasRoute || _point(current) != null) ...[
                  WeakButton(
                    key: const ValueKey('go-here'),
                    icon: CupertinoIcons.location_fill,
                    label: hasRoute && remaining.length > 1
                        ? l.goNow
                        : l.goHereToStop,
                    isLoading: _finding,
                    onPressed: _busy ? null : () => _locate(day),
                  ),
                  const SizedBox(height: AppSpacing.s),
                  Text(
                    l.goPrivacy,
                    style: AppTextStyles.caption.copyWith(color: c.inkSub),
                  ),
                ] else
                  Text(
                    l.goMissing,
                    style: AppTextStyles.caption.copyWith(color: c.inkSub),
                  ),
                if (_warning != null)
                  Text(
                    _warning!,
                    style: AppTextStyles.subRegular.copyWith(color: c.danger),
                  ),
                if (order != null && order.changed) ...[
                  const SizedBox(height: AppSpacing.m),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.l),
                    decoration: BoxDecoration(
                      color: c.ticket,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l.goCurrent,
                          style: AppTextStyles.subRegular.copyWith(
                            color: c.inkSub,
                          ),
                        ),
                        Text(
                          '${routeDistance(order.before)} → ${routeDistance(order.after)}',
                          style: AppTextStyles.title,
                        ),
                        const SizedBox(height: AppSpacing.s),
                        Text(
                          [
                            l.goStart,
                            ...order.day.places
                                .where((p) => !p.visited)
                                .map(label),
                          ].join(' → '),
                          style: AppTextStyles.body,
                        ),
                        Text(
                          order.checked ? l.timedWalkHint : l.goKeep,
                          style: AppTextStyles.caption.copyWith(
                            color: c.inkSub,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.m),
                        PrimaryButton(
                          key: const ValueKey('go-apply'),
                          label: l.routeApply,
                          onPressed: _busy
                              ? null
                              : () => _apply(order.original, order.day),
                        ),
                        if (day.places.any(
                          (p) => p.timeEstimated && !p.visited,
                        ))
                          Text(
                            l.paceRecalculate,
                            style: AppTextStyles.caption.copyWith(
                              color: c.inkSub,
                            ),
                          ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() => _plan = null),
                          child: Text(l.cancel),
                        ),
                      ],
                    ),
                  ),
                ] else if (order != null && remaining.length > 1)
                  Text(
                    order.unknown
                        ? l.timedUnknown
                        : order.blocked
                        ? l.timedBlocked
                        : l.goNone,
                    style: AppTextStyles.subStrong,
                  ),
                if (undo != null)
                  TextButton.icon(
                    icon: const Icon(CupertinoIcons.arrow_uturn_left),
                    label: Text(l.goRevert),
                    onPressed: _busy
                        ? null
                        : () => _apply(undo.after, undo.before, undo: true),
                  ),
              ],
              if (remaining.length > 1) ...[
                const SizedBox(height: AppSpacing.xl),
                Text(l.goOther, style: AppTextStyles.headline),
                for (final p in remaining.where((p) => p.id != current?.id))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Text(
                      p.displayTime ?? '--:--',
                      style: AppTextStyles.monoTime,
                    ),
                    title: Text(label(p)),
                    trailing: const Icon(
                      CupertinoIcons.chevron_forward,
                      size: 16,
                    ),
                    onTap: _busy ? null : () => setState(() => _select(p.id)),
                  ),
              ],
              if (seen.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xl),
                Text(l.goSeen, style: AppTextStyles.headline),
                for (final p in seen)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      color: c.coralText,
                    ),
                    title: Text(label(p)),
                    trailing: IconButton(
                      tooltip: l.journalResetVisit,
                      key: ValueKey('go-undo-${p.id}'),
                      icon: const Icon(CupertinoIcons.arrow_uturn_left),
                      onPressed: _busy ? null : () => _visit(day, p),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
