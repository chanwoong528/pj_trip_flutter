import 'package:pj_trip/domain/day_route.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/domain/day_plan.dart';
import 'package:pj_trip/domain/route_schedule.dart';
import 'package:pj_trip/domain/visit_time.dart';

/// 원래 행 번호만 돌려준다. 같은 이름을 두 번 방문해도 서로 다른 일정이다.
/// 숙소를 고른 경우에만 그 행을 각 일차의 출발·도착으로 반복한다.
typedef CoursePlan = ({
  List<List<int>> days,
  double meters,
  List<int> conflicts,
  List<int?> starts,
  bool unknown,
  bool uncheckedDays,
  bool checked,
  bool adjustedForHours,
});

double pointDistance(GeoPoint a, GeoPoint b) => dayRouteMeters([a, b])!;

/// 한 목록을 비슷한 개수의 날들로 나눈다. 시각이 정해진 행은 원래 순서와
/// 해당 칸을 보존하고, 나머지 칸만 가까운 후보들로 채운 뒤 일차별로 최적화한다.
/// 위치가 하나라도 비면 추측하지 않는다.
CoursePlan? planCourseDays({
  required List<CourseStop> stops,
  required List<GeoPoint?> points,
  required int days,
  int? hotel,
  DateTime? startDate,
  Map<int, int> fixedDays = const {},
  DayPlan schedule = const DayPlan.empty(),
}) {
  if (stops.length != points.length ||
      days < 1 ||
      days > 30 ||
      days > stops.length - (hotel == null ? 0 : 1) ||
      (hotel != null &&
          (hotel < 0 || hotel >= stops.length || stops[hotel].time != null)) ||
      fixedDays.entries.any(
        (e) =>
            e.key < 0 ||
            e.key >= stops.length ||
            e.key == hotel ||
            e.value < 1 ||
            e.value > days,
      ) ||
      points.any((p) => p == null || !GeoPoint.isValid(p.lat, p.lng))) {
    return null;
  }
  final places = [
    for (var i = 0; i < stops.length; i++)
      if (i != hotel) i,
  ];
  final groups = <List<int>>[];
  var start = 0;
  for (var d = 0; d < days; d++) {
    final size = places.length ~/ days + (d < places.length % days ? 1 : 0);
    groups.add(places.sublist(start, start + size));
    start += size;
  }
  // 날짜를 직접 정한 장소는 일차별 개수 균형보다 우선한다.
  for (final e in fixedDays.entries) {
    if (!groups[e.value - 1].contains(e.key)) {
      for (final g in groups) {
        g.remove(e.key);
      }
      groups[e.value - 1].add(e.key);
    }
  }
  for (final empty in groups.where((g) => g.isEmpty)) {
    final donor = groups
        .where(
          (g) =>
              g.length > 1 &&
              g.any(
                (i) =>
                    !fixedDays.containsKey(i) &&
                    stops[i].appointment == null &&
                    (i != 0 || hotel != null),
              ),
        )
        .firstOrNull;
    if (donor == null) return null;
    final next = donor.lastWhere(
      (i) =>
          !fixedDays.containsKey(i) &&
          stops[i].appointment == null &&
          (i != 0 || hotel != null),
    );
    donor.remove(next);
    empty.add(next);
  }
  bool fixed(int i) =>
      fixedDays.containsKey(i) ||
      stops[i].appointment != null ||
      (hotel == null && i == 0);
  if (days > 1) {
    final free = places.where((i) => !fixed(i)).toSet();
    final anchors = [for (final group in groups) group.where(fixed).toList()];
    // 각 후보와 일차 사이의 최소 거리만 갱신한다. 새 장소를 배정할 때
    // 이미 배정된 다른 모든 장소까지의 거리를 다시 비교하지 않는다.
    final nearest = List.generate(
      days,
      (_) => List<double>.filled(stops.length, double.infinity),
    );
    final closest = List<double>.filled(stops.length, double.infinity);
    void update(int d, int added) {
      final row = nearest[d];
      for (final i in free) {
        final distance = pointDistance(points[i]!, points[added]!);
        if (distance < row[i]) row[i] = distance;
        if (distance < closest[i]) closest[i] = distance;
      }
    }

    for (final (d, group) in anchors.indexed) {
      for (final fixedStop in group) {
        update(d, fixedStop);
      }
    }
    // 이미 예약된 곳이 없는 날은 서로 멀리 떨어진 후보부터 시작한다.
    // 아직 어느 날도 시작하지 않았거나 거리 동률이면 원래 순서를 따른다.
    for (final (d, group) in anchors.indexed) {
      if (group.isNotEmpty) continue;
      final seed = free.reduce((a, b) => closest[a] >= closest[b] ? a : b);
      group.add(seed);
      free.remove(seed);
      update(d, seed);
    }
    // 한 날이 다른 날의 근처 장소를 먼저 차지하지 않도록 전체에서
    // 가장 가까운 (남은 장소, 자리가 있는 날) 조합을 먼저 할당한다.
    while (free.isNotEmpty) {
      var best = double.infinity;
      late int next, day;
      for (var d = 0; d < days; d++) {
        if (anchors[d].length == groups[d].length) continue;
        for (final i in free) {
          final cost = nearest[d][i];
          if (cost < best) {
            best = cost;
            next = i;
            day = d;
          }
        }
      }
      anchors[day].add(next);
      free.remove(next);
      if (anchors[day].length < groups[day].length) update(day, next);
    }
    for (final (d, group) in groups.indexed) {
      final move = anchors[d].where((i) => !fixed(i)).iterator;
      for (var i = 0; i < group.length; i++) {
        if (!fixed(group[i])) {
          move.moveNext();
          group[i] = move.current;
        }
      }
    }
  }
  CoursePlan evaluateDays(List<List<int>> groups, {bool adjusted = false}) {
    var meters = 0.0;
    final conflicts = <int>[];
    var checked = false, unknown = false, uncheckedDays = false;
    final starts = <int?>[];
    final result = <List<int>>[];
    for (final (day, group) in groups.indexed) {
      final ids = [
        if (hotel != null) hotel,
        ...group,
        if (hotel != null) hotel,
      ];
      final comparison = compareCourseOrder(
        stops,
        points,
        ids,
        weekday: startDate == null
            ? null
            : (startDate.weekday - 1 + day) % 7 + 1,
        hotel: hotel,
        settings: days == 1 && hotel == null ? schedule : const DayPlan.empty(),
        canMoveTimes: days == 1 || fixedDays.isNotEmpty,
      );
      final plan = comparison.route;
      checked |= comparison.after != null;
      unknown |= (comparison.after?.missing ?? 0) > 0;
      uncheckedDays |= comparison.after?.uncheckedDays ?? false;
      starts.add(comparison.after?.stops.first.start);
      if (comparison.after?.hasBuffer == false) conflicts.add(day + 1);
      meters += plan.afterMeters!;
      result.add([for (final index in plan.order) ids[index]]);
    }
    return (
      days: result,
      adjustedForHours: adjusted,
      meters: meters,
      conflicts: conflicts,
      checked: checked,
      starts: starts,
      unknown: unknown,
      uncheckedDays: uncheckedDays,
    );
  }

  final original = evaluateDays(groups);
  if (days == 1 || startDate == null || original.conflicts.isEmpty) {
    return original;
  }
  final adjusted = _avoidDaysOff(
    groups,
    stops,
    points,
    startDate.weekday,
    fixed,
  );
  if (adjusted == null) return original;

  // 휴무를 피한 결과 다른 날의 예약이나 영업 종료가 깨지는 제안은 쓰지 않는다.
  final alternate = evaluateDays(adjusted, adjusted: true);
  return alternate.conflicts.length < original.conflicts.length &&
          alternate.conflicts.every(original.conflicts.contains)
      ? alternate
      : original;
}

