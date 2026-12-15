import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/utils/travel_order.dart';

ModelTravel _travel(int id, {DateTime? startDate, int dayCount = 3}) {
  return ModelTravel(
    id: id,
    travelName: 'travel $id',
    placeName: '',
    lat: 0,
    lng: 0,
    startDate: startDate,
    trips: [
      for (int order = 1; order <= dayCount; order++)
        ModelTrip(
          id: id * 100 + order,
          travelId: id,
          tripName: '',
          tripOrder: order,
        ),
    ],
  );
}

List<int> _ids(List<ModelTravel> travels) => [for (final t in travels) t.id];

void main() {
  final today = DateTime(2026, 12, 15, 18, 30);

  test('다가오는 여행(시작일 오름차순) → 날짜 없는 여행(최근 생성 먼저) → 지난 여행(최근 종료 먼저)', () {
    final travels = [
      _travel(1, startDate: DateTime(2027, 3, 1)),
      _travel(2),
      _travel(3, startDate: DateTime(2026, 11, 1)), // 11/3 종료
      _travel(4, startDate: DateTime(2026, 12, 20)),
      _travel(5),
      _travel(6, startDate: DateTime(2026, 10, 1)), // 10/3 종료
      _travel(7, startDate: DateTime(2026, 12, 14)), // 진행 중(12/16 종료)
    ];

    expect(_ids(sortTravelsByUpcoming(travels, today: today)), [
      7, 4, 1, // 다가오는·진행 중
      5, 2, // 날짜 없음
      3, 6, // 지난 여행
    ]);
  });

  test('오늘 끝나는 여행은 진행 중, 어제 끝난 여행은 지난 여행이다', () {
    final travels = [
      _travel(1, startDate: DateTime(2026, 12, 12)), // 12/14 종료
      _travel(2, startDate: DateTime(2026, 12, 13)), // 12/15 종료
    ];

    expect(_ids(sortTravelsByUpcoming(travels, today: today)), [2, 1]);
  });

  test('일차가 없으면 시작일을 끝나는 날로 본다', () {
    final travels = [
      _travel(1, startDate: DateTime(2026, 12, 14), dayCount: 0),
      _travel(2, startDate: DateTime(2026, 12, 15), dayCount: 0),
    ];

    expect(_ids(sortTravelsByUpcoming(travels, today: today)), [2, 1]);
  });

  test('원래 목록은 바꾸지 않는다', () {
    final travels = [_travel(1), _travel(2)];
    sortTravelsByUpcoming(travels, today: today);
    expect(_ids(travels), [1, 2]);
  });
}
