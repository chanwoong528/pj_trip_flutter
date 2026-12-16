import 'dart:math' as math;

import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/day_plan.dart';
import 'package:pj_trip/domain/day_route.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_category.dart';
import 'package:pj_trip/domain/visit_time.dart';

export 'package:pj_trip/domain/day_plan.dart' show TravelMode;

enum DurationSource { entered, walkingEstimate, kakao, google }

class TravelLeg {
  const TravelLeg(this.mode, this.minutes, this.source);
  final TravelMode mode;
  final int minutes;
  final DurationSource source;
}

/// 지도 연결이 없을 때도 사용자가 요청한 경우에만 4 km/h 직선 도보를 가정한다.
TravelLeg? approximateWalk(GeoPoint? from, GeoPoint? to) {
  if (from == null ||
      to == null ||
      !GeoPoint.isValid(from.lat, from.lng) ||
      !GeoPoint.isValid(to.lat, to.lng)) {
    return null;
  }
  final minutes = math.max(1, (dayRouteMeters([from, to])! * 60 / 4000).ceil());
  if (minutes >= 1440) return null;
  return TravelLeg(TravelMode.walk, minutes, DurationSource.walkingEstimate);
}

int suggestedStay(PlaceCategory category) => switch (category) {
  PlaceCategory.move => 10,
  PlaceCategory.stay => 15,
  PlaceCategory.food || PlaceCategory.sight => 60,
  _ => 30,
};

/// 첫 장소가 미정일 때만 이른 예약과 마지막 도착 마감에서 출발을 역산한다.
/// 입력한 출발 시각은 유지한다. 이동 시간을 모르는 구간은 역산하지 않는다.
int suggestedDayStart({
  required List<int?> anchors,
  required List<int> stays,
  required List<TravelLeg?> legs,
  required int buffer,
  required PaceLimits limits,
}) {
  if (limits.notBefore case final start?) return start;
  if (anchors.first case final start?) return start;
  var first = 540;
  var elapsed = 0;
  for (final (i, anchor) in anchors.indexed) {
    if (i > 0) {
      final move = legs[i - 1];
      if (move == null) break;
      elapsed += stays[i - 1] + move.minutes;
    }
    if (i == anchors.length - 1 && limits.deadline != null) {
      first = math.min(first, limits.deadline! - elapsed);
    }
    if (anchor != null) {
      first = math.min(first, anchor - elapsed - buffer);
      break;
    }
    if (limits.windows.isNotEmpty && limits.windows[i].close != null) {
      first = math.min(
        first,
        limits.windows[i].close! - math.max<int>(1, stays[i]) - elapsed,
      );
    }
  }
  return math.max(0, first);
}

/// arrival은 실제로 도착할 수 있는 가장 이른 시각, start는 예약 전 대기까지
/// 감안한 방문 시작 시각이다. 늦어도 다음 구간이 예약 시각으로 되감기지 않는다.
typedef StopPace = ({int? arrival, int? start, int? margin, int? leaveBy});

enum HoursIssue { closed, beforeOpening, afterClosing }

/// 영업 시각은 사용자가 입력한 현지 시각이다. 날짜가 없으면 휴무 요일은
/// 미확인 상태로 둔다. 첫 장소 도착 하한은 기존 첫 약속보다 늦을 수도 있다.
class PaceLimits {
  const PaceLimits({
    this.windows = const [],
    this.weekday,
    this.notBefore,
    this.deadline,
    this.allowLateStart = false,
  });
  final List<StopPlan> windows;
  final int? weekday, notBefore, deadline;
  // 실제 지연을 사용자가 알린 경우에만 첫 예약의 지각을 경고로 남긴다.
  final bool allowLateStart;
  PaceLimits without(int index) => PaceLimits(
    windows: windows.isEmpty ? const [] : (List.of(windows)..removeAt(index)),
    weekday: weekday,
    notBefore: notBefore,
    allowLateStart: allowLateStart,
    deadline: deadline,
  );
}

class DayPace {
  const DayPace(
    this.stops,
    this.travel,
    this.stay,
    this.missing,
    this.buffer, {
    this.hours = const {},
    this.deadlineMargin,
    this.uncheckedDays = false,
    this.startDelay = 0,
    this.finish,
  });
  final List<StopPace> stops;
  final int travel;
  final int stay;
  final int missing;
  final int buffer;
  final Map<int, HoursIssue> hours;
  final int? deadlineMargin;
  final bool uncheckedDays;
  final int startDelay;
  final int? finish;
  int get late => stops
      .skip(startDelay > 0 ? 1 : 0)
      .where((s) => (s.margin ?? 0) < 0)
      .length;
  bool get overflows =>
      (finish ?? 0) > 1440 || stops.any((s) => (s.start ?? 0) >= 1440);
  bool get canApply =>
      late == 0 &&
      !overflows &&
      missing == 0 &&
      hours.isEmpty &&
      (deadlineMargin ?? 0) >= 0;
  bool get hasBuffer =>
      canApply && stops.skip(1).every((s) => (s.margin ?? buffer) >= buffer);