/// 위치를 기준으로 나눈 뒤 예약 없는 곳을 영업일에 배정한다.
/// 원래 날짜의 빈자리가 없으면 그날의 다른 장소를 옮길 수 있는지 살핀다.
/// 장소 수와 고정된 행은 그대로여서 여러 날을 맞바꿔도 빠진 장소가 없다.
List<List<int>>? _avoidDaysOff(
  List<List<int>> groups,
  List<CourseStop> stops,
  List<GeoPoint?> points,
  int firstWeekday,
  bool Function(int) fixed,
) {
  bool open(int i, int d) =>
      !stops[i].plan.isClosed((firstWeekday - 1 + d) % 7 + 1);
  final movable = [
    for (final group in groups)
      [
        for (final i in group)
          if (!fixed(i)) i,
      ],
  ];
  final blocked = [
    for (final (d, ids) in movable.indexed)
      for (final i in ids)
        if (!open(i, d)) i,
  ];
  if (blocked.isEmpty) return null;
  // 키는 원래 행 번호, 값은 그 자리에 배정한 장소다.
  final assigned = <int, int>{
    for (final (d, ids) in movable.indexed)
      for (final i in ids)
        if (open(i, d)) i: i,
  };
  final options = <int, List<int>>{};
  List<int> choices(int place) => options.putIfAbsent(place, () {
    final distance = <int, double>{};
    for (final (d, ids) in movable.indexed) {
      if (ids.isEmpty || !open(place, d)) continue;
      var closest = double.infinity;
      for (final other in groups[d]) {
        final meters = pointDistance(points[place]!, points[other]!);
        if (meters < closest) closest = meters;
      }
      distance[d] = closest;
    }
    return distance.keys.toList()..sort((a, b) {
      final byDistance = distance[a]!.compareTo(distance[b]!);
      return byDistance == 0 ? a.compareTo(b) : byDistance;
    });
  });
  bool placeOnOpenDay(int place, Set<int> seen) {
    for (final d in choices(place)) {
      if (seen.contains(d)) continue;
      for (final slot in movable[d]) {
        if (!assigned.containsKey(slot)) {
          assigned[slot] = place;
          return true;
        }
      }
    }
    for (final d in choices(place)) {
      if (!seen.add(d)) continue;
      for (final slot in movable[d]) {
        if (placeOnOpenDay(assigned[slot]!, seen)) {
          assigned[slot] = place;
          return true;
        }
      }
    }
    return false;
  }

  final left = [
    for (final i in blocked)
      if (!placeOnOpenDay(i, <int>{})) i,
  ];
  if (left.length == blocked.length) return null;
  // 어느 날에도 넣을 수 없는 장소는 우선 원래 위치에 남겨서 충돌을 보여준다.
  for (final i in left) {
    if (!assigned.containsKey(i)) assigned[i] = i;
  }
  final occupied = assigned.values.toSet();
  final unmatched = left.where((i) => !occupied.contains(i)).iterator;
  for (final slot in blocked.where((s) => !assigned.containsKey(s))) {
    unmatched.moveNext();
    assigned[slot] = unmatched.current;
  }
  return [
    for (final group in groups) [for (final i in group) assigned[i] ?? i],
  ];
}

