import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pj_trip/domain/geo_point.dart';

/// [order]는 추천 순서대로 나열한 원본 목록의 0부터 시작하는 인덱스다.
class DayRoutePlan {
  const DayRoutePlan({
    required this.order,
    required this.beforeMeters,
    required this.afterMeters,
    required this.missingCount,
    required this.knownBeforeMeters,
    required this.knownAfterMeters,
    this.maxMovable = 0,
  });

  final List<int> order;

  /// 좌표가 없거나 유효하지 않은 장소 수. 하나라도 있으면 전체 거리는 알 수 없다.
  final int missingCount;

  /// 위치를 아는 한 구간에서 실제로 순서를 교환할 수 있는 자리 수의 최댓값.
  final int maxMovable;
  final double? beforeMeters;
  final double? afterMeters;

  /// 양쪽 좌표를 모두 아는 연속 구간만 더한 거리. 비교 가능한 구간이 없으면 null이다.
  final double? knownBeforeMeters;
  final double? knownAfterMeters;

  bool get changed => order.indexed.any((e) => e.$1 != e.$2);

  bool get improved =>
      knownBeforeMeters != null &&
      knownAfterMeters != null &&
      knownAfterMeters! < knownBeforeMeters!;
}

const _earthRadius = 6371008.8;
const _radians = math.pi / 180;
const _minimumSaving = 10.0;
const _epsilon = 1e-6;
const _exactLimit = 11;

double _distance(GeoPoint a, GeoPoint b) {
  final lat = math.sin((b.lat - a.lat) * _radians / 2);
  final lng = math.sin((b.lng - a.lng) * _radians / 2);
  final h =
      lat * lat +
      math.cos(a.lat * _radians) * math.cos(b.lat * _radians) * lng * lng;
  // 지구 반대편 부근에서 반올림으로 h가 1을 넘을 수 있다.
  return 2 * _earthRadius * math.asin(math.sqrt(math.min(1.0, h)));
}

/// 연속한 두 지점 간의 구면 직선거리 합계. 출발지로 되돌아가는 거리는 더하지 않는다.
/// 좌표를 모르는 곳이 있으면 건너뛰거나 추정하지 않고 null을 반환한다.
double? dayRouteMeters(List<GeoPoint?> points) {
  var meters = 0.0;
  GeoPoint? previous;
  for (final point in points) {
    if (point == null || !GeoPoint.isValid(point.lat, point.lng)) return null;
    if (previous != null) meters += _distance(previous, point);
    previous = point;
  }
  return meters;
}

/// 모르는 장소를 기준으로 구간을 나눈다. 그 장소에 들어가고 나오는 이동 자체가
/// 달라지지 않도록 바로 앞뒤 장소도 고정한다. 다른 고정 위치는 호출자가 지정한다.
DayRoutePlan planDayRoute(
  List<GeoPoint?> points, {
  required Set<int> lockedIndices,
}) {
  final order = List.generate(points.length, (i) => i);
  var missing = 0;
  var before = 0.0;
  var after = 0.0;
  var hasLeg = false;
  var maxMovable = 0;
  var start = 0;
  for (var end = 0; end <= points.length; end++) {
    if (end < points.length) {
      final point = points[end];
      if (point != null && GeoPoint.isValid(point.lat, point.lng)) continue;
      missing++;
    }

    // [start, end) 안의 좌표만 비교한다. 단독 지점은 거리 합계에 포함하지 않는다.
    if (end - start >= 2) {
      hasLeg = true;
      final run = points.sublist(start, end).cast<GeoPoint>();
      final distance = dayRouteMeters(run)!;
      before += distance;
      final firstFree = start == 0 ? start : start + 1;
      final endFree = end == points.length ? end : end - 1;
      final slots = [
        for (var i = firstFree; i < endFree; i++)
          if (!lockedIndices.contains(i)) i - start,
      ];
      maxMovable = math.max(maxMovable, slots.length);
      after += _planRun(run, slots, distance, order, start);
    }
    start = end + 1;
  }
  final complete = missing == 0;
  return DayRoutePlan(
    order: order,
    missingCount: missing,
    maxMovable: maxMovable,
    beforeMeters: complete ? before : null,
    afterMeters: complete ? after : null,
    knownBeforeMeters: complete || hasLeg ? before : null,
    knownAfterMeters: complete || hasLeg ? after : null,
  );
}

