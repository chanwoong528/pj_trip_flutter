import 'package:pj_trip/db/model/model_travel.dart';

/// 홈 여행 목록에서 여행을 보여 줄 순서.
///
/// 1. 진행 중이거나 다가오는 여행(끝나는 날 >= 오늘): 시작일이 빠른 것 먼저
/// 2. 시작일 없는 여행: 최근에 만든 것(id 큰 것) 먼저
/// 3. 지난 여행(끝나는 날 < 오늘): 최근에 끝난 것 먼저
///
/// [today]의 시각은 무시하고 날짜만 비교한다. 원래 목록은 바꾸지 않는다.
List<ModelTravel> sortTravelsByUpcoming(
  List<ModelTravel> travels, {
  required DateTime today,
}) {
  final todayDate = DateTime(today.year, today.month, today.day);
  final upcoming = <ModelTravel>[];
  final undated = <ModelTravel>[];
  final past = <ModelTravel>[];

  for (final travel in travels) {
    final endDate = _endDateOf(travel);
    if (endDate == null) {
      undated.add(travel);
    } else if (endDate.isBefore(todayDate)) {
      past.add(travel);
    } else {
      upcoming.add(travel);
    }
  }

  upcoming.sort((a, b) {
    final byStart = a.startDate!.compareTo(b.startDate!);
    return byStart != 0 ? byStart : b.id.compareTo(a.id);
  });
  undated.sort((a, b) => b.id.compareTo(a.id));
  past.sort((a, b) {
    final byEnd = _endDateOf(b)!.compareTo(_endDateOf(a)!);
    return byEnd != 0 ? byEnd : b.id.compareTo(a.id);
  });

  return [...upcoming, ...undated, ...past];
}

/// 여행의 마지막 날. 일차가 없으면 시작일, 시작일이 없으면 null.
DateTime? _endDateOf(ModelTravel travel) {
  if (travel.trips.isEmpty) return travel.dateOfTrip(1);
  return travel.dateOfTrip(travel.trips.length);
}
