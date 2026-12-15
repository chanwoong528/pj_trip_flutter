import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/domain/visit_time.dart';

/// 공유 글에 보이는 일차와 장소 번호(1부터), 사용자가 정한 시각만 담는다.
typedef ScheduleConflict = ({
  int tripOrder,
  int firstOrder,
  String firstTime,
  int secondOrder,
  String secondTime,
});

/// 미정인 장소는 비교에서만 건너뛴다. 목록 번호와 일차 번호는 그대로 둔다.
List<ScheduleConflict> scheduleConflictsOf(ModelTravel travel) {
  final result = <ScheduleConflict>[];
  for (final day in travel.trips) {
    final lastOrderAt = <String, int>{};
    String? previousTime;
    for (final (index, place) in day.places.indexed) {
      final time = place.visitTime;
      if (time == null || visitMinutes(time) == null) continue;

      void report(String earlierStopTime) {
        result.add((
          tripOrder: day.tripOrder,
          firstOrder: lastOrderAt[earlierStopTime]!,
          firstTime: earlierStopTime,
          secondOrder: index + 1,
          secondTime: time,
        ));
      }

      // 같은 시각이 여러 번 나와도 직전의 같은 시각과 한 번만 짝짓는다.
      if (lastOrderAt.containsKey(time)) report(time);
      // HH:mm 형식이라 문자열 순서가 시각 순서와 같다.
      if (previousTime != null && time.compareTo(previousTime) < 0) {
        report(previousTime);
      }
      lastOrderAt[time] = index + 1;
      previousTime = time;
    }
  }
  return result;
}
