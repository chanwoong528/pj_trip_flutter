import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/day_plan.dart';
import 'package:pj_trip/domain/day_route.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_category.dart';
import 'package:pj_trip/domain/trip_pace.dart';
import 'package:pj_trip/domain/visit_time.dart';

typedef TimedRoute = ({
  DayRoutePlan route,
  DayPace? before,
  DayPace? after,
  bool filtered,
  bool estimated,
});

/// 거리와 같은 행 번호를 사용한다. 저장한 방향이 맞는 구간만 가져오고,
/// 선택한 자동차·대중교통에 시간이 없으면 도보로 바꿔 계산하지 않는다.
class RouteSchedule {
  RouteSchedule({
    required this.points,
    required this.ids,
    required this.anchors,
    required this.stays,
    this.settings = const DayPlan.empty(),
    this.weekday,
    this.departure,
  }) : assert(
         points.length == ids.length &&
             ids.length == anchors.length &&
             ids.length == stays.length,
       );

  factory RouteSchedule.saved(
    List<ModelPlace> places,
    List<GeoPoint?> points, {
    DayPlan settings = const DayPlan.empty(),
    int? weekday,
    GeoPoint? here,
    int? departure,
  }) {
    return RouteSchedule(
      points: [if (here != null) here, ...points],
      ids: [if (here != null) -1, for (final p in places) p.id],
      anchors: [
        if (here != null) null,
        for (final p in places) visitMinutes(p.appointment),
      ],
      stays: [
        if (here != null) 0,
        for (final p in places)
          settings.stop(p.id).stay ??
              suggestedStay(p.userCategory ?? PlaceCategory.etc),
      ],
      settings: settings,
      weekday: weekday,
      departure: departure,
    );
  }

  final List<GeoPoint?> points;
  final List<int> ids, stays;
  final List<int?> anchors;
  final DayPlan settings;
  final int? weekday, departure;
  late final _original = List.generate(ids.length, (i) => i);
  late final _windows = [for (final id in ids) settings.stop(id)];
  final _edges = <LegKey, TravelLeg?>{};
  late final hasUnknownMode = _original.skip(1).any((i) {
    final leg = settings.legs[(ids[i - 1], ids[i])];
    return leg != null && leg.mode != TravelMode.walk && leg.minutes == null;
  });
  bool get constrained =>
      hasUnknownMode ||
      anchors.nonNulls.isNotEmpty ||
      settings.end != null ||
      settings.first != null ||
      _windows.any((s) => s.hasHours);

  TravelLeg? leg(int a, int b) => _edges.putIfAbsent((a, b), () {
    final input = settings.legs[(ids[a], ids[b])];
    if (input != null) {
      if (input.minutes case final n?) {
        return TravelLeg(input.mode, n, DurationSource.entered);
      }
      if (input.mode != TravelMode.walk) return null;
    }
    return approximateWalk(points[a], points[b]);
  });

  bool estimates(List<int> order) {
    for (var i = 1; i < order.length; i++) {
      if (leg(order[i - 1], order[i])?.source ==
          DurationSource.walkingEstimate) {
        return true;
      }
    }
    return false;
  }

  DayPace evaluate(List<int> order) {
    final booked = [for (final i in order) anchors[i]];
    final durations = [for (final i in order) stays[i]];
    final legs = [
      for (var i = 1; i < order.length; i++) leg(order[i - 1], order[i]),
    ];
    final limits = PaceLimits(
      windows: [for (final i in order) _windows[i]],
      weekday: weekday,
      notBefore: departure ?? settings.first,
      deadline: settings.deadline,
    );
    return evaluatePace(
      anchors: booked,
      stays: durations,
      legs: legs,
      first: suggestedDayStart(
        anchors: booked,
        stays: durations,
        legs: legs,
        buffer: settings.buffer,
        limits: limits,
      ),
      buffer: settings.buffer,
      limits: limits,
    );
  }

