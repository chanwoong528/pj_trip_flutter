import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/route_schedule.dart';
import 'package:pj_trip/domain/geo_point.dart';

/// 현재 위치는 거리 비교에만 쓰고 결과에서 제외한다.
/// 완료한 장소는 거리 합계에서도 빼되 원래 행 위치를 유지한다.
typedef RemainingRoute = ({
  ModelTrip original,
  ModelTrip day,
  double before,
  double after,
  bool blocked,
  bool unknown,
  bool checked,
  bool changed,
});

RemainingRoute? remainingRoute(
  ModelTrip day,
  Map<int, GeoPoint> points,
  GeoPoint here, {
  int? weekday,
  int? departure,
}) {
  final active = day.places.where((p) => !p.visited).toList();
  if (active.isEmpty || !GeoPoint.isValid(here.lat, here.lng)) return null;
  final comparison =
      RouteSchedule.saved(
        active,
        [for (final p in active) p.pin ?? points[p.id]],
        // 날짜를 모르는 여행은 현재 시각을 가정하지 않는다. 한밤중에
        // 출발해도 불가능한 경우와 예약 사이가 좁은 경우만 제외한다.
        here: here,
        settings: day.plan,
        weekday: weekday,
        departure: departure ?? day.plan.first ?? 0,
      ).compare(
        locked: {
          0,
          for (final (i, place) in active.indexed)
            if (place.routeLocked ?? (place.appointment != null)) i + 1,
        },
      );
  final plan = comparison.route;
  if (plan.missingCount > 0) return null;
  var i = 1;
  final result = day.reordered([
    for (final p in day.places) p.visited ? p : active[plan.order[i++] - 1],
  ]);
  return (
    original: day,
    day: result,
    before: plan.beforeMeters!,
    after: plan.afterMeters!,
    changed: plan.changed,
    blocked: comparison.after?.hasBuffer == false,
    unknown: (comparison.after?.missing ?? 0) > 0,
    checked:
        comparison.after != null &&
        (departure != null || day.plan.first != null),
  );
}
