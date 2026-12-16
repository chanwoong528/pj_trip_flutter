import 'package:flutter/foundation.dart';

enum TravelMode { walk, drive, transit }

/// Only durations the traveller typed are reusable. A selected transport mode can
/// be remembered without persisting the provider's estimated duration.
typedef LegPlan = ({TravelMode mode, int? minutes});
typedef LegKey = (int, int);

/// A single same-day window, in local minutes. Bit zero denotes Monday.
/// Closing is exclusive for arrival. Finishing exactly at closing is allowed.
@immutable
class StopPlan {
  const StopPlan({this.stay, this.open, this.close, this.closed = 0});

  final int? stay, open, close;
  final int closed;

  bool get hasHours => open != null || close != null || closed != 0;
  bool get isEmpty => stay == null && !hasHours;
  bool isClosed(int? weekday) =>
      weekday != null && (closed & (1 << (weekday - 1))) != 0;

  StopPlan withStay(int? value) =>
      StopPlan(stay: value, open: open, close: close, closed: closed);

  bool get valid =>
      _minute(stay) &&
      _minute(open) &&
      _minute(close) &&
      (close == null || close! > (open ?? 0)) &&
      closed >= 0 &&
      closed <= 127;

  Map<String, Object> toJson() => {
    if (stay != null) 'stay': stay!,
    if (open != null) 'open': open!,
    if (close != null) 'close': close!,
    if (closed != 0) 'closed': closed,
  };

  factory StopPlan.fromJson(Map<String, Object?> row) {
    final result = StopPlan(
      stay: row['stay'] as int?,
      open: row['open'] as int?,
      close: row['close'] as int?,
      closed: row['closed'] as int? ?? 0,
    );
    if (!result.valid) throw const FormatException('Invalid visiting hours.');
    return result;
  }

  @override
  bool operator ==(Object other) =>
      other is StopPlan &&
      other.stay == stay &&
      other.open == open &&
      other.close == close &&
      other.closed == closed;

  @override
  int get hashCode => Object.hash(stay, open, close, closed);
}

bool _minute(int? value) => value == null || value >= 0 && value < 1440;

/// Settings are keyed by visit IDs, never by row numbers. A changed route can
/// reuse A → B, but not A → C or B → A. Backup maps IDs to day-local indices.
@immutable
class DayPlan {
  const DayPlan.empty()
    : first = null,
      end = null,
      reserve = 0,
      buffer = 10,
      stops = const {},
      legs = const {};

  DayPlan({
    this.first,
    this.end,
    this.reserve = 0,
    this.buffer = 10,
    Map<int, StopPlan> stops = const {},
    Map<LegKey, LegPlan> legs = const {},
  }) : stops = Map.unmodifiable({
         for (final e in stops.entries)
           if (!e.value.isEmpty) e.key: e.value,
       }),
       legs = Map.unmodifiable(legs) {
    if (!_minute(first) ||
        !_minute(end) ||
        !_minute(buffer) ||
        reserve < 0 ||
        reserve > (end ?? 0) ||
        stops.values.any((p) => !p.valid) ||
        legs.entries.any(
          (e) =>
              e.key.$1 == e.key.$2 ||
              !_minute(e.value.minutes) ||
              e.value.minutes == 0,
        )) {
      throw const FormatException('Invalid day plan.');
    }
  }

  /// Earliest first visit, train/flight departure (or finish time), and
  /// required lead time. The deadline is arrival at the final stop.
  final int? first, end;
  final int reserve, buffer;
  final Map<int, StopPlan> stops;
  final Map<LegKey, LegPlan> legs;
  int? get deadline => end == null ? null : end! - reserve;
  bool get hasDaySettings => first != null || end != null || buffer != 10;
  bool get isEmpty => !hasDaySettings && stops.isEmpty && legs.isEmpty;

  StopPlan stop(int id) => stops[id] ?? const StopPlan();

