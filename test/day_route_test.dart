import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/domain/day_route.dart';
import 'package:pj_trip/domain/geo_point.dart';

List<GeoPoint> _line(List<num> positions) => [
  for (final x in positions) GeoPoint(0, x.toDouble() * 0.001),
];

/// 짧은 테스트 일정에서 가능한 모든 순서를 직접 열거해 추천 결과와 비교한다.
double _minimum(List<GeoPoint> points, Set<int> locked) {
  final remaining = {
    for (var i = 0; i < points.length; i++)
      if (!locked.contains(i)) i,
  };
  final route = <GeoPoint>[];
  double search() {
    final slot = route.length;
    if (slot == points.length) return dayRouteMeters(route)!;
    if (locked.contains(slot)) {
      route.add(points[slot]);
      final distance = search();
      route.removeLast();
      return distance;
    }
    var best = double.infinity;
    for (final i in remaining.toList()) {
      remaining.remove(i);
      route.add(points[i]);
      best = math.min(best, search());
      route.removeLast();
      remaining.add(i);
    }
    return best;
  }

  return search();
}

void _checkOrder(List<GeoPoint> points, Set<int> locked, DayRoutePlan plan) {
  final order = plan.order;
  expect(order, unorderedEquals(List.generate(points.length, (i) => i)));
  for (final i in locked) {
    expect(order[i], i);
  }
  expect(plan.beforeMeters, dayRouteMeters(points));
  expect(plan.afterMeters, dayRouteMeters([for (final i in order) points[i]]));
  expect(plan.missingCount, 0);
  expect(plan.knownBeforeMeters, plan.beforeMeters);
  expect(plan.knownAfterMeters, plan.afterMeters);
  expect(plan.afterMeters!, lessThanOrEqualTo(plan.beforeMeters!));
}

