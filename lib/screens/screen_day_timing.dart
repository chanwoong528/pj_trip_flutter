import 'package:pj_trip/domain/day_plan.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/day_time_receipt.dart';
import 'package:pj_trip/components/ui/pill_chip.dart';
import 'package:pj_trip/components/ui/schedule_warning.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/day_timing.dart';
import 'package:pj_trip/domain/trip_pace.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/screens/screen_trip_pace.dart';
import 'package:pj_trip/domain/schedule_conflicts.dart';
import 'package:pj_trip/domain/visit_time.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/safe_log.dart';
import 'package:pj_trip/utils/trip_label.dart';

typedef SaveSchedule = Future<void> Function(ModelTrip before, ModelTrip after);

typedef WriteDayTimes =
    Future<void> Function({
      required int travelId,
      required int tripId,
      required Map<int, String?> expected,
      required Map<int, String?> changes,
      required Map<int, bool> expectedLocks,
      required Map<int, bool> lockChanges,
      required Set<int> expectedEstimates,
      required Set<int> estimates,
    });

/// 지도에서는 현재 일차를, 공유 화면에서는 공유 범위 안의 일차를 연다.
Future<void> showDayTiming(
  BuildContext context, {
  required ModelTravel travel,
  required WriteDayTimes onSave,
  SavePaceMove? onMove,
  SaveSchedule? onSchedule,
  Map<int, String> labelOverrides = const {},
  Map<int, GeoPoint> points = const {},
  int? tripId,
  int? startId,
  String? proposedTime,
}) async {
  final days = travel.trips
      .where((d) => d.places.isNotEmpty && (tripId == null || d.id == tripId))
      .toList();
  if (days.isEmpty) return;
  final l = AppLocalizations.of(context);
  final day = days.length == 1
      ? days.first
      : await showModalBottomSheet<ModelTrip>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          builder: (context) => BotSheetFrame(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.l),
              shrinkWrap: true,
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.screen),
                  child: Text(
                    l.timingPickDay,
                    style: AppTextStyles.title.copyWith(
                      color: AppColors.of(context).ink,
                    ),
                  ),
                ),
                for (final day in days)
                  ListTile(
                    title: Text(
                      formatTripLabel(
                        dayLabel: l.dayLabel(day.tripOrder),
                        date: travel.dateOfTrip(day.tripOrder),
                        localeName: l.localeName,
                      ),
                    ),
                    subtitle: Text(l.tripPlaceCount(day.places.length)),
                    trailing: const Icon(CupertinoIcons.chevron_right),
                    onTap: () => Navigator.pop(context, day),
                  ),
              ],
            ),
          ),
        );
  if (day == null || !context.mounted) return;
  final moved = await Navigator.of(context).push<PaceMove>(
    MaterialPageRoute(
      builder: (_) => _DayEditor(
        travel: travel,
        trip: day,
        onSave: onSave,
        onSchedule: onSchedule,
        onMove: onMove,
        labelOverrides: labelOverrides,
        points: points,
        startId: startId,
        proposedTime: proposedTime,
      ),
    ),
  );
  if (moved == null || onMove == null || !context.mounted) return;
  showAppSnackBar(
    context,
    l.paceMoved(l.dayLabel(moved.next.tripOrder)),
    replaceCurrent: true,
    action: SnackBarAction(
      label: l.paceMoveUndo,
      onPressed: () async {
        if (!context.mounted) return;
        try {
          await onMove(moved, undo: true);
          if (context.mounted) showAppSnackBar(context, l.routeRestored);
        } catch (error) {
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

class _DayEditor extends StatefulWidget {
  const _DayEditor({
    required this.travel,
    required this.trip,
    required this.onSave,
    required this.onSchedule,
    required this.onMove,
    required this.labelOverrides,
    required this.points,
    this.startId,
    this.proposedTime,
  });
  final ModelTravel travel;
  final ModelTrip trip;
  final WriteDayTimes onSave;
  final SaveSchedule? onSchedule;
  final SavePaceMove? onMove;
  final Map<int, String> labelOverrides;
  final Map<int, GeoPoint> points;
  final int? startId;
  final String? proposedTime;

  @override
  State<_DayEditor> createState() => _DayEditorState();
}

class _DayEditorState extends State<_DayEditor> {
  late DayTiming plan;
  late int start;
  bool busy = false;
  bool saved = false;
  final _firstFocus = GlobalKey();
  AppLocalizations get l => AppLocalizations.of(context);
  AppColors get c => AppColors.of(context);
  int get startId => widget.trip.places[start].id;
  ModelTravel get draft => widget.travel.copyWith(
    trips: [
      widget.trip
          .withVisitTimes(
            plan.values,
            estimates: plan.estimates,
            locks: plan.savedLocks,
          )
          .copyWith(plan: plan.settings),
    ],
  );
  bool get dirty => !saved && plan.hasChanges;

  @override
  void initState() {
    super.initState();
    plan = DayTiming(widget.trip);
    start = widget.trip.places.indexWhere((p) => p.id == widget.startId);
    if (start < 0) start = 0;
    if (widget.proposedTime != null &&
        widget.startId == startId &&
        !plan.locked.contains(startId)) {
      plan.setTime(startId, widget.proposedTime);
    }
    if (start > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _firstFocus.currentContext;
        if (target != null) Scrollable.ensureVisible(target, alignment: .35);
      });
    }
  }

  String? proposedLockTime(int id) {
    final proposed = widget.proposedTime;
    if (id != widget.startId ||
        visitMinutes(proposed) == null ||
        plan.originalLocks[id] != true ||
        !plan.locked.contains(id) ||
        plan.values[id] != plan.original[id] ||
        plan.values[id] == proposed) {
      return null;
    }
    return proposed;
  }

  void edit(bool success) {
    if (!success) {
      showAppSnackBar(context, l.timingMidnight, isError: true);
      return;
    }
    setState(() {});
  }

  Future<bool> confirm(String message, String action, {String? cancel}) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            scrollable: true,
            title: Text(message, style: AppTextStyles.headline),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(cancel ?? l.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(action),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> close() async {
    if (busy) return;
    if (dirty &&
        !await confirm(
          l.discardChangesTitle,
          l.discardChanges,
          cancel: l.keepEditing,
        )) {
      return;
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> persist({bool revert = false}) async {
    if (busy || !plan.hasChanges) return;
    final changes = plan.changes;
    final lockChanges = plan.lockChanges;
    if (revert) {
      final accepted = plan.settingsChanged
          ? await confirm(l.paceRestoreCheck, l.timingRestoreAll)
          : lockChanges.isEmpty
          ? await confirm(l.timingRevertCheck, l.timingRevert)
          : await confirm(l.timingRestoreAllCheck, l.timingRestoreAll);
      if (!accepted) return;
    } else if (changes.isNotEmpty && scheduleConflictsOf(draft).isNotEmpty) {
      if (!await confirm(l.timingConflict, l.save)) return;
    }
    if (!mounted) return;
    setState(() => busy = true);
    try {
      if (widget.onSchedule != null) {
        final updated = draft.trips.single;
        await widget.onSchedule!(
          revert ? updated : widget.trip,
          revert ? widget.trip : updated,
        );
      } else {
        await widget.onSave(
          travelId: widget.travel.id,
          tripId: widget.trip.id,
          expected: revert ? plan.values : plan.original,
          changes: revert
              ? {for (final id in changes.keys) id: plan.original[id]}
              : changes,
          expectedLocks: revert ? plan.savedLocks : plan.originalLocks,
          expectedEstimates: revert ? plan.estimates : plan.originalEstimates,
          estimates: revert ? plan.originalEstimates : plan.estimates,
          lockChanges: revert
              ? {for (final id in lockChanges.keys) id: plan.originalLocks[id]!}
              : lockChanges,
        );
      }
      if (!mounted) return;
      if (revert) {
        final restoreSettings = plan.settingsChanged;
        plan = DayTiming(widget.trip);
        showAppSnackBar(
          context,
          lockChanges.isEmpty && !restoreSettings
              ? l.timingRestored
              : l.timingRestoredAll,
        );
      }
      saved = !revert;
    } catch (error) {
      logErrorSafely('Could not update trip times', error);
      if (mounted) {
        showAppSnackBar(
          context,
          error is StaleDayTimes ? l.timingStale : l.errorOccurred,
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pick(int id) async {
    if (plan.locked.contains(id)) return;
    final value = visitMinutes(plan.values[id]) ?? 9 * 60;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: value ~/ 60, minute: value % 60),
    );
    if (picked != null && mounted) {
      edit(plan.setTime(id, visitClock(picked.hour * 60 + picked.minute)));
    }
  }

  Future<void> fill() async {
    final first = visitMinutes(plan.values[startId]);
    final result = await showDialog<(int, int)>(
      context: context,
      builder: (_) => _FillDialog(first: first),
    );
    if (result != null && mounted) {
      edit(plan.fill(startId, result.$1, result.$2));
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final date = widget.travel.dateOfTrip(trip.tripOrder);
    final changes = plan.changes;
    final day = formatTripLabel(
      dayLabel: l.dayLabel(trip.tripOrder),
      date: date,
      localeName: l.localeName,
    );
    return PopScope(
      canPop: !busy && !dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) close();
      },
      child: Scaffold(
        backgroundColor: c.bg,
        appBar: AppBar(
          backgroundColor: c.bg,
          foregroundColor: c.ink,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(CupertinoIcons.chevron_back),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: busy ? null : close,
          ),
          title: Text(
            saved ? day : l.timingTitle,
            style: AppTextStyles.headline.copyWith(color: c.ink),
          ),
          actions: saved
              ? null
              : [
                  IconButton(
                    tooltip: l.timingUndo,
                    onPressed: !busy && plan.canUndo
                        ? () => setState(plan.undo)
                        : null,
                    icon: const Icon(CupertinoIcons.arrow_uturn_left),
                  ),
                  IconButton(
                    tooltip: l.timingReset,
                    onPressed: !busy && plan.canReset
                        ? () => setState(plan.reset)
                        : null,
                    icon: const Icon(CupertinoIcons.arrow_counterclockwise),
                  ),
                ],
        ),
        body: SafeArea(
          top: false,
          child: AbsorbPointer(
            absorbing: busy,
            child: saved
                ? DayTimeReceipt(
                    travel: widget.travel,
                    trip: trip,
                    changes: changes,
                    lockChanges: plan.lockChanges,
                    settingsChanged: plan.settingsChanged,
                    labelOverrides: widget.labelOverrides,
                    onRevert: () => persist(revert: true),
                    onDone: close,
                  )
                : Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screen,
                            AppSpacing.s,
                            AppSpacing.screen,
                            AppSpacing.l,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TicketCodeLabel(day),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                widget.travel.travelName,
                                style: AppTextStyles.panelTitle.copyWith(
                                  color: c.ink,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: AppSpacing.s),
                              Text(
                                l.timingHint,
                                style: AppTextStyles.subRegular.copyWith(
                                  color: c.inkSub,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.l),
                              ScheduleWarning(travel: draft),
                              if (trip.places.length > 1 ||
                                  widget.onSchedule != null) ...[
                                WeakButton(
                                  key: const ValueKey('time-by-legs'),
                                  label: l.pacePlan,
                                  icon: CupertinoIcons.timer,
                                  onPressed: () async {
                                    PaceMove? moved;
                                    DayPlan? inputs;
                                    bool conditionsOnly = false;
                                    final next = widget.travel.trips
                                        .where(
                                          (d) =>
                                              d.tripOrder == trip.tripOrder + 1,
                                        )
                                        .firstOrNull;
                                    final move = widget.onMove;
                                    final values = await Navigator.of(context)
                                        .push<Map<int, String>>(
                                          MaterialPageRoute(
                                            builder: (_) => ScreenTripPace(
                                              trip: trip.copyWith(
                                                plan: plan.settings,
                                              ),
                                              weekday: date?.weekday,
                                              onPlan: widget.onSchedule == null
                                                  ? null
                                                  : (p, only) {
                                                      inputs = p;
                                                      conditionsOnly = only;
                                                    },
                                              values: plan.values,
                                              estimates: plan.estimates,
                                              locked: plan.locked,
                                              domestic: widget.travel.isInKorea,
                                              labels: widget.labelOverrides,
                                              points: widget.points,
                                              nextDay: move == null
                                                  ? null
                                                  : next,
                                              onMove:
                                                  move == null ||
                                                      dirty ||
                                                      saved ||
                                                      plan.canReset
                                                  ? null
                                                  : (change) async {
                                                      await move(
                                                        change,
                                                        undo: false,
                                                      );
                                                      moved = change;
                                                    },
                                            ),
                                          ),
                                        );
                                    if (moved != null && context.mounted) {
                                      Navigator.pop(context, moved);
                                      return;
                                    }
                                    if (mounted &&
                                        values != null &&
                                        (inputs != null || values.isNotEmpty)) {
                                      edit(
                                        plan.applyPace(
                                          values,
                                          inputs: inputs,
                                          conditionsOnly: conditionsOnly,
                                        ),
                                      );
                                    }
                                  },
                                ),
                                const SizedBox(height: AppSpacing.m),
                              ],
                              if (plan.settingsChanged)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.m,
                                  ),
                                  child: Text(
                                    l.paceSettingsPending,
                                    style: AppTextStyles.subStrong.copyWith(
                                      color: c.coralText,
                                    ),
                                  ),
                                ),
                              _timeTable(trip),
                            ],
                          ),
                        ),
                      ),
                      _controls(changes.length),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _timeTable(ModelTrip trip) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: Column(
        children: [
          for (final (index, place) in trip.places.indexed)
            _TimeRow(
              key: place.id == widget.startId ? _firstFocus : null,
              number: index + 1,
              id: place.id,
              label:
                  (widget.labelOverrides[place.id]?.trim().isNotEmpty ?? false)
                  ? widget.labelOverrides[place.id]!.trim()
                  : place.userGivenName ?? l.placeLabel(index + 1),
              original: plan.original[place.id],
              value: plan.values[place.id],
              estimated: plan.estimates.contains(place.id),
              selected: start == index,
              locked: plan.locked.contains(place.id),
              proposal: proposedLockTime(place.id),
              onApplyProposal: (time) =>
                  edit(plan.replaceLockedTime(place.id, time)),
              onSelect: () => setState(() => start = index),
              onTime: () => pick(place.id),
              onClear: () => edit(plan.setTime(place.id, null)),
              onLock: () => setState(() => plan.toggleLock(place.id)),
            ),
        ],
      ),
    );
  }

  Widget _controls(int count) {
    final hasLocks = plan.lockChanges.isNotEmpty;
    final saveLabel = switch ((count > 0, hasLocks)) {
      (true, true) => l.timingSaveAll,
      (true, false) => l.timingSave(count),
      (false, true) => l.timingLocksSave,
      (false, false) => l.save,
    };
    final active = plan.values.entries
        .skip(start)
        .where((e) => !plan.locked.contains(e.key));
    final canShift = active.any((e) => visitMinutes(e.value) != null);
    final canFill = active.any((e) => e.value == null);
    // 공지나 직접 입력에서 시작점만 바꾼 경우, 같은 차이를 뒤의 일정에 한 번만 적용한다.
    final before = visitMinutes(plan.original[startId]);
    final after = visitMinutes(plan.values[startId]);
    final delta = before != null && after != null ? after - before : 0;
    final canContinue =
        count == 1 &&
        delta != 0 &&
        plan.values.entries
            .skip(start + 1)
            .any(
              (e) =>
                  !plan.locked.contains(e.key) && visitMinutes(e.value) != null,
            );
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.s,
        AppSpacing.screen,
        AppSpacing.m,
      ),
      decoration: BoxDecoration(
        color: c.ticket,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (canContinue)
            TextButton.icon(
              icon: const Icon(CupertinoIcons.arrow_down, size: AppSizes.icon),
              label: Text(
                l.timingContinue(
                  delta > 0 ? l.meetingAdjust(delta) : l.timingShift(delta),
                ),
              ),
              onPressed: () =>
                  edit(plan.shift(widget.trip.places[start + 1].id, delta)),
            ),
          Row(
            children: [
              Expanded(
                child: Text(
                  l.timingFrom(start + 1),
                  style: AppTextStyles.subStrong.copyWith(color: c.ink),
                ),
              ),
              if (canFill)
                Flexible(
                  child: TextButton(onPressed: fill, child: Text(l.timingAuto)),
                ),
            ],
          ),
          if (canShift) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                for (final n in [-30, -10, 10, 30]) ...[
                  if (n != -30) const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: SizedBox(
                      height: AppSizes.touchTarget,
                      child: WeakButton(
                        label: n > 0 ? l.meetingAdjust(n) : l.timingShift(n),
                        isSmall: true,
                        onPressed: () => edit(plan.shift(startId, n)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.s),
          PrimaryButton(
            label: plan.settingsChanged ? l.paceSaveAll : saveLabel,
            onPressed: plan.hasChanges ? () => persist() : null,
            isLoading: busy,
          ),
        ],
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    super.key,
    required this.number,
    required this.id,
    required this.label,
    required this.value,
    required this.estimated,
    required this.original,
    required this.selected,
    required this.locked,
    required this.proposal,
    required this.onApplyProposal,
    required this.onSelect,
    required this.onTime,
    required this.onLock,
    required this.onClear,
  });
  final int number, id;
  final String label;
  final String? value, original, proposal;
  final bool estimated;
  final bool selected, locked;
  final ValueChanged<String> onApplyProposal;
  final VoidCallback onSelect, onTime, onLock, onClear;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final changed = original != value;
    final skipEmpty = value == null && locked;
    final lockTooltip = value == null
        ? (locked ? l.timingIncludeEmpty : l.timingSkipEmpty)
        : (locked ? l.timingUnlock : l.timingLock);
    final place = Semantics(
      selected: selected,
      button: true,
      hint: l.timingSelect,
      child: InkWell(
        key: ValueKey('timing-start-$id'),
        onTap: onSelect,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.m,
            vertical: AppSpacing.l,
          ),
          child: Row(
            children: [
              SizedBox(
                width: 20,
                height: 26,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$number',
                    style: AppTextStyles.badgeNumber.copyWith(
                      color: selected ? c.coralText : c.inkMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.rowTitle.copyWith(color: c.ink),
                    ),
                    if (estimated)
                      Text(
                        l.paceApproximate,
                        style: AppTextStyles.caption.copyWith(color: c.inkSub),
                      ),
                    if (selected || locked)
                      Text(
                        skipEmpty
                            ? l.timingSkipped
                            : locked
                            ? l.timingFixed
                            : l.timingSelect,
                        style: AppTextStyles.caption.copyWith(color: c.inkSub),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final timeSize = MediaQuery.textScalerOf(context).scale(15);
    final controls = <Widget>[
      Tooltip(
        message: l.timingSet,
        child: TextButton(
          key: ValueKey('timing-time-$id'),
          onPressed: locked ? null : onTime,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.all(AppSpacing.s),
          ),
          // 시각과 '미정'의 글자 수가 달라도 잠금 버튼 옆의 같은 열을 쓴다.
          child: SizedBox(
            width: timeSize * 3.6,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (changed)
                  Text(
                    original ?? l.visitTimeNotSet,
                    style: AppTextStyles.caption.copyWith(
                      color: c.inkSub,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                Text(
                  value ?? l.visitTimeNotSet,
                  style: value == null
                      ? AppTextStyles.subStrong.copyWith(
                          color: changed ? c.coralText : c.inkMuted,
                        )
                      : AppTextStyles.monoChip.copyWith(
                          fontSize: 15,
                          color: changed ? c.coralText : c.ink,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
      IconButton(
        key: ValueKey('timing-lock-$id'),
        tooltip: lockTooltip,
        onPressed: onLock,
        icon: Icon(
          locked ? CupertinoIcons.lock_fill : CupertinoIcons.lock_open,
          size: AppSizes.icon,
          color: locked ? c.ink : c.inkMuted,
        ),
      ),
      if (value != null && !locked)
        IconButton(
          key: ValueKey('timing-clear-$id'),
          tooltip: l.timingClear,
          onPressed: onClear,
          icon: Icon(
            CupertinoIcons.xmark_circle,
            size: AppSizes.icon,
            color: c.inkMuted,
          ),
        )
      else
        const SizedBox(width: 48),
    ];
    return Material(
      color: selected ? c.coralWeak : c.ticket,
      shape: Border(
        left: BorderSide(
          color: selected ? c.coral : Colors.transparent,
          width: 3,
        ),
        top: number == 1
            ? BorderSide.none
            : BorderSide(color: c.line, width: 0.7),
      ),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final row = bounds.maxWidth < 135 + 12 * timeSize
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    place,
                    Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: controls,
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: place),
                    ...controls,
                  ],
                );
          if (proposal == null) return row;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              row,
              TextButton.icon(
                key: ValueKey('timing-proposal-$id'),
                onPressed: () => onApplyProposal(proposal!),
                icon: const Icon(CupertinoIcons.lock_fill, size: AppSizes.icon),
                label: Text(l.timingLockProposal(proposal!)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FillDialog extends StatefulWidget {
  const _FillDialog({required this.first});
  final int? first;
  @override
  State<_FillDialog> createState() => _FillDialogState();
}

class _FillDialogState extends State<_FillDialog> {
  late int start = widget.first ?? 540;
  int gap = 60;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l.timingAuto),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l.timingAutoHelp),
          const SizedBox(height: AppSpacing.l),
          TicketCodeLabel(l.timingStart),
          TextButton.icon(
            onPressed: widget.first != null
                ? null
                : () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: start ~/ 60,
                        minute: start % 60,
                      ),
                    );
                    if (time != null && mounted) {
                      setState(() => start = time.hour * 60 + time.minute);
                    }
                  },
            icon: const Icon(CupertinoIcons.clock),
            label: Text(visitClock(start)),
          ),
          TicketCodeLabel(l.timingGap),
          Wrap(
            spacing: AppSpacing.s,
            children: [
              for (final n in [15, 30, 45, 60, 90, 120])
                PillChip(
                  label: l.timingShift(n),
                  isSelected: gap == n,
                  onSelected: () => setState(() => gap = n),
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, (start, gap)),
          child: Text(l.timingApply),
        ),
      ],
    );
  }
}
