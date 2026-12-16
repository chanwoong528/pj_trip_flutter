import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_departure.dart';
import 'package:pj_trip/components/ui/pin_route_sketch.dart';
import 'package:pj_trip/components/ui/schedule_warning.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/day_route.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/map_pin.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/domain/route_advice.dart';
import 'package:pj_trip/domain/route_schedule.dart';
import 'package:pj_trip/domain/visit_time.dart';
import 'package:pj_trip/domain/schedule_conflicts.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/safe_log.dart';
import 'package:pj_trip/utils/route_distance.dart';

typedef WriteRoute =
    Future<void> Function(ModelTrip expected, ModelTrip result);

Future<void> showDayRoute(
  BuildContext context, {
  required ModelTravel travel,
  required ModelTrip trip,
  required List<PlaceView> views,
  required WriteRoute onSave,
  required ValueChanged<PlaceView> onCheck,
  bool insertLast = false,
  ValueChanged<ModelTrip?>? onOrderApplied,
}) async {
  final l = AppLocalizations.of(context);
  if (views.length < 2) return;
  if (views.length != trip.places.length ||
      views.indexed.any(
        (item) => item.$2.place.id != trip.places[item.$1].id,
      )) {
    showAppSnackBar(context, l.routeStale, isError: true);
    return;
  }

  // 되돌림이나 장소 추가 안내가 다음 화면에 따라와 적용 버튼을 가리지 않게 한다.
  ScaffoldMessenger.of(context).clearSnackBars();
  final saved = await Navigator.push<ModelTrip>(
    context,
    MaterialPageRoute(
      builder: (_) => _RoutePreview(
        insertLast: insertLast,
        travel: travel,
        trip: trip,
        views: views,
        onSave: onSave,
        onCheck: (view) {
          if (context.mounted) onCheck(view);
        },
      ),
    ),
  );
  if (saved == null || !context.mounted) return;
  final reordered = trip.places.indexed.any(
    (item) => item.$2.id != saved.places[item.$1].id,
  );
  // 되돌리기도 방금 바꾼 순서와 같은 경우에만 적용한다.
  if (reordered) onOrderApplied?.call(saved);
  showAppSnackBar(
    context,
    reordered ? l.routeApplied : l.routeLocksDone,
    replaceCurrent: true,
    action: SnackBarAction(
      label: l.routeRestore,
      onPressed: () async {
        if (!context.mounted) return;
        try {
          await onSave(saved, trip);
          if (context.mounted) {
            if (reordered) onOrderApplied?.call(null);
            showAppSnackBar(
              context,
              reordered ? l.routeRestored : l.routeLocksUndo,
            );
          }
        } catch (error) {
          logErrorSafely('Undo route failed', error);
          if (context.mounted) {
            showAppSnackBar(
              context,
              error is StaleDayRoute ? l.routeStale : l.errorOccurred,
              isError: true,
            );
          }
        }
      },
    ),
  );
}

class _RoutePreview extends StatefulWidget {
  final bool insertLast;
  const _RoutePreview({
    required this.insertLast,
    required this.travel,
    required this.trip,
    required this.views,
    required this.onSave,
    required this.onCheck,
  });
  final ModelTravel travel;
  final ModelTrip trip;
  final List<PlaceView> views;
  final WriteRoute onSave;
  final ValueChanged<PlaceView> onCheck;
  @override
  State<_RoutePreview> createState() => _RoutePreviewState();
}

class _RoutePreviewState extends State<_RoutePreview> {
  bool _suggestion = true, _saving = false;
  late final _points = [
    for (final v in widget.views)
      drawablePointOf(v, isKakaoMap: widget.travel.isInKorea),
  ];
  late final _times = {
    for (final (i, p) in widget.trip.places.indexed)
      if (p.appointment != null) i,
  };
  bool _deadlineStop(int i) =>
      widget.trip.plan.end != null && i == _points.length - 1;
  late final _initial = {
    ...routeLocks(widget.trip.places),
    if (widget.trip.plan.end != null) _points.length - 1,
  };
  late final _weekday = widget.travel
      .dateOfTrip(widget.trip.tripOrder)
      ?.weekday;
  late final _schedule = RouteSchedule.saved(
    widget.trip.places,
    _points,
    settings: widget.trip.plan,
    weekday: _weekday,
  );
  late final _insertPlan = lastStopAlternative(
    widget.trip.places,
    _points,
    settings: widget.trip.plan,
    weekday: _weekday,
  );
  late bool _inserting = widget.insertLast && _insertPlan != null;
  late final _locked = Set.of(_initial);
  bool _temporaryRelease = false;

  bool _unknown(int i) {
    if (i < 0 || i >= _points.length) return false;
    final point = _points[i];
    return point == null || !GeoPoint.isValid(point.lat, point.lng);
  }