  Map<int, String> newTimes(
    List<int> ids,
    List<int?> anchors,
    Set<int> locked,
  ) {
    if (!canApply ||
        ids.length != stops.length ||
        anchors.length != ids.length) {
      return {};
    }
    return {
      for (final (i, id) in ids.indexed)
        if (anchors[i] == null &&
            !locked.contains(id) &&
            stops[i].start != null)
          id: visitClock(stops[i].start!),
    };
  }
}

/// 예약 직전의 선택 일정 하나만 다른 날로 옮기는 미리보기.
/// 원래의 두 일차를 모두 보관해 목록·방문·예약이 바뀌면 적용과 되돌리기를 막는다.
class PaceMove {
  PaceMove._(this.from, this.next, this.adjusted, this.tomorrow, this.place);
  final ModelTrip from, next, adjusted, tomorrow;
  final ModelPlace place;

  static bool movable(ModelPlace p) =>
      !p.visited &&
      p.appointment == null &&
      p.routeLocked != true &&
      !p.timeLocked &&
      p.userCategory != PlaceCategory.stay;

  static PaceMove? preview({
    required ModelTrip from,
    required ModelTrip next,
    required int index,
    required Map<int, String> times,
    DayPlan? inputs,
    ({LegKey key, LegPlan? leg})? redirect,
  }) {
    if (index < 1 ||
        index >= from.places.length - 1 ||
        from.travelId != next.travelId ||
        from.id == next.id ||
        next.tripOrder != from.tripOrder + 1 ||
        next.plan.end != null ||
        !movable(from.places[index])) {
      return null;
    }
    final place = from.places[index];
    final remaining = from.places.where((p) => p.id != place.id).toList();
    final changing = {
      for (final p in remaining)
        if (!p.visited && p.appointment == null && !p.timeLocked) p.id,
    };
    if (!changing.containsAll(times.keys) ||
        times.values.any((t) => visitMinutes(t) == null)) {
      return null;
    }
    final settings = inputs ?? from.plan;
    final legs = Map.of(settings.legs);
    if (redirect != null) {
      legs.remove(redirect.key);
      if (redirect.leg case final direct?) legs[redirect.key] = direct;
    }
    final adjusted = from.copyWith(
      plan: DayPlan(
        first: settings.first,
        end: settings.end,
        reserve: settings.reserve,
        buffer: settings.buffer,
        stops: settings.stops,
        legs: legs,
      ).forPlaces(remaining.map((p) => p.id)),
      places: [
        for (final p in remaining)
          changing.contains(p.id)
              ? p.withVisitTime(times[p.id], estimated: true)
              : p,
      ],
    );
    final tomorrow = next.copyWith(
      plan: next.plan.forPlaces(
        [...next.places.map((p) => p.id), place.id],
        add: {place.id: settings.stop(place.id)},
      ),
      places: [...next.places, place.movedToDay(next.id)],
    );
    return PaceMove._(from, next, adjusted, tomorrow, place);
  }
}

typedef SavePaceMove =
    Future<void> Function(PaceMove move, {required bool undo});

/// 미룬 장소를 거치지 않는 새 구간은 반드시 다시 확인한다. 기존 두 구간을
/// 합산하거나 차·대중교통 시간으로 도보 추정치를 쓰지 않는다.
DayPace withoutStop({
  required List<int?> anchors,
  required List<int> stays,
  required List<TravelLeg?> legs,
  required int first,
  required int buffer,
  required int index,
  required TravelLeg direct,
  PaceLimits limits = const PaceLimits(),
}) {
  if (index < 1 || index >= anchors.length - 1) {
    throw ArgumentError('Invalid stop index');
  }
  return evaluatePace(
    anchors: List.of(anchors)..removeAt(index),
    stays: List.of(stays)..removeAt(index),
    legs: List.of(legs)..replaceRange(index - 1, index + 1, [direct]),
    limits: limits.without(index),
    first: first,
    buffer: buffer,
  );
}

