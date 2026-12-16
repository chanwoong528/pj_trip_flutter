import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/day_route.dart';
import 'package:pj_trip/domain/day_plan.dart';
import 'package:pj_trip/domain/route_schedule.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/visit_time.dart';

/// 출발지·약속·다녀온 곳은 기본 고정. 사용자가 직접 설정한 자물쇠가 우선한다.
Set<int> routeLocks(List<ModelPlace> places) => {
  for (final (i, p) in places.indexed)
    if (p.routeLocked ?? (i == 0 || p.appointment != null || p.visited)) i,
};

/// 마지막 장소를 별도로 끼워 넣는 것은 전체 순서 비교와 다른 제안이다.
/// 시각이 있는 장소는 이동 대상으로 삼지 않는다.
DayRoutePlan? lastStopAlternative(
  List<ModelPlace> places,
  List<GeoPoint?> points, {
  DayPlan settings = const DayPlan.empty(),
  int? weekday,
}) {
  if (places.length < 3 ||
      points.length != places.length ||
      places.last.appointment != null) {
    return null;
  }
  final insertion = planLastStopInsertion(
    points,
    protectedIndices: {
      for (final (i, p) in places.indexed)
        if (p.routeLocked == true ||
            p.visited ||
            settings.end != null && i == places.length - 1)
          i,
    },
  );
  if (insertion == null) return null;
  final check = RouteSchedule.saved(
    places,
    points,
    settings: settings,
    weekday: weekday,
  );
  if (check.hasUnknownMode) return null;
  return !check.constrained || check.evaluate(insertion.order).hasBuffer
      ? insertion
      : null;
}

typedef RouteAdvice = ({DayRoutePlan plan, bool insertLast});

/// 지도에 자동으로 제안할 때는 좌표가 전부 확인되고 시각이 앞뒤로
/// 바뀌지 않는 경우만 쓴다. 불완전한 구간은 동선 화면에서 직접 확인한다.
RouteAdvice? suggestDayOrder(
  List<ModelPlace> places,
  List<GeoPoint?> points, {
  DayPlan settings = const DayPlan.empty(),
  int? weekday,
}) {
  if (places.length != points.length ||
      points.length < 3 ||
      points.contains(null)) {
    return null;
  }
  final normal = RouteSchedule.saved(
    places,
    points,
    settings: settings,
    weekday: weekday,
  ).compare(locked: routeLocks(places)).route;
  if (normal.missingCount > 0) return null;
  final insertion = lastStopAlternative(
    places,
    points,
    settings: settings,
    weekday: weekday,
  );
  bool usable(DayRoutePlan plan) {
    var lastMinute = -1;
    for (final (i, source) in plan.order.indexed) {
      final place = places[source];
      if (place.visited && source != i) return false;
      final minute = visitMinutes(place.appointment);
      if (minute == null) continue;
      if (minute <= lastMinute) return false;
      lastMinute = minute;
    }
    return true;
  }

  if (normal.improved && usable(normal)) {
    return (plan: normal, insertLast: false);
  }
  if (insertion != null && usable(insertion)) {
    return (plan: insertion, insertLast: true);
  }
  return null;
}
