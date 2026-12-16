import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/day_route.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/route_advice.dart';

const _a = GeoPoint(37, 127);
const _b = GeoPoint(37.03, 127);
const _c = GeoPoint(37.01, 127);
ModelPlace _p(int id, {String? time, bool? locked, bool visited = false}) =>
    ModelPlace(
      id: id,
      tripId: 10,
      placeOrder: id - 1,
      provider: PlaceProvider.pin,
      visitTime: time,
      routeLocked: locked,
      visited: visited,
    );
void main() {
  test('다녀온 곳은 동선 비교에서도 기본 고정하며 직접 해제한 값은 유지한다', () {
    final places = [_p(1), _p(2, visited: true), _p(3), _p(4)];
    final plan = planDayRoute([
      _a,
      _b,
      _c,
      const GeoPoint(37.02, 127),
    ], lockedIndices: routeLocks(places));
    expect(routeLocks(places), {0, 1});
    expect(plan.order[1], 1);
    places[1] = _p(2, visited: true, locked: false);
    expect(routeLocks(places), {0});
  });
  test('둘 사이에 마지막 한 곳만 끼워 넣고 앞선 두 시각과 순서를 지킨다', () {
    final places = [_p(1, time: '12:00'), _p(2, time: '17:00'), _p(3)];
    final result = suggestDayOrder(places, [_a, _b, _c])!;
    expect(result.insertLast, true);
    expect(result.plan.order, [0, 2, 1]);
    expect(
      result.plan.beforeMeters! - result.plan.afterMeters!,
      closeTo(2223.9, 1),
    );
    expect(places.map((p) => p.visitTime), ['12:00', '17:00', null]);
  });
  test('순서 잠금, 방문 완료, 시각이 있는 후보, 연결 누락, 역순 시각은 자동 제안하지 않는다', () {
    final a = _p(1, time: '12:00'), b = _p(2, time: '17:00'), c = _p(3);
    for (final items in [
      [a, _p(2, time: '17:00', locked: true), c],
      [a, _p(2, time: '17:00', visited: true), c],
      [a, b, _p(3, time: '18:00')],
      [a, b, _p(3, locked: true)],
      [a, b, _p(3, visited: true)],
      [a, _p(2, time: '09:00'), c],
    ]) {
      expect(suggestDayOrder(items, [_a, _b, _c]), isNull);
    }
    expect(suggestDayOrder([a, b, c], [_a, null, _c]), isNull);
    expect(suggestDayOrder([a, b, c], [_a, _c, _b]), isNull);
    expect(suggestDayOrder([a, b, c], [_a, _b, _b]), isNull);
  });
  test('바꿀 곳이 없는 구간, 한 곳인 구간, 비교 후 변화가 없는 구간을 구분한다', () {
    for (final n in [0, 1, 2]) {
      final plan = planDayRoute(
        [_a, _c, _b],
        lockedIndices: {for (var i = 0; i < 3 - n; i++) i},
      );
      expect(plan.maxMovable, n);
      expect(plan.improved, false);
    }
    expect(
      planDayRoute([_a, _c, null, _b, _a], lockedIndices: {}).maxMovable,
      1,
    );
  });
  test('무작위 300개 동선에서 첫 장소와 잠금을 지키고 허용된 모든 삽입 지점과 결과를 비교한다', () {
    final random = Random(217);
    for (var attempt = 0; attempt < 300; attempt++) {
      final n = 3 + random.nextInt(14);
      final points = List.generate(
        n,
        (_) => GeoPoint(35 + random.nextDouble(), 129 + random.nextDouble()),
      );
      final fixed = {
        for (var i = 0; i < n; i++)
          if (random.nextInt(6) == 0) i,
      };
      final before = dayRouteMeters(points)!;
      var best = before;
      for (var i = 1; i < n - 1; i++) {
        if (fixed.any((locked) => locked >= i)) continue;
        final candidate = [...points.take(n - 1)]..insert(i, points.last);
        best = min(best, dayRouteMeters(candidate)!);
      }
      final result = planLastStopInsertion(points, protectedIndices: fixed);
      if (before - best < 10) {
        expect(result, isNull);
      } else {
        expect(result!.afterMeters, closeTo(best, 0.001));
        expect(result.order.first, 0);
        expect(result.order.indexOf(n - 1), greaterThan(0));
        for (final i in fixed) {
          expect(result.order[i], i);
        }
      }
    }
  });
  test('다른 장소의 순서를 지키는 모든 삽입 지점에서 가장 짧은 선택지를 찾는다', () {
    final points = [
      _a,
      _c,
      _b,
      const GeoPoint(37.08, 127),
      const GeoPoint(37.019, 127),
    ];
    final result = planLastStopInsertion(points, protectedIndices: {0, 1})!;
    expect(result.order, [0, 1, 4, 2, 3]);
    expect(
      result.afterMeters,
      dayRouteMeters([for (final i in result.order) points[i]]),
    );
    expect(planLastStopInsertion(points, protectedIndices: {3}), isNull);
  });
}
