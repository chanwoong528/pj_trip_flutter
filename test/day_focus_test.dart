import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/day_focus.dart';
import 'package:pj_trip/domain/place_provider.dart';

ModelPlace _place(int id, [String? time, bool visited = false]) => ModelPlace(
  id: id,
  tripId: 1,
  placeOrder: id,
  provider: PlaceProvider.unlinked,
  visitTime: time,
  visited: visited,
);

void main() {
  test('일차 안에서 다음 시각을 찾되 미정인 곳과 원래 순서를 보존한다', () {
    final day = [
      _place(1, '10:00'),
      _place(2),
      _place(3),
      _place(4, '17:00'),
      _place(5, '15:00'),
    ];
    final first = DayFocus.resolve(day, null)!;
    expect(first.index, 0);
    expect(first.nextIndex, 3);
    expect(first.untimedBetween, 2);
    expect(first.outOfOrder, false);
    final fourth = DayFocus.resolve(day, 4)!;
    expect(fourth.nextIndex, 4);
    expect(fourth.outOfOrder, true);
    expect(day.every((p) => !p.visited), isTrue);
  });

  test('저장 시각이 없으면 다음 장소만, 마지막 장소와 빈 일차에는 다음을 제시하지 않는다', () {
    expect(DayFocus.resolve([], null), isNull);
    final day = [_place(1), _place(2), _place(3)];
    expect(DayFocus.resolve(day, 1)!.nextIndex, 1);
    expect(DayFocus.resolve(day, 3)!.nextIndex, isNull);
  });

  test('재정렬 후에도 선택을 유지하고 삭제된 경우 처음 남은 곳으로 돌아간다', () {
    final day = [
      _place(1, '13:00', true),
      _place(3, '14:00'),
      _place(2, '14:00'),
    ];
    expect(DayFocus.resolve(day, 2)!.index, 2);
    expect(DayFocus.resolve(day, 999)!.index, 1);
    expect(DayFocus.resolve(day, 3)!.outOfOrder, true);
    expect(DayFocus.resolve(day.take(1).toList(), null), isNull);
    expect(DayFocus.resolve(day, 1)!.index, 0);
  });
}
