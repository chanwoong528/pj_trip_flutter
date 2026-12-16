import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/plan_fields.dart';
import 'package:pj_trip/domain/day_plan.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/google_attribution.dart';
import 'package:pj_trip/components/ui/guard_draft.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_category.dart';
import 'package:pj_trip/domain/trip_pace.dart';
import 'package:pj_trip/domain/visit_time.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/service_navigation.dart';
import 'package:pj_trip/services/travel_duration.dart';

/// 지도 API의 응답은 폐기한다. 사용자가 확인한 시각과 직접 입력한 조건만 돌려준다.
class ScreenTripPace extends StatefulWidget {
  const ScreenTripPace({
    super.key,
    required this.trip,
    required this.domestic,
    required this.values,
    required this.locked,
    this.estimates,
    this.labels = const {},
    this.points = const {},
    this.service,
    this.nextDay,
    this.onMove,
    this.onPlan,
    this.weekday,
    this.arrival,
    this.wholeDay,
  });
  final ModelTrip trip;
  final bool domestic;
  final Map<int, String?> values;
  final Set<int> locked;
  final Set<int>? estimates;
  final Map<int, String> labels;
  final Map<int, GeoPoint> points;
  final TravelDuration? service;
  final int? weekday;

  /// 여행 중 다음 장소의 예상 도착 시각. 계획한 출발 조건을 덮어쓰지 않는다.
  final int? arrival;
  final ModelTrip? wholeDay;
  final void Function(DayPlan plan, bool conditionsOnly)? onPlan;
  final ModelTrip? nextDay;
  final Future<void> Function(PaceMove)? onMove;
  @override
  State<ScreenTripPace> createState() => _ScreenTripPaceState();
}

class _ScreenTripPaceState extends State<ScreenTripPace> {
  late final _places = widget.trip.places;
  late final _lookup = widget.service ?? TravelDuration();
  late final _anchors = [
    for (final place in _places)
      if (!place.visited &&
          !widget.locked.contains(place.id) &&
          (widget.estimates?.contains(place.id) ?? place.timeEstimated))
        null
      else
        visitMinutes(widget.values[place.id]),
  ];
  late final _protected = {
    for (final (i, p) in _places.indexed)
      if (p.visited || widget.locked.contains(p.id)) i,
  };
  late final _initial = widget.trip.plan;
  late final _defaultStays = [
    for (final p in _places) suggestedStay(p.userCategory ?? PlaceCategory.etc),
  ];
  late final _windows = [for (final p in _places) _initial.stop(p.id)];
  late final _stays = [
    for (final (i, w) in _windows.indexed) w.stay ?? _defaultStays[i],
  ];
  LegKey _key(int i) => (_places[i].id, _places[i + 1].id);
  late final _stored = [
    for (var i = 0; i < _places.length - 1; i++) _initial.legs[_key(i)],
  ];
  late final _modes = [
    for (final input in _stored) input?.mode ?? TravelMode.walk,
  ];
  late final _legs = <TravelLeg?>[
    for (final (i, input) in _stored.indexed)
      if (input?.minutes case final n?)
        TravelLeg(_modes[i], n, DurationSource.entered)
      else if (widget.arrival != null && _modes[i] == TravelMode.walk)
        approximateWalk(_point(i), _point(i + 1))
      else
        null,
  ];
  late final _walks = [
    for (var i = 0; i < _legs.length; i++)
      approximateWalk(_point(i), _point(i + 1)),
  ];
  late DayBounds _bounds = (
    first: _initial.first,
    end: _initial.end,
    reserve: _initial.reserve,
  );
  int get _first =>
      widget.arrival ??
      _bounds.first ??
      visitMinutes(widget.values[_places.first.id]) ??
      suggestedDayStart(
        anchors: _anchors,
        stays: _stays,
        legs: _legs,
        buffer: _buffer,
        limits: _limits,
      );
  late int _buffer = _initial.buffer;
  PaceLimits get _limits => PaceLimits(
    windows: _windows,
    weekday: widget.weekday,
    deadline: _bounds.end == null ? null : _bounds.end! - _bounds.reserve,
    notBefore: widget.arrival ?? _bounds.first,
    allowLateStart: widget.arrival != null,
  );
  DayPlan get _inputs {
    final legs = Map.of(_initial.legs);
    for (final (i, leg) in _legs.indexed) {
      final key = _key(i);
      final minutes = leg?.source == DurationSource.entered
          ? leg!.minutes
          : null;
      if (minutes == null && _modes[i] == TravelMode.walk) {
        legs.remove(key);
      } else {
        legs[key] = (mode: _modes[i], minutes: minutes);
      }
    }
    return DayPlan(
      first: _bounds.first,
      end: _bounds.end,
      reserve: _bounds.reserve,
      buffer: _buffer,
      stops: {
        ..._initial.stops,
        for (final (i, p) in _places.indexed)
          p.id: _windows[i].withStay(
            _stays[i] == _defaultStays[i] && _windows[i].stay == null
                ? null
                : _stays[i],
          ),
      },
      legs: legs,
    );
  }