  bool _boundary(int i) => _unknown(i - 1) || _unknown(i + 1);

  void _toggle(int i, bool keep) {
    if (_deadlineStop(i)) return;
    if (_temporaryRelease) _manualAfterRelease.add(i);
    if (keep) {
      _locked.add(i);
    } else {
      _locked.remove(i);
    }
  }

  // '다시 비교'는 이번 순서에만 적용한다. 직접 조작한 자물쇠만 계속 기억한다.
  final _manualAfterRelease = <int>{};
  bool _changedLock(int i) =>
      (!_temporaryRelease ||
          !_adjustable.contains(i) ||
          _manualAfterRelease.contains(i)) &&
      _initial.contains(i) != _locked.contains(i);
  bool get _locksChanged => _points.asMap().keys.any(_changedLock);
  bool get _reorder => _suggestion && _plan.changed;

  DayRoutePlan get _plan => _inserting ? _insertPlan! : _comparison;
  late TimedRoute _check = _schedule.compare(locked: _locked);
  DayRoutePlan get _comparison => _check.route;
  late final _adjustable = {
    for (final i in _times)
      if (i > 0 &&
          widget.trip.places[i].routeLocked == null &&
          !widget.trip.places[i].visited &&
          (i != _points.length - 1 || widget.trip.plan.end == null))
        i,
  };
  late final _alternate = _check.filtered && _adjustable.isNotEmpty
      ? _schedule.compare(locked: _initial.difference(_adjustable)).route
      : null;

  void _change(VoidCallback update) {
    setState(() {
      update();
      _check = _schedule.compare(locked: _locked);
    });
  }