void main() {
  test('경로에 출발지로 돌아가는 거리를 더하지 않고 날짜변경선을 짧게 건넌다', () {
    expect(dayRouteMeters([]), 0);
    expect(dayRouteMeters([const GeoPoint(0, 0)]), 0);
    expect(dayRouteMeters(_line([0, 1000, 2000])), closeTo(222390.16, 1));
    expect(
      dayRouteMeters(const [GeoPoint(0, 179.9), GeoPoint(0, -179.9)]),
      closeTo(22239, 1),
    );
    expect(
      dayRouteMeters(const [GeoPoint(90, 0), GeoPoint(-90, 180)]),
      closeTo(20015114, 1),
    );
  });

  test('좌표를 아는 곳이 서로 이어지지 않으면 거리와 추천을 모두 보류한다', () {
    for (final invalid in const <GeoPoint?>[
      null,
      GeoPoint(91, 0),
      GeoPoint(0, -181),
      GeoPoint(double.nan, 0),
      GeoPoint(0, double.infinity),
    ]) {
      final points = [const GeoPoint(0, 0), invalid, const GeoPoint(1, 1)];
      expect(dayRouteMeters([invalid]), isNull);
      expect(dayRouteMeters(points), isNull);
      final plan = planDayRoute(points, lockedIndices: {1});
      expect(plan.order, [0, 1, 2]);
      expect(plan.improved, isFalse);
      expect(plan.missingCount, 1);
      expect(plan.beforeMeters, isNull);
      expect(plan.afterMeters, isNull);
      expect(plan.knownBeforeMeters, isNull);
      expect(plan.knownAfterMeters, isNull);
    }
  });

  test('위치 미확인 장소와 그 앞뒤를 고정하고 양쪽을 각각 줄인다', () {
    final left = _line([0, 3, 1]);
    final right = _line([102, 100, 103]);
    final points = [...left, null, ...right];
    final plan = planDayRoute(points, lockedIndices: {});
    expect(plan.order, [1, 0, 2, 3, 4, 6, 5]);
    expect(plan.improved, isTrue);
    expect(plan.missingCount, 1);
    expect(dayRouteMeters(points), isNull);
    expect(plan.beforeMeters, isNull);
    expect(plan.afterMeters, isNull);
    expect(
      plan.knownBeforeMeters,
      dayRouteMeters(left)! + dayRouteMeters(right)!,
    );
    expect(
      plan.knownAfterMeters,
      dayRouteMeters(_line([3, 0, 1]))! +
          dayRouteMeters(_line([102, 103, 100]))!,
    );
  });

  test('양 끝과 연속된 미확인 장소, 예약한 장소까지 원래 번호로 고정한다', () {
    final points = [
      null,
      ..._line([0, 3, 2, 1, 4]),
      const GeoPoint(91, 0),
      ..._line([10, 13, 12, 11, 14]),
      null,
      null,
    ];
    const locked = {3, 8};
    final plan = planDayRoute(points, lockedIndices: locked);
    expect(plan.missingCount, 4);
    expect(plan.order, [0, 1, 4, 3, 2, 5, 6, 7, 8, 9, 10, 11, 12, 13]);
    expect(plan.improved, isTrue);
    expect(plan.knownAfterMeters!, lessThan(plan.knownBeforeMeters!));
    expect(plan.beforeMeters, isNull);
    expect(plan.afterMeters, isNull);
  });

  test('전부 모르는 거리와 위치가 같아 확인된 0m를 구별한다', () {
    final missing = planDayRoute([null, null], lockedIndices: {});
    expect(missing.missingCount, 2);
    expect(missing.knownBeforeMeters, isNull);
    expect(missing.knownAfterMeters, isNull);
    final duplicate = planDayRoute([
      ..._line([1, 1]),
      null,
    ], lockedIndices: {});
    expect(duplicate.beforeMeters, isNull);
    expect(duplicate.knownBeforeMeters, 0);
    expect(duplicate.knownAfterMeters, 0);
    expect(duplicate.improved, isFalse);
  });

  test('긴 일차도 미확인 지점 양쪽의 장소를 섞지 않는다', () {
    final run = _line(List.generate(40, (i) => (i * 13) % 41));
    final points = [...run, null, ...run];
    final plan = planDayRoute(points, lockedIndices: {2, 55});
    expect(plan.order.take(40), unorderedEquals(List.generate(40, (i) => i)));
    expect(
      plan.order.skip(41),
      unorderedEquals(List.generate(40, (i) => 41 + i)),
    );
    for (final i in [2, 39, 40, 41, 55]) {
      expect(plan.order[i], i);
    }
    expect(plan.improved, isTrue);
    expect(plan.knownBeforeMeters, 2 * dayRouteMeters(run)!);
    expect(
      plan.knownAfterMeters,
      dayRouteMeters([for (final i in plan.order.take(40)) points[i]])! +
          dayRouteMeters([for (final i in plan.order.skip(41)) points[i]])!,
    );
  });

  test('고정한 가운데 예약을 그대로 두고 양쪽의 방문 순서를 바꿀 수 있다', () {
    final points = List<GeoPoint>.unmodifiable(_line([0, 3, 2, 1, 4]));
    const locked = {0, 2, 4};
    final plan = planDayRoute(points, lockedIndices: locked);
    expect(plan.improved, isTrue);
    expect(plan.order, [0, 3, 2, 1, 4]);
    _checkOrder(points, locked, plan);
  });

  test('출발지와 도착지를 자동으로 고정하지 않는다', () {
    final points = _line([1, 0, 3, 2]);
    final plan = planDayRoute(points, lockedIndices: {});
    expect(plan.improved, isTrue);
    expect({plan.order.first, plan.order.last}, {1, 2});
    expect(plan.afterMeters, closeTo(333.585, 0.01));
    final fixed = planDayRoute(points, lockedIndices: {0, 3});
    expect(fixed.improved, isFalse);
    expect(fixed.order, [0, 1, 2, 3]);
  });

  test('같은 거리, 10m 미만 개선, 모두 고정된 경우에는 원래 순서를 유지한다', () {
    for (final points in [
      <GeoPoint>[],
      _line([3]),
      _line([2, 1]),
      _line([0, 1, 1, 2]),
      _line([0, 1.01, 1, 2]),
    ]) {
      final plan = planDayRoute(points, lockedIndices: {});
      expect(plan.improved, isFalse);
      expect(plan.order, List.generate(points.length, (i) => i));
      expect(plan.beforeMeters, plan.afterMeters);
    }
    expect(
      planDayRoute(_line([0, 2, 1, 3]), lockedIndices: {0, 1, 2, 3}).improved,
      isFalse,
    );
  });

  test('고정 위치를 다양하게 바꿔도 완전 탐색과 같은 최단거리로 추천한다', () {
    const points = [
      GeoPoint(37.57, 127.1),
      GeoPoint(37.43, 127.05),
      GeoPoint(37.49, 126.7),
      GeoPoint(37.53, 127.14),
      GeoPoint(37.45, 126.99),
      GeoPoint(37.52, 127.03),
    ];
    for (var mask = 0; mask < 1 << points.length; mask++) {
      final locked = {
        for (var i = 0; i < points.length; i++)
          if (mask & (1 << i) != 0) i,
      };
      final plan = planDayRoute(points, lockedIndices: locked);
      _checkOrder(points, locked, plan);
      final best = _minimum(points, locked);
      final before = plan.beforeMeters!;
      expect(
        plan.afterMeters,
        closeTo(before - best >= 10 ? best : before, 0.001),
      );
    }
  });

  test('11곳을 움직일 수 있는 날에도 정확한 최단 순서를 계산한다', () {
    final points = _line([0, 5, 2, 10, 6, 1, 11, 8, 4, 9, 7, 3, 12]);
    const locked = {0, 12};
    final plan = planDayRoute(points, lockedIndices: locked);
    _checkOrder(points, locked, plan);
    expect([
      for (final i in plan.order) points[i].lng,
    ], orderedEquals(_line(List.generate(13, (i) => i)).map((p) => p.lng)));
  });

  test('긴 일정의 탐색은 고정 위치와 중복 좌표를 유지하고 결과가 매번 같다', () {
    final points = _line(List.generate(200, (i) => (i * 37) % 79));
    const locked = {0, 3, 12, 21, 107, 199};
    final plan = planDayRoute(points, lockedIndices: locked);
    _checkOrder(points, locked, plan);
    expect(plan.improved, isTrue);
    expect(planDayRoute(points, lockedIndices: locked).order, plan.order);
  });
}