  int? _working;
  int _generation = 0;
  String? _error;
  List<int>? _beforeShorten;
  AppLocalizations get l => AppLocalizations.of(context);
  AppColors get c => AppColors.of(context);
  GeoPoint? _point(int i) => _places[i].pin ?? widget.points[_places[i].id];
  String _name(int i) =>
      widget.labels[_places[i].id] ??
      _places[i].userGivenName ??
      l.placeLabel(i + 1);
  String get _provider => widget.domestic ? 'Kakao Mobility' : 'Google Maps';
  String _label(TravelMode mode) => switch (mode) {
    TravelMode.walk => l.paceWalk,
    TravelMode.drive => l.paceDrive,
    TravelMode.transit => l.paceTransit,
  };
  bool _supports(int i) => _lookup.supports(
    _places[i],
    _places[i + 1],
    _modes[i],
    domestic: widget.domestic,
  );
  bool get _busy => _working != null;
  @override
  void dispose() {
    if (widget.service == null) _lookup.close();
    super.dispose();
  }

  Future<void> _lookupLegs(Iterable<int> indices) async {
    if (_busy) return;
    final id = ++_generation;
    bool active() => mounted && _generation == id;
    setState(() => _error = null);
    for (final i in indices.take(12)) {
      if (!active()) return;
      setState(() => _working = i);
      try {
        final leg = await _lookup.lookup(
          _places[i],
          _places[i + 1],
          _modes[i],
          domestic: widget.domestic,
        );
        if (!active()) return;
        _legs[i] = leg;
      } on DurationLookupFailed catch (e) {
        if (!active()) return;
        _error = e.limited ? l.searchQuotaExceeded : l.paceFetchFailed;
        if (e.limited) break;
      }
    }
    if (active()) setState(() => _working = null);
  }