  Future<void> _apply(ModelTravel preview) async {
    if (_saving || (!_reorder && !_locksChanged)) return;
    final l = AppLocalizations.of(context);
    if (_reorder && scheduleConflictsOf(preview).isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: Text(l.timingConflict),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.routeApply),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    setState(() => _saving = true);
    final result = preview.trips.single;
    try {
      await widget.onSave(widget.trip, result);
      if (mounted) Navigator.pop(context, result);
    } catch (error) {
      logErrorSafely('Apply route failed', error);
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnackBar(
        context,
        error is StaleDayRoute ? l.routeStale : l.errorOccurred,
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final before = _plan.knownBeforeMeters;
    final after = _plan.knownAfterMeters;
    final order = _suggestion
        ? _plan.order
        : List.generate(_points.length, (i) => i);
    final timing = _schedule.constrained ? _schedule.evaluate(order) : null;
    final preview = widget.travel.copyWith(
      trips: [
        widget.trip.reordered([
          for (final i in order)
            if (!_changedLock(i))
              widget.trip.places[i]
            else
              widget.trip.places[i].withRouteLock(_locked.contains(i)),
        ]),
      ],
    );
    final locked = _locked;
    final insertAfter = _inserting
        ? _plan.order.indexOf(_points.length - 1) - 1
        : null;
    final noChange = _plan.maxMovable >= 2
        ? l.routeNoChange
        : _plan.missingCount > 0
        ? l.routeNotEnoughLocated
        : _plan.maxMovable == 0
        ? l.routeNoSlots
        : l.routeOneSlot;

    Widget filter(String title, bool selected, ValueChanged<bool>? toggle) =>
        FilterChip(
          selected: selected,
          label: Text(title),
          selectedColor: colors.coralWeak,
          onSelected: toggle == null
              ? null
              : (value) => _change(() => toggle(value)),
        );

    Widget header() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_reorder &&
              widget.trip.places.any((p) => p.timeEstimated && !p.visited))
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s),
              child: Text(
                l.paceRecalculate,
                style: AppTextStyles.subRegular.copyWith(color: colors.inkSub),
              ),
            ),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: colors.ticket,
              borderRadius: BorderRadius.circular(AppRadius.ticket),
              boxShadow: AppShadows.ticket,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_plan.missingCount > 0) ...[
                  Text(
                    l.routeUnmapped,
                    style: AppTextStyles.subRegular.copyWith(
                      color: colors.inkSub,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (before != null && after != null) ...[
                  Text(
                    _plan.missingCount > 0
                        ? l.routeMissing(_plan.missingCount)
                        : l.routeDirect,
                    style: AppTextStyles.subStrong.copyWith(
                      color: colors.inkSub,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        routeDistance(before),
                        style: AppTextStyles.title.copyWith(color: colors.ink),
                      ),
                      if (_plan.changed) ...[
                        Icon(
                          CupertinoIcons.arrow_right,
                          color: colors.inkMuted,
                          size: 19,
                        ),
                        Text(
                          routeDistance(after),
                          style: AppTextStyles.title.copyWith(
                            color: colors.coralText,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (_plan.changed) ...[
                    const SizedBox(height: 6),
                    Text(
                      before > after
                          ? l.routeShorter(routeDistance(before - after))
                          : l.timedDetour,
                      style: AppTextStyles.headline.copyWith(
                        color: colors.coralText,
                      ),
                    ),
                  ] else if (order.length > 2)
                    Text(
                      noChange,
                      style: AppTextStyles.subStrong.copyWith(
                        color: colors.ink,
                      ),
                    ),
                  if (_plan.changed &&
                      widget.trip.places.every((p) => p.pin != null) &&
                      MediaQuery.sizeOf(context).height >= 620) ...[
                    const SizedBox(height: AppSpacing.s),
                    PinRouteSketch(
                      key: const ValueKey('order-sketch'),
                      points: [
                        for (final i in order) widget.trip.places[i].pin!,
                      ],
                      suggested: _suggestion,
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text(
                    _plan.missingCount > 0
                        ? l.routePartial
                        : timing != null && _schedule.estimates(order)
                        ? l.timedWalkHint
                        : l.routeBasis,
                    style: AppTextStyles.subRegular.copyWith(
                      color: colors.inkSub,
                    ),
                  ),
                  if (timing != null) ...[
                    const SizedBox(height: AppSpacing.s),
                    Text(
                      timing.missing > 0
                          ? l.timedUnknown
                          : timing.hasBuffer
                          ? l.timedReady(widget.trip.plan.buffer)
                          : timing.late > 0
                          ? l.paceWarn(timing.late)
                          : l.timedBlocked,
                      style: AppTextStyles.subStrong.copyWith(
                        color: timing.hasBuffer
                            ? colors.coralText
                            : colors.danger,
                      ),
                    ),
                    if (timing.uncheckedDays)
                      Text(
                        l.unverifiedClosedDays,
                        style: AppTextStyles.caption,
                      ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (insertAfter != null) ...[
            Text(
              l.routeInsertDescription(
                widget.views.last.displayTitle(l.placeLabel),
                widget.views[_plan.order[insertAfter]].displayTitle(
                  l.placeLabel,
                ),
              ),
              style: AppTextStyles.subStrong.copyWith(color: colors.ink),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => setState(() {
                  _inserting = false;
                  _suggestion = true;
                }),
                child: Text(l.routeBackToCompare),
              ),
            ),
          ] else if (before != null && order.length > 2) ...[
            if (!_locksChanged &&
                !_comparison.changed &&
                _check.filtered &&
                _alternate?.changed == true)
              TextButton.icon(
                key: const ValueKey('route-keep-time'),
                icon: const Icon(CupertinoIcons.time),
                label: Text(l.timedRelease),
                onPressed: () => _change(() {
                  _temporaryRelease = true;
                  _locked.removeAll(_adjustable);
                  _suggestion = true;
                }),
              ),
            if (_insertPlan != null && !_locksChanged && !_comparison.changed)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  icon: const Icon(CupertinoIcons.arrow_turn_right_up),
                  label: Text(l.routeInsertTry),
                  onPressed: () => setState(() {
                    _inserting = true;
                    _suggestion = true;
                  }),
                ),
              ),
            Wrap(
              spacing: 6,
              children: [
                filter(
                  l.routeLockStart,
                  _locked.contains(0),
                  (v) => _toggle(0, v),
                ),
                filter(
                  l.routeLockEnd,
                  _locked.contains(order.length - 1),
                  _deadlineStop(order.length - 1)
                      ? null
                      : (v) => _toggle(order.length - 1, v),
                ),
                if (_times.isNotEmpty)
                  filter(l.routeLockTimes, _locked.containsAll(_times), (v) {
                    for (final i in _times) {
                      _toggle(i, v);
                    }
                  }),
              ],
            ),
            Text(
              widget.trip.plan.end != null
                  ? l.timedLimitLocked
                  : l.routeLockHint,
              style: AppTextStyles.subRegular.copyWith(color: colors.inkSub),
            ),
            const SizedBox(height: 14),
          ],
          if (_plan.changed) ...[
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(l.routeCurrent, textAlign: TextAlign.center),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(l.routeSuggested, textAlign: TextAlign.center),
                ),
              ],
              selected: {_suggestion},
              onSelectionChanged: (choice) =>
                  setState(() => _suggestion = choice.single),
            ),
            const SizedBox(height: 12),
          ],
          ScheduleWarning(travel: preview),
          if (_times.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Text(
                l.leaveRouteHint,
                style: AppTextStyles.caption.copyWith(color: colors.inkSub),
              ),
            ),
        ],
      );
    }

    Widget stop(int row) {
      final pos = row - 1;
      final original = order[pos];
      final v = widget.views[original];
      final point = _points[original];
      final missing = _unknown(original);
      final leg = pos == 0
          ? null
          : dayRouteMeters([_points[order[pos - 1]], point]);
      final title = v.displayTitle(l.placeLabel);
      final moved = pos != original;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (leg != null)
            Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Icon(
                    CupertinoIcons.arrow_down,
                    size: 14,
                    color: colors.inkMuted,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  routeDistance(leg),
                  style: AppTextStyles.monoLabel.copyWith(color: colors.inkSub),
                ),
              ],
            ),
          InkWell(
            onTap: missing
                ? () {
                    Navigator.pop(context);
                    widget.onCheck(v);
                  }
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: moved ? colors.coralWeak : colors.ticket,
                    child: Text(
                      '$row',
                      style: AppTextStyles.subStrong.copyWith(
                        color: colors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTextStyles.rowTitle.copyWith(
                            color: colors.ink,
                          ),
                        ),
                        if (moved)
                          Text(
                            l.routeFrom(original + 1),
                            style: AppTextStyles.subStrong.copyWith(
                              color: colors.coralText,
                            ),
                          ),
                        if (timing?.stops[pos].margin case final margin?)
                          Text(
                            margin < 0
                                ? l.paceLate(
                                    visitClock(timing!.stops[pos].arrival!),
                                    -margin,
                                  )
                                : l.paceMargin(
                                    visitClock(timing!.stops[pos].arrival!),
                                    margin,
                                  ),
                            style: AppTextStyles.caption.copyWith(
                              color: margin < 0 ? colors.danger : colors.inkSub,
                            ),
                          ),
                        if (timing?.hours.containsKey(pos) == true)
                          Text(
                            l.checkOpeningHours,
                            style: AppTextStyles.caption.copyWith(
                              color: colors.danger,
                            ),
                          ),
                        if (missing)
                          Text(
                            l.routeCheck,
                            style: AppTextStyles.subStrong.copyWith(
                              color: colors.coralText,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (v.place.timeEstimated && !_reorder)
                    Text(
                      v.place.displayTime!,
                      style: AppTextStyles.monoTime.copyWith(
                        color: colors.inkSub,
                      ),
                    )
                  else if (v.place.appointment case final time?)
                    Tooltip(
                      message: l.leaveTitle,
                      child: TextButton(
                        key: ValueKey('route-departure-${v.place.id}'),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                        onPressed: () => showDepartureSheet(
                          context,
                          stops: preview.trips.single.places,
                          target: pos,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 102),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  CupertinoIcons.timer,
                                  size: 16,
                                  color: colors.coralText,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  time,
                                  style: AppTextStyles.monoTime.copyWith(
                                    color: colors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (missing)
                    Icon(
                      CupertinoIcons.chevron_right,
                      color: colors.coral,
                      size: 17,
                    )
                  else if (!_inserting && order.length > 2 && before != null)
                    if (_boundary(original) || _deadlineStop(original))
                      Tooltip(
                        message: _deadlineStop(original)
                            ? l.timedLimitLocked
                            : l.routeBound,
                        child: SizedBox(
                          width: 48,
                          child: Icon(
                            CupertinoIcons.lock_fill,
                            color: colors.inkMuted,
                            size: 18,
                          ),
                        ),
                      )
                    else
                      IconButton(
                        key: ValueKey('route-lock-${v.place.id}'),
                        tooltip: locked.contains(original)
                            ? l.routeUnlockOne(title)
                            : l.routeLockOne(title),
                        onPressed: () => _change(
                          () => _toggle(original, !locked.contains(original)),
                        ),
                        icon: Icon(
                          locked.contains(original)
                              ? CupertinoIcons.lock_fill
                              : CupertinoIcons.lock_open,
                          color: locked.contains(original)
                              ? colors.ink
                              : colors.inkMuted,
                          size: 19,
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: colors.bg,
        appBar: AppBar(
          title: Text(
            _inserting
                ? l.routeInsertionTitle
                : '${l.dayLabel(widget.trip.tripOrder)} · ${l.routeTitle}',
          ),
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: _saving,
            child: Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                    itemCount: order.length + 1,
                    itemBuilder: (ctx, row) {
                      if (row == 0) {
                        return header();
                      }
                      return stop(row);
                    },
                  ),
                ),
                if (_plan.changed || _locksChanged)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                    child: PrimaryButton(
                      label: _inserting
                          ? l.routeInsertApply
                          : _reorder || !_locksChanged
                          ? l.routeApply
                          : l.routeLocksSave,
                      icon: _reorder
                          ? Icons.route_outlined
                          : CupertinoIcons.lock,
                      onPressed: _reorder || _locksChanged
                          ? () => _apply(preview)
                          : null,
                      isLoading: _saving,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
