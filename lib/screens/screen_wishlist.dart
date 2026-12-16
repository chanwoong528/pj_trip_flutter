import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/plan_fields.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/planning_store.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_course.dart';
import 'package:pj_trip/screens/screen_course_plan.dart';
import 'package:pj_trip/services/course_reader.dart';
import 'package:pj_trip/services/service_navigation.dart';
import 'package:pj_trip/utils/trip_label.dart';

Future<int?> openWishlist(
  BuildContext context, {
  required ModelTravel travel,
  required int firstDayId,
  required PlanningStore store,
  required Future<void> Function(ModelTravel, int, TravelCourse) add,
}) => Navigator.push<int>(
  context,
  MaterialPageRoute(
    builder: (_) => ScreenWishlist(
      travel: travel,
      firstDayId: firstDayId,
      store: store,
      add: add,
    ),
  ),
);

class ScreenWishlist extends StatefulWidget {
  const ScreenWishlist({
    super.key,
    required this.travel,
    required this.firstDayId,
    required this.store,
    required this.add,
  });
  final ModelTravel travel;
  final int firstDayId;
  final PlanningStore store;
  final Future<void> Function(ModelTravel, int, TravelCourse) add;
  @override
  State<ScreenWishlist> createState() => _ScreenWishlistState();
}