/// 마지막에 담은 장소 하나만 기존 두 장소 사이에 넣는 선택지.
/// 기존 장소의 상대 순서와 출발지는 유지한다. 원래 번호를 명시적으로
/// 고정한 곳이나 이미 다녀온 곳을 넘지 않는다.
DayRoutePlan? planLastStopInsertion(
  List<GeoPoint?> points, {
  required Set<int> protectedIndices,
}) {
  final last = points.length - 1;
  if (last < 2 || protectedIndices.contains(last)) return null;
  final before = dayRouteMeters(points);
  if (before == null) return null;
  final earliest = protectedIndices.fold<int>(0, math.max) + 1;
  final stop = points.last!;
  var best = _distance(points[last - 1]!, stop);
  int? position;
  for (var i = earliest; i < last; i++) {
    final a = points[i - 1]!;
    final b = points[i]!;
    final added = _distance(a, stop) + _distance(stop, b) - _distance(a, b);
    if (added < best - _epsilon) {
      position = i;
      best = added;
    }
  }
  if (position == null) return null;
  final order = List.generate(last, (i) => i)..insert(position, last);
  final after = dayRouteMeters([for (final i in order) points[i]])!;
  if (before - after < _minimumSaving) return null;
  return DayRoutePlan(
    order: order,
    beforeMeters: before,
    afterMeters: after,
    missingCount: 0,
    knownBeforeMeters: before,
    knownAfterMeters: after,
  );
}

/// 한 구간에서 10m 이상 짧아질 때만 원본 목록의 해당 구간에 반영한다.
double _planRun(
  List<GeoPoint> points,
  List<int> slots,
  double before,
  List<int> order,
  int start,
) {
  if (before < _minimumSaving || slots.length < 2) return before;
  final candidate = List.generate(points.length, (i) => i);
  if (slots.length <= _exactLimit) {
    _shortest(points, slots, candidate);
  } else {
    _improve(points, slots, candidate);
  }
  final after = dayRouteMeters([for (final i in candidate) points[i]])!;
  if (before - after < _minimumSaving) return before;
  for (final slot in slots) {
    order[start + slot] = start + candidate[slot];
  }
  return after;
}

/// 움직일 수 있는 자리만 대상으로 부분집합 동적 계획법을 적용한다.
/// 양옆의 고정 지점 비용은 자리마다 미리 계산하고, 연속된 두 빈자리의 비용만
/// 직전 선택에 따라 더한다. 잠긴 지점 양쪽의 장소를 서로 교환하는 경우도 포함한다.
void _shortest(List<GeoPoint> points, List<int> slots, List<int> order) {
  final count = slots.length;
  final free = [for (final slot in slots) points[slot]];
  final between = [
    for (final a in free) [for (final b in free) _distance(a, b)],
  ];
  final adjacent = [
    for (var i = 0; i < count; i++) i > 0 && slots[i - 1] + 1 == slots[i],
  ];
  final fixed = List.generate(count, (i) {
    final slot = slots[i];
    final left = slot > 0 && !adjacent[i];
    final right =
        slot + 1 < points.length && (i + 1 == count || !adjacent[i + 1]);
    return [
      for (final point in free)
        (left ? _distance(points[slot - 1], point) : 0.0) +
            (right ? _distance(point, points[slot + 1]) : 0.0),
    ];
  });

  final states = (1 << count) * count;
  final costs = Float64List(states)..fillRange(0, states, double.infinity);
  final choices = Uint8List(states);

  double solve(int i, int remaining, int previous) {
    if (remaining == 0) return 0;
    final state = remaining * count + previous;
    if (costs[state].isFinite) return costs[state];
    for (var j = 0; j < count; j++) {
      final bit = 1 << j;
      if (remaining & bit == 0) continue;
      final cost =
          fixed[i][j] +
          (adjacent[i] ? between[previous][j] : 0.0) +
          solve(i + 1, remaining ^ bit, j);
      if (cost < costs[state] - _epsilon) {
        costs[state] = cost;
        choices[state] = j;
      }
    }
    return costs[state];
  }

  var remaining = (1 << count) - 1;
  var previous = 0;
  solve(0, remaining, previous);
  for (final slot in slots) {
    final next = choices[remaining * count + previous];
    order[slot] = slots[next];
    remaining ^= 1 << next;
    previous = next;
  }
}

/// 긴 일정은 근처 자리부터 교환하거나 잠금 없는 구간을 뒤집어 본다.
/// 변경되는 경계의 거리만 비교하고 탐색 횟수를 제한한다.
void _improve(List<GeoPoint> points, List<int> slots, List<int> order) {
  double delta(int neighbor, int from, int to) {
    if (neighbor < 0 || neighbor >= order.length) return 0;
    final point = points[order[neighbor]];
    return _distance(point, points[order[to]]) -
        _distance(point, points[order[from]]);
  }

  void swap(int a, int b) {
    final temp = order[a];
    order[a] = order[b];
    order[b] = temp;
  }

  var budget = 5000;
  var changed = true;
  while (changed) {
    changed = false;
    for (var span = 1; span < slots.length; span++) {
      for (var i = 0; i + span < slots.length; i++) {
        if (budget-- == 0) return;
        final a = slots[i];
        final b = slots[i + span];
        final outer = delta(a - 1, a, b) + delta(b + 1, b, a);
        final exchange = b == a + 1
            ? outer
            : outer + delta(a + 1, a, b) + delta(b - 1, b, a);
        if (b - a == span && outer < -_epsilon && outer < exchange) {
          for (var left = a, right = b; left < right; left++, right--) {
            swap(left, right);
          }
        } else if (exchange < -_epsilon) {
          swap(a, b);
        } else {
          continue;
        }
        changed = true;
      }
    }
  }
}