  /// 짧아도 늦는 순서는 버린다. 원래 순서가 늦는 경우에만 더 먼 대안을 허용한다.
  /// 기본 고정된 약속의 '칸'은 호출자가 허용한 경우에만 두 번째 탐색에서 푼다.
  /// 입력한 예약 시각, 일차, 명시한 자물쇠, 마지막 교통편은 그대로 둔다.
  TimedRoute compare({
    required Set<int> locked,
    Set<int> flexibleTimes = const {},
  }) {
    final fixed = {...locked, if (settings.end != null) ids.length - 1};
    final shortest = planDayRoute(points, lockedIndices: fixed);
    if (ids.isEmpty || !constrained) {
      return (
        route: shortest,
        before: null,
        after: null,
        filtered: false,
        estimated: false,
      );
    }
    final before = evaluate(_original);
    final initial = evaluate(shortest.order);
    if (before.missing == 0 &&
        initial.hasBuffer &&
        shortest.missingCount == 0) {
      return (
        route: shortest,
        before: before,
        after: initial,
        filtered: false,
        estimated: estimates(shortest.order),
      );
    }
    List<int>? best;
    var minimum = before.hasBuffer
        ? (shortest.beforeMeters ?? 0) - 10
        : double.infinity;
    if (before.missing == 0 &&
        shortest.missingCount == 0 &&
        !_windows.any((w) => w.isClosed(weekday))) {
      void testLocks(Set<int> locked) {
        final alternative = _search(locked, minimum);
        if (alternative != null) {
          best = alternative;
          minimum = dayRouteMeters([for (final i in alternative) points[i]])!;
        }
      }

      testLocks(fixed);
      if (best == null && flexibleTimes.isNotEmpty) {
        testLocks(
          fixed.difference(flexibleTimes)
            ..addAll({if (settings.end != null) ids.length - 1}),
        );
      }
    }
    final order = best ?? _original;
    final meters = best == null ? shortest.beforeMeters : minimum;
    final route = DayRoutePlan(
      order: order,
      beforeMeters: shortest.beforeMeters,
      afterMeters: meters,
      missingCount: shortest.missingCount,
      maxMovable: shortest.maxMovable,
      knownBeforeMeters: shortest.knownBeforeMeters,
      knownAfterMeters: meters ?? shortest.knownBeforeMeters,
    );
    return (
      route: route,
      before: before,
      after: best == null ? before : evaluate(order),
      filtered: true,
      estimated: estimates(order),
    );
  }

  /// 작은 일정은 예약에 늦거나 이미 더 먼 부분 경로를 즉시 잘라낸다.
  /// 큰 목록은 먼저 예약 순으로 여유를 확보해 보고 탐색량을 제한한다.
  List<int>? _search(Set<int> locked, double limit) {
    final slots = _original.where((i) => !locked.contains(i)).toList();
    if (slots.length < 2) return null;
    if (slots.length > 9 || ids.length > 18) {
      final priority = [...slots]
        ..sort((a, b) {
          final delta = (anchors[a] ?? _windows[a].close ?? 1440).compareTo(
            anchors[b] ?? _windows[b].close ?? 1440,
          );
          return delta != 0 ? delta : a.compareTo(b);
        });
      final result = [..._original];
      for (final (i, slot) in slots.indexed) {
        result[slot] = priority[i];
      }
      return evaluate(result).hasBuffer &&
              dayRouteMeters([for (final i in result) points[i]])! < limit
          ? result
          : null;
    }
    var budget = 32000;
    final used = List.filled(ids.length, false);
    final path = [..._original];
    final distances = <LegKey, double>{};
    List<int>? best;
    void search(int pos, int leftAt, double meters) {
      if (--budget < 0 || meters >= limit) return;
      if (pos == path.length) {
        if (evaluate(path).hasBuffer) {
          best = [...path];
          limit = meters;
        }
        return;
      }
      for (final i in locked.contains(pos) ? [pos] : slots) {
        if (budget <= 0) return;
        if (used[i]) continue;
        var distance = meters;
        final time = anchors[i];
        // 첫 예약에 맞춰 더 일찍 출발할 수 있다. 완성된 경로에서 실제 출발을 역산한다.
        var arrival = departure ?? settings.first ?? time ?? 0;
        if (pos > 0) {
          final prev = path[pos - 1];
          final duration = leg(prev, i);
          if (duration == null) continue;
          arrival = leftAt + duration.minutes;
          distance += distances.putIfAbsent((
            prev,
            i,
          ), () => dayRouteMeters([points[prev], points[i]])!);
        }
        if (distance >= limit ||
            arrival >= 1440 ||
            (time != null &&
                arrival + (pos == 0 ? 0 : settings.buffer) > time) ||
            (settings.deadline != null && arrival > settings.deadline!)) {
          continue;
        }
        final window = _windows[i];
        if (time != null && time < (window.open ?? 0)) continue;
        var start = time ?? arrival;
        if (window.open != null && start < window.open!) start = window.open!;
        if (window.close != null &&
            (start >= window.close! || start + stays[i] > window.close!)) {
          continue;
        }
        used[i] = true;
        path[pos] = i;
        search(pos + 1, start + stays[i], distance);
        used[i] = false;
      }
    }

    search(0, 0, 0);
    return best;
  }
}