  DayPlan forPlaces(Iterable<int> ids, {Map<int, StopPlan> add = const {}}) {
    final keep = ids.toSet();
    return DayPlan(
      first: first,
      end: end,
      reserve: reserve,
      buffer: buffer,
      stops: {
        for (final id in keep)
          if ((add[id] ?? stops[id]) case final value?) id: value,
      },
      legs: {
        for (final e in legs.entries)
          if (keep.contains(e.key.$1) && keep.contains(e.key.$2))
            e.key: e.value,
      },
    );
  }

  /// 기존 ID에서 새 ID로 바꿀 때 같은 방향으로 남은 구간만 가져온다.
  DayPlan rekey(
    Map<int, int> mapping, {
    bool keepEnd = true,
    bool includeStops = true,
  }) => DayPlan(
    first: first,
    end: keepEnd ? end : null,
    reserve: keepEnd ? reserve : 0,
    buffer: buffer,
    stops: {
      if (includeStops)
        for (final e in stops.entries)
          if (mapping[e.key] case final id?) id: e.value,
    },
    legs: {
      for (final e in legs.entries)
        if (mapping.containsKey(e.key.$1) && mapping.containsKey(e.key.$2))
          (mapping[e.key.$1]!, mapping[e.key.$2]!): e.value,
    },
  );

  Map<String, Object> get settings => {
    if (first != null) 'first': first!,
    if (end != null) 'end': end!,
    if (reserve != 0) 'reserve': reserve,
    if (buffer != 10) 'buffer': buffer,
  };

  Map<String, Object> toBackup(List<int> ids) {
    final indices = {for (final (i, id) in ids.indexed) id: i};
    return {
      ...settings,
      if (stops.isNotEmpty)
        'stops': [
          for (final (i, id) in ids.indexed)
            if (stops[id] case final value?) {'index': i, ...value.toJson()},
        ],
      if (legs.isNotEmpty)
        'legs': [
          for (final e in legs.entries)
            if (indices.containsKey(e.key.$1) && indices.containsKey(e.key.$2))
              {
                'from': indices[e.key.$1]!,
                'to': indices[e.key.$2]!,
                'mode': e.value.mode.name,
                if (e.value.minutes != null) 'minutes': e.value.minutes!,
              },
        ],
    };
  }

  static LegPlan readLeg(Map<String, Object?> row) {
    final mode = TravelMode.values
        .where((m) => m.name == row['mode'])
        .firstOrNull;
    if (mode == null) throw const FormatException('Invalid transport mode.');
    return (mode: mode, minutes: row['minutes'] as int?);
  }

  factory DayPlan.fromBackup(Map<String, Object?>? data, List<int> ids) {
    if (data == null) return const DayPlan.empty();
    int key(Object? index) {
      if (index is! int || index < 0 || index >= ids.length) {
        throw const FormatException('Invalid visit index.');
      }
      return ids[index];
    }

    final stops = <int, StopPlan>{};
    for (final row
        in (data['stops'] as List? ?? []).cast<Map<String, Object?>>()) {
      final id = key(row['index']);
      if (stops.containsKey(id)) {
        throw const FormatException('Duplicate visit.');
      }
      stops[id] = StopPlan.fromJson(row);
    }
    final legs = <LegKey, LegPlan>{};
    for (final row
        in (data['legs'] as List? ?? []).cast<Map<String, Object?>>()) {
      final pair = (key(row['from']), key(row['to']));
      if (legs.containsKey(pair)) throw const FormatException('Duplicate leg.');
      legs[pair] = readLeg(row);
    }
    return DayPlan(
      first: data['first'] as int?,
      end: data['end'] as int?,
      reserve: data['reserve'] as int? ?? 0,
      buffer: data['buffer'] as int? ?? 10,
      stops: stops,
      legs: legs,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DayPlan &&
      first == other.first &&
      end == other.end &&
      reserve == other.reserve &&
      buffer == other.buffer &&
      mapEquals(stops, other.stops) &&
      mapEquals(legs, other.legs);

  @override
  int get hashCode => Object.hash(
    first,
    end,
    reserve,
    buffer,
    Object.hashAllUnordered(stops.entries.map((e) => (e.key, e.value))),
    Object.hashAllUnordered(legs.entries.map((e) => (e.key, e.value))),
  );
}