/// 시간표의 기존 시각은 예약으로 보존한다. 이동 시간을 모르는 구간 뒤에는
/// 도착 가능하다고 표시하지 않는다. 다음 예약부터는 독립적으로 다시 계산한다.
DayPace evaluatePace({
  required List<int?> anchors,
  required List<int> stays,
  required List<TravelLeg?> legs,
  required int first,
  required int buffer,
  PaceLimits limits = const PaceLimits(),
}) {
  if (anchors.isEmpty ||
      (limits.windows.isNotEmpty && limits.windows.length != anchors.length) ||
      limits.windows.any((w) => !w.valid) ||
      (limits.weekday != null &&
          (limits.weekday! < 1 || limits.weekday! > 7)) ||
      (limits.notBefore ?? 0) < 0 ||
      (limits.deadline ?? 0) < 0 ||
      (limits.deadline ?? 0) >= 1440 ||
      stays.length != anchors.length ||
      legs.length != anchors.length - 1 ||
      first < 0 ||
      first >= 1440 ||
      buffer < 0 ||
      buffer >= 1440 ||
      anchors.nonNulls.any((v) => v < 0 || v >= 1440) ||
      stays.any((v) => v < 0 || v >= 1440) ||
      legs.nonNulls.any((leg) => leg.minutes < 1 || leg.minutes >= 1440)) {
    throw ArgumentError('Invalid pace input');
  }
  final stops = <StopPace>[];
  int? arrival = limits.notBefore ?? anchors.first ?? first;
  final hours = <int, HoursIssue>{};
  var travel = 0, stay = 0, missing = 0;
  for (final (i, appointment) in anchors.indexed) {
    final leg = i > 0 ? legs[i - 1] : null;
    if (i > 0) {
      final previous = stops.last.start;
      if (leg == null) missing++;
      travel += leg?.minutes ?? 0;
      stay += stays[i - 1];
      arrival = previous == null || leg == null
          ? null
          : previous + stays[i - 1] + leg.minutes;
    }
    var start = appointment == null
        ? arrival
        : math.max(appointment, arrival ?? appointment);
    final window = limits.windows.isEmpty
        ? const StopPlan()
        : limits.windows[i];
    if (window.isClosed(limits.weekday)) {
      hours[i] = HoursIssue.closed;
    } else if (appointment != null && appointment < (window.open ?? 0)) {
      hours[i] = HoursIssue.beforeOpening;
    }
    if (start != null) {
      start = math.max(start, window.open ?? 0);
      if (window.close != null &&
          (start >= window.close! || start + stays[i] > window.close!)) {
        hours[i] ??= HoursIssue.afterClosing;
      }
    }
    stops.add((
      arrival: arrival,
      start: start,
      margin:
          (i == 0 && limits.notBefore == null) ||
              appointment == null ||
              arrival == null
          ? null
          : appointment - arrival,
      leaveBy: leg == null || appointment == null
          ? null
          : appointment - leg.minutes - buffer,
    ));
  }
  return DayPace(
    List.unmodifiable(stops),
    travel,
    stay + stays.last,
    missing,
    buffer,
    hours: Map.unmodifiable(hours),
    finish: stops.last.start == null ? null : stops.last.start! + stays.last,
    startDelay: limits.allowLateStart
        ? math.max(0, -(stops.first.margin ?? 0))
        : 0,
    uncheckedDays:
        limits.weekday == null && limits.windows.any((w) => w.closed != 0),
    deadlineMargin: limits.deadline == null || stops.last.arrival == null
        ? null
        : limits.deadline! - stops.last.arrival!,
  );
}

/// 다음 예약에 필요한 여유를 확보하는 최소한의 체류시간 단축안.
/// 예약을 건너뛰거나 이동 시간, 이미 다녀온 장소, 예약 시각은 손대지 않는다.
List<int>? shortenStays({
  required List<int?> anchors,
  required List<int> stays,
  required List<TravelLeg?> legs,
  required Set<int> protected,
  required int first,
  required int buffer,
  required int target,
  PaceLimits limits = const PaceLimits(),
}) {
  if (target < 1 || target >= anchors.length || anchors[target] == null) {
    return null;
  }
  final plan = evaluatePace(
    limits: limits,
    anchors: anchors,
    stays: stays,
    legs: legs,
    first: first,
    buffer: buffer,
  );
  final margin = plan.stops[target].margin;
  if (margin == null || margin >= buffer) return null;
  var need = buffer - margin;
  final result = List.of(stays);
  for (var i = target - 1; i >= 0 && need > 0; i--) {
    if (!protected.contains(i) && (anchors[i] == null || i == 0)) {
      final cut = math.min(need, math.max(0, stays[i] - 10));
      result[i] -= cut;
      need -= cut;
    }
    if (anchors[i] != null) break;
  }
  if (need > 0) return null;
  // 영업 시작까지 기다리는 시간은 체류를 줄여도 절약되지 않는다.
  final check = evaluatePace(
    anchors: anchors,
    stays: result,
    legs: legs,
    first: first,
    buffer: buffer,
    limits: limits,
  );
  return (check.stops[target].margin ?? -1) >= buffer ? result : null;
}
