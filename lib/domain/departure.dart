import 'package:pj_trip/domain/visit_time.dart';

/// 지도 앱에서 사용자가 확인한 이동 시간으로 역산한다. 거리는 사용하지 않는다.
typedef Departure = ({String clock, bool previousDay, int? freeMinutes});

Departure? calculateDeparture({
  required String appointment,
  required int travelMinutes,
  required int bufferMinutes,
  String? previousAppointment,
}) {
  const day = 24 * 60;
  final target = visitMinutes(appointment);
  if (target == null ||
      travelMinutes < 1 ||
      bufferMinutes < 0 ||
      travelMinutes > day ||
      bufferMinutes > day - travelMinutes) {
    return null;
  }
  final leave = target - travelMinutes - bufferMinutes;
  final previous = visitMinutes(previousAppointment);
  return (
    clock: visitClock(leave % day),
    previousDay: leave < 0,
    freeMinutes: previous == null ? null : leave - previous,
  );
}