TimedRoute compareCourseOrder(
  List<CourseStop> stops,
  List<GeoPoint?> points,
  List<int> ids, {
  int? weekday,
  int? hotel,
  bool canMoveTimes = true,
  DayPlan settings = const DayPlan.empty(),
}) {
  // 숙소 복귀에 입력한 체크인 시간으로 하루 출발이 미뤄지지 않게 한다.
  final fromLodging = hotel != null && ids.first == hotel;
  final timing = RouteSchedule(
    ids: [if (fromLodging) -1, ...ids.skip(fromLodging ? 1 : 0)],
    points: ids.map((i) => points[i]).toList(),
    anchors: [for (final i in ids) visitMinutes(stops[i].appointment)],
    stays: [
      for (final (pos, i) in ids.indexed)
        if (pos == 0 && fromLodging)
          0
        else
          stops[i].plan.stay ?? (i == hotel ? 15 : 30),
    ],
    settings: DayPlan(
      first: settings.first,
      end: settings.end,
      reserve: settings.reserve,
      buffer: settings.buffer,
      legs: settings.legs,
      stops: {for (final i in ids) i: stops[i].plan},
    ),
    weekday: weekday,
  );
  return timing.compare(
    locked: {
      0,
      if (hotel != null) ids.length - 1,
      for (final (i, id) in ids.indexed)
        if (stops[id].appointment != null) i,
    },
    flexibleTimes: {
      for (final (i, id) in ids.indexed)
        if (canMoveTimes && i > 0 && stops[id].appointment != null) i,
    },
  );
}