class _ScreenWishlistState extends State<ScreenWishlist> {
  final _input = TextEditingController();
  final _picked = <CourseStop>{};
  Wishlist? _list;
  bool _busy = false, _failed = false;
  ModelTravel get travel => widget.travel;
  late int _day = math.max(
    0,
    travel.trips.indexWhere((d) => d.id == widget.firstDayId),
  );
  AppLocalizations get l => AppLocalizations.of(context);
  AppColors get c => AppColors.of(context);
  List<CourseStop> get _all => _list?.stops ?? [];
  List<CourseStop> get _chosen => _all.where(_picked.contains).toList();
  String _date(int index) {
    final n = travel.trips[index].tripOrder;
    return formatTripLabel(
      dayLabel: l.dayLabel(n),
      date: travel.dateOfTrip(n),
      localeName: l.localeName,
    );
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final result = await widget.store.wishlist(travel.id);
      if (mounted) {
        setState(() {
          _list = result;
          _picked.clear();
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _store(
    Future<Wishlist> Function() action, {
    List<CourseStop>? arriving,
  }) async {
    if (_busy || _list == null) return;
    setState(() => _busy = true);
    try {
      final after = await action();
      if (!mounted) return;
      final before = _all;
      // 새로 읽은 후보는 같은 내용이어도 서로 다른 Dart 객체다.
      bool matches(CourseStop a, CourseStop b) =>
          PlanningStore.sameCandidate(a, b);
      final selected = after.stops
          .where(
            (s) =>
                _picked.any((p) => matches(s, p)) ||
                (arriving != null &&
                    arriving.any((p) => matches(s, p)) &&
                    !before.any((p) => matches(s, p))),
          )
          .toList();
      setState(() {
        _list = after;
        _picked
          ..clear()
          ..addAll(selected);
        if (arriving != null) _input.clear();
      });
      if (arriving != null && _all.length == before.length) {
        showAppSnackBar(context, l.wishExists);
      }
    } catch (e) {
      if (!mounted) return;
      if (e is StaleDraft) await _load();
      if (mounted) {
        showAppSnackBar(
          context,
          e is StaleDraft
              ? l.routeStale
              : e == CourseInputError.tooMany
              ? l.courseTooMany
              : l.errorOccurred,
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add(Iterable<CourseStop> stops) async {
    if (stops.any((s) => !s.compatibleWith(travel.isInKorea))) {
      showAppSnackBar(context, l.courseWrongCity, isError: true);
      return;
    }
    final arrivals = stops.toList();
    await _store(
      () => widget.store.add(travel.id, arrivals),
      arriving: arrivals,
    );
  }

  Future<void> _typed() async {
    if (_input.text.trim().isEmpty) return;
    try {
      final list = readPlaceList(_input.text);
      FocusScope.of(context).unfocus();
      await _add(list.stops);
    } catch (_) {
      if (mounted) showAppSnackBar(context, l.courseListError, isError: true);
    }
  }

  Future<void> _paste() async {
    FocusScope.of(context).unfocus();
    final course = await pickCourse(
      context,
      startWithList: true,
      isKorea: travel.isInKorea,
    );
    if (mounted && course != null) await _add(course.stops);
  }

  Future<void> _edit(CourseStop item) async {
    final p = item.place;
    final plan = await editStopPlan(
      context,
      name: item.name,
      initial: item.plan,
      editStay: true,
      viewUri: PlaceLinkTarget(
        provider: p.provider,
        providerPlaceId: p.providerPlaceId,
        pin: p.pin,
        label: item.name,
      ).viewUri,
    );
    if (plan == null || !mounted) return;
    final next = CourseStop(
      p,
      time: item.time,
      estimated: item.estimated,
      fallbackName: item.fallbackName,
      plan: plan,
    );
    await _store(
      () => widget.store.replace(travel.id, _list!, [
        for (final s in _all) s == item ? next : s,
      ]),
    );
  }

  Future<void> _cleanUnreadable() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.wishClean),
        content: Text(l.wishCleanCheck),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.wishClean),
          ),
        ],
      ),
    );
    if (!mounted || ok != true) return;
    await _store(
      () =>
          widget.store.replace(travel.id, _list!, _all, removeUnreadable: true),
    );
  }

  Future<void> _remove() async {
    final selected = _chosen;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.wishRemoveCheck(selected.length)),
        content: Text(l.wishRemoveHint),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.wishRemove),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _store(
      () => widget.store.replace(
        travel.id,
        _list!,
        _all.where((s) => !selected.contains(s)),
      ),
    );
  }

  Future<void> _append({required bool arrange}) async {
    if (_busy || _picked.isEmpty) return;
    FocusScope.of(context).unfocus();
    final city = courseCityFromTravel(travel);
    final picked = _chosen;
    final course = TravelCourse(
      title: travel.travelName,
      city: travel.placeName,
      localCity: city,
      days: [CourseDay(1, picked)],
    );
    final available = travel.trips.length - _day;
    final result = arrange
        ? await planCourse(
            context,
            course: course,
            city: city,
            allowDays: available > 1,
            dayLimit: available,
            initialDays: 1,
            firstDayNumber: travel.trips[_day].tripOrder,
            startDate: travel.dateOfTrip(travel.trips[_day].tripOrder),
            allowOriginal: true,
          )
        : course;
    if (!mounted || result == null) return;
    if (result.duration > available) {
      showAppSnackBar(context, l.routeStale, isError: true);
      return;
    }
    final overlaps = <String>[];
    for (final d in result.days) {
      final day = travel.trips[_day + d.number - result.days.first.number];
      for (final s in d.stops) {
        if (day.places.any(
          (p) => PlanningStore.samePlace(
            CourseStop(
              NewPlace.fromSaved(p),
              fallbackName: l.placeFallback,
              time: p.appointment,
            ),
            s,
          ),
        )) {
          overlaps.add(s.name);
        }
      }
    }
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => BotSheetFrame(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.wishConfirm(result.stops.length),
                style: AppTextStyles.title,
              ),
              const SizedBox(height: AppSpacing.s),
              Text(l.wishKeep, style: AppTextStyles.subRegular),
              for (final day in result.days) ...[
                const SizedBox(height: AppSpacing.m),
                Text(
                  _date(_day + day.number - result.days.first.number),
                  style: AppTextStyles.headline,
                ),
                Text(
                  day.stops
                      .map(
                        (s) => [
                          if (s.displayTime != null) s.displayTime!,
                          s.name,
                        ].join(' '),
                      )
                      .join(' → '),
                  style: AppTextStyles.body,
                ),
              ],
              if (overlaps.isNotEmpty)
                Text(
                  l.wishAlreadyPlanned(overlaps.join(', ')),
                  style: AppTextStyles.subStrong.copyWith(color: c.coralText),
                ),
              const SizedBox(height: AppSpacing.l),
              PrimaryButton(
                key: const ValueKey('wish-confirm'),
                label: l.wishAddPlan,
                onPressed: () => Navigator.pop(ctx, true),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l.cancel),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final id = travel.trips[_day].id;
      await widget.add(travel, id, result);
      if (mounted) Navigator.pop(context, id);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showAppSnackBar(
          context,
          e is StaleDayRoute ? l.routeStale : l.errorOccurred,
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = _picked.length;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.wishTitle),
          actions: [
            if (count > 0)
              IconButton(
                tooltip: l.wishRemove,
                onPressed: _busy ? null : _remove,
                icon: const Icon(CupertinoIcons.trash, size: 20),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: _failed
              ? Center(
                  child: TextButton(
                    onPressed: _load,
                    child: Text(l.wishReload),
                  ),
                )
              : _list == null
              ? const Center(child: CupertinoActivityIndicator())
              : AbsorbPointer(
                  absorbing: _busy,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.screen),
                    itemCount: _all.length + 1,
                    itemBuilder: (ctx, index) {
                      if (index == 0) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_list!.unreadableCount > 0) ...[
                              Text(
                                l.wishUnreadable(_list!.unreadableCount),
                                style: AppTextStyles.subRegular.copyWith(
                                  color: c.inkSub,
                                ),
                              ),
                              TextButton(
                                onPressed: _cleanUnreadable,
                                child: Text(l.wishClean),
                              ),
                            ],
                            Text(
                              travel.travelName,
                              style: AppTextStyles.panelTitle,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              l.wishHelp,
                              style: AppTextStyles.subRegular.copyWith(
                                color: c.inkSub,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.m),
                            TextField(
                              key: const ValueKey('wish-name'),
                              controller: _input,
                              enabled: !_busy,
                              textInputAction: TextInputAction.done,
                              minLines: 1,
                              maxLines: 4,
                              onSubmitted: (_) => _typed(),
                              decoration: InputDecoration(
                                hintText: l.wishPlaceholder,
                                filled: true,
                                fillColor: c.ticket,
                                suffixIcon: IconButton(
                                  key: const ValueKey('wish-plus'),
                                  tooltip: l.wishStore,
                                  icon: const Icon(
                                    CupertinoIcons.plus_circle_fill,
                                  ),
                                  onPressed: _typed,
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: TextButton.icon(
                                      onPressed: _paste,
                                      icon: const Icon(
                                        CupertinoIcons.doc_on_clipboard,
                                        size: 16,
                                      ),
                                      label: Text(l.wishPaste),
                                    ),
                                  ),
                                ),
                                if (_all.isNotEmpty)
                                  Flexible(
                                    child: TextButton(
                                      onPressed: () => setState(() {
                                        if (count == _all.length) {
                                          _picked.clear();
                                        } else {
                                          _picked.addAll(_all);
                                        }
                                      }),
                                      child: Text(
                                        count == _all.length
                                            ? l.wishNone
                                            : l.wishAll,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (_all.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.xxl,
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      CupertinoIcons.bookmark,
                                      size: 34,
                                      color: c.inkSub,
                                    ),
                                    const SizedBox(height: AppSpacing.m),
                                    Text(
                                      l.wishEmpty,
                                      textAlign: TextAlign.center,
                                      style: AppTextStyles.body,
                                    ),
                                  ],
                                ),
                              )
                            else
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.s,
                                ),
                                child: Text(
                                  l.wishCount(_all.length, count),
                                  style: AppTextStyles.subStrong,
                                ),
                              ),
                          ],
                        );
                      }
                      final i = index - 1;
                      final item = _all[i];
                      final selected = _picked.contains(item);
                      return Card(
                        elevation: 0,
                        color: c.ticket,
                        margin: const EdgeInsets.only(bottom: AppSpacing.s),
                        child: CheckboxListTile(
                          key: ValueKey('wish-item-$i'),
                          value: selected,
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s,
                          ),
                          title: Text(item.name, style: AppTextStyles.rowTitle),
                          subtitle: Text(
                            [
                              if (item.displayTime != null) item.displayTime!,
                              item.linked ? l.wishLinked : l.wishName,
                              if (item.plan.stay case final stay?)
                                l.paceVisit(stay),
                              if (item.plan.hasHours)
                                describeHours(context, item.plan),
                            ].join(' · '),
                          ),
                          secondary: IconButton(
                            key: ValueKey('wish-edit-$i'),
                            tooltip: l.paceTitle,
                            icon: const Icon(CupertinoIcons.time, size: 20),
                            onPressed: () => _edit(item),
                          ),
                          onChanged: (v) => setState(() {
                            if (v == true) {
                              _picked.add(item);
                            } else {
                              _picked.remove(item);
                            }
                          }),
                        ),
                      );
                    },
                  ),
                ),
        ),
        bottomNavigationBar:
            count == 0 || MediaQuery.viewInsetsOf(context).bottom > 0
            ? null
            : SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  0,
                  AppSpacing.screen,
                  AppSpacing.m,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButton<int>(
                      isExpanded: true,
                      value: _day,
                      items: [
                        for (var i = 0; i < travel.trips.length; i++)
                          DropdownMenuItem(
                            value: i,
                            child: Text(l.wishFrom(_date(i))),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (i) => setState(() => _day = i ?? _day),
                    ),
                    PrimaryButton(
                      key: const ValueKey('wish-append'),
                      label: l.wishAppend(count),
                      isLoading: _busy,
                      onPressed: _busy ? null : () => _append(arrange: false),
                    ),
                    TextButton.icon(
                      key: const ValueKey('wish-plan'),
                      onPressed: _busy ? null : () => _append(arrange: true),
                      icon: const Icon(CupertinoIcons.map, size: 17),
                      label: Text(l.wishPlan),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