  Future<void> _editMinutes(
    String label,
    int? old,
    ValueChanged<int> set, {
    bool allowZero = true,
  }) async {
    final minimum = allowZero ? 0 : 1;
    final result = await showDialog<int>(
      context: context,
      builder: (context) {
        int? current = old;
        String? error;
        return StatefulBuilder(
          builder: (context, refresh) {
            void save() {
              final n = current;
              if (n == null || n < minimum || n >= 1440) {
                refresh(() => error = l.paceRange(minimum));
                return;
              }
              Navigator.pop(context, n);
            }

            return AlertDialog(
              scrollable: true,
              title: Text(label),
              content: TextFormField(
                key: const ValueKey('pace-input'),
                autofocus: true,
                initialValue: old?.toString(),
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                decoration: InputDecoration(
                  labelText: l.paceHint,
                  errorText: error,
                  errorMaxLines: 2,
                ),
                onChanged: (s) => current = int.tryParse(s),
                onFieldSubmitted: (_) => save(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.cancel),
                ),
                FilledButton(
                  key: const ValueKey('pace-confirm'),
                  onPressed: save,
                  child: Text(l.save),
                ),
              ],
            );
          },
        );
      },
    );
    if (!mounted || result == null) return;
    setState(() {
      set(result);
      _beforeShorten = null;
    });
  }

  Future<void> _startTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _first ~/ 60, minute: _first % 60),
    );
    if (t != null && mounted) {
      final first = t.hour * 60 + t.minute;
      setState(
        () => _bounds = (
          first: first,
          end: _bounds.end,
          reserve: _bounds.reserve,
        ),
      );
    }
  }

  void _fillWalks() {
    setState(() {
      for (final (i, walk) in _walks.indexed) {
        if (_modes[i] == TravelMode.walk && _legs[i] == null) _legs[i] = walk;
      }
    });
  }

  int? _flexibleStop(int target) {
    if (widget.nextDay == null ||
        widget.nextDay?.plan.end != null ||
        _places[target].visited) {
      return null;
    }
    for (var i = target - 1; i > 0; i--) {
      if (_anchors[i] != null) break;
      if (!_protected.contains(i) && PaceMove.movable(_places[i])) return i;
    }
    return null;
  }

  Future<void> _move(int index, int target) async {
    final next = widget.nextDay;
    final save = widget.onMove;
    if (next == null || save == null || _busy) return;
    final day = l.dayLabel(next.tripOrder);
    final walk =
        _legs[index - 1]?.source == DurationSource.walkingEstimate &&
            _legs[index]?.source == DurationSource.walkingEstimate
        ? approximateWalk(_point(index - 1), _point(index + 1))
        : null;
    var minutes = walk?.minutes;
    var edited = false;
    var saving = false;
    String? error;
    final moved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) {
          final duration = minutes;
          final valid = duration != null && duration > 0 && duration < 1440;
          final after = valid
              ? withoutStop(
                  anchors: _anchors,
                  stays: _stays,
                  legs: _legs,
                  first: _first,
                  buffer: _buffer,
                  limits: _limits,
                  index: index,
                  direct: !edited && walk != null
                      ? walk
                      : TravelLeg(
                          _modes[index],
                          duration,
                          DurationSource.entered,
                        ),
                )
              : null;
          final arrival = after?.stops[target - 1].arrival;
          final margin = after?.stops[target - 1].margin;
          final proposal = after == null || !after.canApply
              ? null
              : PaceMove.preview(
                  from: widget.wholeDay ?? widget.trip,
                  next: next,
                  inputs: _inputs,
                  redirect: (
                    key: (_places[index - 1].id, _places[index + 1].id),
                    leg: !edited && walk != null
                        ? null
                        : (mode: _modes[index], minutes: duration),
                  ),
                  index:
                      widget.wholeDay?.places.indexWhere(
                        (p) => p.id == _places[index].id,
                      ) ??
                      index,
                  times: after.newTimes(
                    [
                      for (final (i, p) in _places.indexed)
                        if (i != index) p.id,
                    ],
                    List.of(_anchors)..removeAt(index),
                    {
                      ...widget.locked,
                      for (final p in _places)
                        if (p.visited) p.id,
                    },
                  ),
                );
          return PopScope<bool>(
            canPop: !saving,
            child: AlertDialog(
              scrollable: true,
              title: Text(l.pacePostpone(_name(index), day)),
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l.paceMoveInfo(day), style: AppTextStyles.subRegular),
                  const SizedBox(height: AppSpacing.l),
                  Text(
                    '${_name(index - 1)} → ${_name(index + 1)}',
                    style: AppTextStyles.subStrong,
                  ),
                  const SizedBox(height: AppSpacing.s),
                  TextFormField(
                    key: const ValueKey('pace-direct'),
                    enabled: !saving,
                    initialValue: minutes?.toString(),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    decoration: InputDecoration(
                      labelText: l.paceDirect,
                      suffixText: l.paceHint,
                      errorText: edited && !valid ? l.paceRange(1) : null,
                      errorMaxLines: 2,
                    ),
                    onChanged: (s) => refresh(() {
                      minutes = int.tryParse(s);
                      edited = true;
                      error = null;
                    }),
                  ),
                  if (walk != null && !edited)
                    Text(
                      l.paceEstimateHint,
                      style: AppTextStyles.caption.copyWith(color: c.inkSub),
                    ),
                  if (arrival != null && margin != null) ...[
                    const SizedBox(height: AppSpacing.m),
                    Text(_name(target), style: AppTextStyles.subStrong),
                    Text(
                      margin < 0
                          ? l.paceLate(_clock(arrival), -margin)
                          : l.paceMargin(_clock(arrival), margin),
                      style: AppTextStyles.body.copyWith(
                        color: margin < 0 ? c.danger : c.ink,
                      ),
                    ),
                    if (margin >= 0 && proposal == null)
                      Text(
                        l.paceOtherLate,
                        style: AppTextStyles.caption.copyWith(color: c.danger),
                      ),
                  ],
                  if (error != null)
                    Text(
                      error!,
                      style: AppTextStyles.subStrong.copyWith(color: c.danger),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(ctx, false),
                  child: Text(l.cancel),
                ),
                TextButton(
                  key: const ValueKey('pace-move-save'),
                  onPressed: saving || proposal == null
                      ? null
                      : () async {
                          refresh(() => saving = true);
                          try {
                            await save(proposal);
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } catch (e) {
                            if (ctx.mounted) {
                              refresh(() {
                                saving = false;
                                error = e is StaleDayRoute
                                    ? l.routeStale
                                    : l.errorOccurred;
                              });
                            }
                          }
                        },
                  child: saving
                      ? const CupertinoActivityIndicator()
                      : Text(l.paceMoveConfirm),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (moved == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final result = evaluatePace(
      anchors: _anchors,
      stays: _stays,
      legs: _legs,
      first: _first,
      buffer: _buffer,
      limits: _limits,
    );
    final additions = result.newTimes(
      _places.map((p) => p.id).toList(),
      _anchors,
      {
        ...widget.locked,
        for (final p in _places)
          if (p.visited) p.id,
      },
    );
    final lookup = [
      for (var i = 0; i < _legs.length; i++)
        if (_supports(i) &&
            (_legs[i] == null ||
                _legs[i]?.source == DurationSource.walkingEstimate))
          i,
    ];
    final canWalk = _walks.indexed.any(
      (e) =>
          e.$2 != null &&
          _legs[e.$1] == null &&
          _modes[e.$1] == TravelMode.walk,
    );
    final estimated = _legs.any(
      (leg) => leg?.source == DurationSource.walkingEstimate,
    );
    final inputs = _inputs;
    final changed = inputs != _initial;
    final canKeep = widget.onPlan != null && widget.arrival == null && changed;
    final summary = result.overflows
        ? l.paceMidnight
        : result.late > 0
        ? l.paceWarn(result.late)
        : result.hours.isNotEmpty
        ? l.checkOpeningHours
        : (result.deadlineMargin ?? 0) < 0
        ? l.planMissed(-result.deadlineMargin!)
        : result.missing > 0
        ? l.paceMissing(result.missing)
        : l.paceEnd(visitClock(result.stops.last.arrival!));
    return GuardDraft<Map<int, String>>(
      dirty:
          changed ||
          widget.arrival == null &&
              _legs.nonNulls.any((e) => e.source != DurationSource.entered),
      onStop: _busy
          ? () => setState(() {
              _generation++;
              _working = null;
            })
          : null,
      child: Scaffold(
        appBar: AppBar(title: Text(l.paceTitle)),
        body: SafeArea(
          top: false,
          child: AbsorbPointer(
            absorbing: _busy,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.s,
                AppSpacing.screen,
                AppSpacing.xxl,
              ),
              children: [
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.l),
                    decoration: BoxDecoration(
                      color: c.ink,
                      borderRadius: BorderRadius.circular(AppRadius.ticket),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          summary,
                          style: AppTextStyles.title.copyWith(color: c.onInk),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${l.paceMove(result.travel)}  ·  ${l.paceVisit(result.stay)}',
                          style: AppTextStyles.subStrong.copyWith(
                            color: c.onInk,
                          ),
                        ),
                        if (estimated)
                          Text(
                            l.paceMayWalk,
                            style: AppTextStyles.caption.copyWith(
                              color: c.onInk,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.m),
                if (widget.arrival case final arrival?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s),
                    child: Text(
                      l.delayStart(_name(0), _clock(arrival)),
                      style: AppTextStyles.headline,
                    ),
                  ),
                if (result.startDelay > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s),
                    child: Text(
                      l.delayFirstLate(result.startDelay),
                      style: AppTextStyles.subStrong.copyWith(color: c.danger),
                    ),
                  ),
                if (result.uncheckedDays)
                  Text(
                    l.unverifiedClosedDays,
                    style: AppTextStyles.subStrong.copyWith(color: c.coralText),
                  ),
                if (_limits.deadline case final deadline?)
                  Text(
                    l.planReach(
                      _name(_places.length - 1),
                      visitClock(deadline),
                    ),
                    style: AppTextStyles.subStrong.copyWith(
                      color: (result.deadlineMargin ?? 0) < 0
                          ? c.danger
                          : c.coralText,
                    ),
                  ),
                Text(
                  l.paceHelp,
                  style: AppTextStyles.subRegular.copyWith(color: c.inkSub),
                ),
                Wrap(
                  spacing: AppSpacing.s,
                  children: [
                    if (_anchors.first == null && widget.arrival == null)
                      ActionChip(
                        label: Text('${l.paceStart}  ${visitClock(_first)}'),
                        onPressed: _startTime,
                      ),
                    if (widget.arrival == null)
                      ActionChip(
                        key: const ValueKey('pace-bounds'),
                        avatar: const Icon(
                          CupertinoIcons.calendar_today,
                          size: 17,
                        ),
                        label: Text(l.planBounds),
                        onPressed: () async {
                          final v = await editDayBounds(
                            context,
                            _bounds,
                            _name(_places.length - 1),
                          );
                          if (v != null && mounted) setState(() => _bounds = v);
                        },
                      ),
                    ActionChip(
                      label: Text('${l.paceBuffer}  ${l.paceMin(_buffer)}'),
                      onPressed: () => _editMinutes(
                        l.paceBuffer,
                        _buffer,
                        (n) => _buffer = n,
                      ),
                    ),
                  ],
                ),
                if (_legs.length > 1)
                  Wrap(
                    spacing: AppSpacing.s,
                    children: [
                      for (final mode in TravelMode.values)
                        ChoiceChip(
                          label: Text(_label(mode)),
                          selected: _modes.every((m) => m == mode),
                          onSelected: (_) => setState(() {
                            for (var i = 0; i < _legs.length; i++) {
                              if (_modes[i] != mode &&
                                  _legs[i]?.source != DurationSource.entered) {
                                _modes[i] = mode;
                                _legs[i] = null;
                              }
                            }
                          }),
                        ),
                    ],
                  ),
                if (canWalk || estimated)
                  Text(
                    l.paceEstimateHint,
                    style: AppTextStyles.caption.copyWith(color: c.inkSub),
                  ),
                if (canWalk)
                  TextButton.icon(
                    key: const ValueKey('pace-walk'),
                    onPressed: _fillWalks,
                    icon: const Icon(Icons.directions_walk),
                    label: Text(l.paceEstimate),
                  ),
                if (_modes.indexed.any((e) => _supports(e.$1)))
                  Text(
                    l.paceApiHint(_provider),
                    style: AppTextStyles.caption.copyWith(color: c.inkSub),
                  ),
                if (lookup.isNotEmpty)
                  WeakButton(
                    key: const ValueKey('pace-lookup'),
                    onPressed: () => _lookupLegs(lookup),
                    isLoading: _busy,
                    label: l.paceFetch(lookup.take(12).length),
                  ),
                if (_legs.any((l) => l?.source == DurationSource.google))
                  const GoogleAttribution(),
                if (_error != null)
                  Text(
                    _error!,
                    style: AppTextStyles.caption.copyWith(color: c.danger),
                  ),
                if (_beforeShorten != null)
                  TextButton.icon(
                    onPressed: () => setState(() {
                      _stays.setAll(0, _beforeShorten!);
                      _beforeShorten = null;
                    }),
                    icon: const Icon(CupertinoIcons.arrow_uturn_left),
                    label: Text(l.paceUndo),
                  ),
                const SizedBox(height: AppSpacing.m),
                for (final (i, stop) in result.stops.indexed) ...[
                  _stopCard(i, stop, result.hours[i]),
                  if (i < _legs.length) _leg(i),
                ],
                const SizedBox(height: AppSpacing.l),
                Text(
                  widget.onPlan == null ? l.paceOnlyTimes : l.paceRemember,
                  style: AppTextStyles.caption.copyWith(color: c.inkSub),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.s,
            AppSpacing.screen,
            AppSpacing.m,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (canKeep && !result.canApply)
                TextButton(
                  key: const ValueKey('pace-keep'),
                  onPressed: _busy
                      ? null
                      : () {
                          widget.onPlan!(inputs, true);
                          Navigator.pop(context, <int, String>{});
                        },
                  child: Text(l.paceKeep),
                ),
              PrimaryButton(
                key: const ValueKey('pace-apply'),
                label: widget.arrival != null
                    ? l.delayPreview
                    : result.canApply && additions.isEmpty
                    ? changed && widget.onPlan != null
                          ? l.paceApplyConditions
                          : l.paceNothing
                    : l.paceReview,
                onPressed: _busy || !result.canApply
                    ? null
                    : () {
                        widget.onPlan?.call(inputs, false);
                        Navigator.pop(context, additions);
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _leg(int i) {
    final leg = _legs[i];
    final dest = _places[i + 1];
    final uri = PlaceLinkTarget.ofPlace(
      dest,
      fallbackLabel: _name(i + 1),
    ).directionsUri;
    final source = switch (leg?.source) {
      null => null,
      DurationSource.entered => l.paceSourceManual,
      DurationSource.walkingEstimate => l.paceSourceWalk,
      DurationSource.kakao ||
      DurationSource.google => l.paceSourceLive(_provider),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.s,
        horizontal: AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.s,
            children: [
              DropdownButton<TravelMode>(
                value: _modes[i],
                items: [
                  for (final mode in TravelMode.values)
                    DropdownMenuItem(
                      value: mode,
                      child: Text(
                        _label(mode),
                        style: AppTextStyles.subRegular,
                      ),
                    ),
                ],
                onChanged: (v) {
                  if (v != null && _modes[i] != v) {
                    setState(() {
                      _modes[i] = v;
                      _legs[i] = null;
                    });
                  }
                },
              ),
              TextButton(
                key: ValueKey('pace-leg-$i'),
                onPressed: () => _editMinutes(
                  l.paceCheck(_name(i + 1)),
                  leg?.minutes,
                  (n) => _legs[i] = TravelLeg(
                    _modes[i],
                    n,
                    DurationSource.entered,
                  ),
                  allowZero: false,
                ),
                child: Text(
                  leg == null ? l.paceEnter : l.paceMove(leg.minutes),
                ),
              ),
              if (leg != null)
                IconButton(
                  key: ValueKey('pace-clear-$i'),
                  tooltip: l.planClear(l.paceMove(leg.minutes)),
                  icon: const Icon(CupertinoIcons.xmark_circle, size: 18),
                  onPressed: () => setState(() => _legs[i] = null),
                ),
              if (uri != null)
                IconButton(
                  tooltip: l.directions,
                  icon: const Icon(CupertinoIcons.arrow_turn_up_right),
                  onPressed: () async {
                    if (!await openMapUri(uri) && mounted) {
                      showAppSnackBar(
                        context,
                        l.directionsFailed,
                        isError: true,
                      );
                    }
                  },
                ),
              if (_supports(i) && leg?.source != DurationSource.entered)
                IconButton(
                  tooltip: l.paceFetchOne,
                  onPressed: () => _lookupLegs([i]),
                  icon: _working == i
                      ? const CupertinoActivityIndicator()
                      : const Icon(CupertinoIcons.refresh),
                ),
            ],
          ),
          if (source != null)
            Text(
              source,
              style: AppTextStyles.caption.copyWith(color: c.inkSub),
            ),
        ],
      ),
    );
  }

  String _clock(int minute) =>
      minute >= 1440 ? l.paceOvernight(visitClock(minute)) : visitClock(minute);

  Widget _stopCard(int i, StopPace stop, HoursIssue? issue) {
    final margin = stop.margin;
    final fixed = _anchors[i];
    final time = fixed ?? stop.start;
    final conflict = margin != null && margin < 0;
    final candidate = conflict ? _flexibleStop(i) : null;
    final proposal = margin != null && margin < _buffer
        ? shortenStays(
            anchors: _anchors,
            stays: _stays,
            legs: _legs,
            protected: _protected,
            first: _first,
            buffer: _buffer,
            target: i,
            limits: _limits,
          )
        : null;
    return Container(
      decoration: BoxDecoration(
        color: c.ticket,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: conflict || issue != null ? c.danger : c.line,
        ),
      ),
      padding: const EdgeInsets.all(AppSpacing.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                time == null ? '--:--' : _clock(time),
                style: AppTextStyles.monoTime.copyWith(
                  color: conflict ? c.danger : c.ink,
                ),
              ),
              const SizedBox(width: AppSpacing.m),
              Expanded(child: Text(_name(i), style: AppTextStyles.rowTitle)),
              if (fixed != null)
                Icon(
                  CupertinoIcons.lock_fill,
                  size: 16,
                  color: c.inkSub,
                  semanticLabel: l.paceFixed,
                ),
            ],
          ),
          if (margin != null) ...[
            const SizedBox(height: AppSpacing.s),
            Text(
              conflict
                  ? l.paceLate(_clock(stop.arrival!), -margin)
                  : l.paceMargin(_clock(stop.arrival!), margin),
              style: AppTextStyles.subStrong.copyWith(
                color: conflict ? c.danger : c.ink,
              ),
            ),
            if (stop.leaveBy != null)
              Text(
                stop.leaveBy! < 0
                    ? l.leavePrevDay(visitClock(stop.leaveBy! % 1440))
                    : l.paceFromLast(visitClock(stop.leaveBy!)),
                style: AppTextStyles.caption.copyWith(color: c.inkSub),
              ),
            if (proposal != null)
              TextButton.icon(
                key: ValueKey('make-room-$i'),
                onPressed: () => setState(() {
                  _beforeShorten = List.of(_stays);
                  _stays.setAll(0, proposal);
                }),
                icon: const Icon(CupertinoIcons.clock),
                label: Text(l.paceFix(_buffer - margin)),
              ),
            if (conflict && proposal == null)
              Text(
                l.paceReviewEdit,
                style: AppTextStyles.caption.copyWith(color: c.inkSub),
              ),
            if (candidate != null)
              if (widget.onMove == null || _legs.contains(null))
                Text(
                  widget.onMove == null
                      ? l.paceBeforeMove
                      : l.paceMoveRemaining,
                  style: AppTextStyles.caption.copyWith(color: c.inkSub),
                )
              else
                TextButton.icon(
                  key: ValueKey('pace-move-$candidate'),
                  onPressed: () => _move(candidate, i),
                  icon: const Icon(CupertinoIcons.calendar),
                  label: Text(
                    l.pacePostpone(
                      _name(candidate),
                      l.dayLabel(widget.nextDay!.tripOrder),
                    ),
                  ),
                ),
          ] else if (stop.arrival == null)
            Text(
              l.paceNoTime,
              style: AppTextStyles.caption.copyWith(color: c.inkSub),
            ),
          if (issue != null)
            Text(switch (issue) {
              HoursIssue.closed => l.planClosed,
              HoursIssue.beforeOpening => l.planTooEarly,
              HoursIssue.afterClosing => l.planTooLate,
            }, style: AppTextStyles.subStrong.copyWith(color: c.danger))
          else if (stop.arrival != null &&
              _windows[i].open != null &&
              _windows[i].open! > stop.arrival!)
            Text(
              l.planWait(_windows[i].open! - stop.arrival!),
              style: AppTextStyles.caption.copyWith(color: c.inkSub),
            ),
          Wrap(
            spacing: 6,
            children: [
              TextButton.icon(
                key: ValueKey('pace-stay-$i'),
                icon: const Icon(CupertinoIcons.pencil, size: 16),
                onPressed: () =>
                    _editMinutes(l.paceStay, _stays[i], (n) => _stays[i] = n),
                label: Text(l.paceVisit(_stays[i])),
              ),
              TextButton.icon(
                key: ValueKey('pace-hours-$i'),
                icon: const Icon(CupertinoIcons.clock, size: 16),
                label: Text(describeHours(context, _windows[i])),
                onPressed: () async {
                  final updated = await editStopPlan(
                    context,
                    name: _name(i),
                    initial: _windows[i],
                    viewUri: PlaceLinkTarget.ofPlace(
                      _places[i],
                      fallbackLabel: _name(i),
                    ).viewUri,
                  );
                  if (updated != null && mounted) {
                    setState(() {
                      _windows[i] = updated;
                      _beforeShorten = null;
                    });
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
