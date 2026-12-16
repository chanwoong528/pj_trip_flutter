import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/schedule_warning.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/day_route.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/map_pin.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/domain/schedule_conflicts.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/safe_log.dart';

typedef WriteRoute =
    Future<void> Function(ModelTrip expected, ModelTrip result);

Future<void> showDayRoute(
  BuildContext context, {
  required ModelTravel travel,
  required ModelTrip trip,
  required List<PlaceView> views,
  required WriteRoute onSave,
  required ValueChanged<PlaceView> onCheck,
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

  final saved = await Navigator.push<ModelTrip>(
    context,
    MaterialPageRoute(
      builder: (_) => _RoutePreview(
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

String _distance(double meters) => meters < 1000
    ? '${meters.round()} m'
    : '${(meters / 1000).toStringAsFixed(2)} km';

class _RoutePreview extends StatefulWidget {
  const _RoutePreview({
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
      if (p.visitTime != null) i,
  };
  late final _initial = <int>{
    for (final (i, p) in widget.trip.places.indexed)
      if (p.routeLocked ?? (i == 0 || p.visitTime != null)) i,
  };
  late final _locked = Set.of(_initial);

  bool _unknown(int i) {
    if (i < 0 || i >= _points.length) return false;
    final point = _points[i];
    return point == null || !GeoPoint.isValid(point.lat, point.lng);
  }

  bool _boundary(int i) => _unknown(i - 1) || _unknown(i + 1);

  void _toggle(int i, bool keep) {
    if (keep) {
      _locked.add(i);
    } else {
      _locked.remove(i);
    }
  }

  bool get _locksChanged =>
      _initial.length != _locked.length || !_locked.containsAll(_initial);
  bool get _reorder => _suggestion && _plan.improved;

  late DayRoutePlan _plan = planDayRoute(_points, lockedIndices: _locked);

  void _change(VoidCallback update) {
    setState(() {
      update();
      _plan = planDayRoute(_points, lockedIndices: _locked);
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
    final preview = widget.travel.copyWith(
      trips: [
        widget.trip.copyWith(
          places: [
            for (final i in order)
              if (_initial.contains(i) == _locked.contains(i))
                widget.trip.places[i]
              else
                widget.trip.places[i].withRouteLock(_locked.contains(i)),
          ],
        ),
      ],
    );
    final locked = _locked;

    Widget filter(String title, bool selected, ValueChanged<bool> toggle) =>
        FilterChip(
          selected: selected,
          label: Text(title),
          selectedColor: colors.coralWeak,
          onSelected: (value) => _change(() => toggle(value)),
        );

    Widget header() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                        _distance(before),
                        style: AppTextStyles.title.copyWith(color: colors.ink),
                      ),
                      if (_plan.improved) ...[
                        Icon(
                          CupertinoIcons.arrow_right,
                          color: colors.inkMuted,
                          size: 19,
                        ),
                        Text(
                          _distance(after),
                          style: AppTextStyles.title.copyWith(
                            color: colors.coralText,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (_plan.improved) ...[
                    const SizedBox(height: 6),
                    Text(
                      l.routeShorter(_distance(before - after)),
                      style: AppTextStyles.headline.copyWith(
                        color: colors.coralText,
                      ),
                    ),
                  ] else if (order.length > 2)
                    Text(
                      l.routeNoChange,
                      style: AppTextStyles.subStrong.copyWith(
                        color: colors.ink,
                      ),
                    ),
                  const SizedBox(height: 10),
                  Text(
                    _plan.missingCount > 0 ? l.routePartial : l.routeBasis,
                    style: AppTextStyles.subRegular.copyWith(
                      color: colors.inkSub,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (before != null && order.length > 2) ...[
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
                  (v) => _toggle(order.length - 1, v),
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
              l.routeLockHint,
              style: AppTextStyles.subRegular.copyWith(color: colors.inkSub),
            ),
            const SizedBox(height: 14),
          ],
          if (_plan.improved) ...[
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
                  _distance(leg),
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
                  if (v.place.visitTime case final time?)
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Text(
                        time,
                        style: AppTextStyles.monoTime.copyWith(
                          color: colors.ink,
                        ),
                      ),
                    ),
                  if (missing)
                    Icon(
                      CupertinoIcons.chevron_right,
                      color: colors.coral,
                      size: 17,
                    )
                  else if (order.length > 2 && before != null)
                    if (_boundary(original))
                      Tooltip(
                        message: l.routeBound,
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
          title: Text('${l.dayLabel(widget.trip.tripOrder)} · ${l.routeTitle}'),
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
                if (_plan.improved || _locksChanged)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                    child: PrimaryButton(
                      label: _reorder || !_locksChanged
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
