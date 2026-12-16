import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/day_timing.dart';
import 'package:pj_trip/domain/place_provider.dart';

DayTiming _day(Map<int, String?> times, {Set<int> locks = const {}}) =>
    DayTiming(
      ModelTrip(
        id: 1,
        travelId: 10,
        tripName: '',
        tripOrder: 1,
        places: [
          for (final (i, entry) in times.entries.indexed)
            ModelPlace(
              id: entry.key,
              tripId: 1,
              placeOrder: i,
              provider: PlaceProvider.unlinked,
              visitTime: entry.value,
              timeLocked: locks.contains(entry.key),
            ),
        ],
      ),
    );

void main() {
  test('저장한 예약 시각만 다음 편집에도 유지하고 빈 시간 채우기 제외는 저장하지 않는다', () {
    final first = _day({10: '12:00', 7: '14:00', 12: null, 6: '17:00'});
    first.toggleLock(12);
    expect(first.canReset, isTrue);
    expect(first.hasChanges, isFalse);
    first.toggleLock(6);
    expect(first.lockChanges, {6: true});
    expect(first.hasChanges, isTrue);
    expect(first.shift(7, 30), isTrue);
    expect(first.changes, {7: '14:30'});
    final next = _day(first.values, locks: first.lockChanges.keys.toSet());
    expect(next.originalLocks, {10: false, 7: false, 12: false, 6: true});
    expect(next.canReset, isFalse);
    expect(next.locked, {6});
    expect(next.shift(7, 30), isTrue);
    expect(next.changes, {7: '15:00'});
    expect(next.values[6], '17:00');
    expect(next.lockChanges, isEmpty);
  });

  test('저장된 고정 해제, 시각 삭제, 초기화와 취소를 한꺼번에 되돌린다', () {
    final day = _day({10: '12:00', 7: '14:00', 6: '17:00'}, locks: {6});
    day.reset();
    expect(day.canUndo, isFalse);
    day.toggleLock(6);
    expect(day.lockChanges, {6: false});
    expect(day.canReset, isTrue);
    day.setTime(6, null);
    day.toggleLock(6);
    expect(day.lockChanges, {6: false});
    expect(day.changes, {6: null});
    day.reset();
    expect(day.canReset, isFalse);
    expect(day.hasChanges, isFalse);
    expect(day.locked, {6});
    expect(day.values[6], '17:00');
    day.undo();
    expect(day.lockChanges, {6: false});
    expect(day.changes, {6: null});
  });

  test('고정한 시각만 명시적으로 다시 지정하고 잠금을 유지한다', () {
    final day = _day({10: '12:00', 7: null, 6: '17:00'}, locks: {6});
    day.setTime(6, '16:45');
    expect(day.replaceLockedTime(10, '13:00'), isFalse);
    expect(day.replaceLockedTime(6, '25:00'), isFalse);
    expect(day.canUndo, isFalse);
    expect(day.replaceLockedTime(6, '16:45'), isTrue);
    expect(day.changes, {6: '16:45'});
    expect(day.lockChanges, {6: true});
    day.undo();
    expect(day.hasChanges, isFalse);
    day.toggleLock(6);
    day.setTime(6, '17:30');
    day.toggleLock(6);
    expect(day.lockChanges, {6: true});
    expect(day.changes, {6: '17:30'});
  });

  test('시각 삭제를 포함한 변경분은 편집 순서나 ID가 아닌 목록 순서로 반환한다', () {
    final day = _day({8: null, 1: '09:00', 3: '12:30'});
    expect(day.setTime(1, null), isTrue);
    expect(day.setTime(8, '00:00'), isTrue);
    expect(day.original, {8: null, 1: '09:00', 3: '12:30'});
    expect(day.changes.keys, [8, 1]);
    expect(day.changes, {8: '00:00', 1: null});
    expect(day.setTime(1, '09:00'), isTrue);
    expect(day.changes, {8: '00:00'});
  });

  test('잘못된 시각과 변경 없는 작업은 실행 취소 기록을 만들지 않는다', () {
    final day = _day({9: '10:00', 1: null});
    expect(day.setTime(9, '24:00'), isFalse);
    expect(day.setTime(1, '09:60'), isFalse);
    expect(day.setTime(9, '10:00'), isTrue);
    expect(day.shift(9, 0), isTrue);
    expect(day.shift(1, 30), isTrue);
    day.reset();
    day.undo();
    expect(day.canUndo, isFalse);
    expect(day.values, day.original);
  });

  test('선택한 장소부터 시각을 앞당기거나 늦추고 미정과 잠긴 장소는 유지한다', () {
    final day = _day({8: '00:05', 1: '00:20', 6: null, 4: '23:59', 3: '11:00'});
    day.toggleLock(4);
    expect(day.setTime(4, null), isTrue);
    expect(day.shift(1, -20), isTrue);
    expect(day.changes, {1: '00:00', 3: '10:40'});
    expect(day.shift(6, 30), isTrue);
    expect(day.changes, {1: '00:00', 3: '11:10'});
    day.undo();
    expect(day.changes, {1: '00:00', 3: '10:40'});
    day.undo();
    expect(day.changes, isEmpty);
    expect(day.locked, {4});
    day.undo();
    expect(day.locked, isEmpty);
    expect(day.canUndo, isFalse);
  });

  test('자정을 넘기는 이동은 이미 계산한 앞 장소까지 모두 취소한다', () {
    final day = _day({3: '12:00', 4: '23:59', 8: '00:00'});
    expect(day.shift(3, 1), isFalse);
    expect(day.shift(3, -1), isFalse);
    expect(day.changes, isEmpty);
    expect(day.canUndo, isFalse);
  });

  test('시작 장소의 시각은 덮어쓰고 이후에는 기존 방문 시각을 기준으로 채운다', () {
    final day = _day({
      9: null,
      4: '08:00',
      2: null,
      5: null,
      8: '12:30',
      6: null,
      7: '15:00',
      3: null,
    });
    day.toggleLock(2);
    day.toggleLock(8);
    expect(day.fill(4, 9 * 60, 45), isTrue);
    expect(day.changes, {4: '09:00', 5: '09:45', 6: '13:15', 3: '15:45'});
    day.undo();
    expect(day.values, day.original);
    expect(day.locked, {2, 8});
  });

  test('잠긴 시작 시각이 있으면 그 시각을 기준으로 삼고 잠긴 미정은 건너뛴다', () {
    final day = _day({2: '10:30', 9: null, 1: null});
    day.toggleLock(2);
    day.toggleLock(9);
    expect(day.fill(9, 8 * 60, 30), isTrue);
    expect(day.changes, {1: '08:00'});
    day.undo();
    expect(day.fill(2, 8 * 60, 30), isTrue);
    expect(day.changes, {1: '11:00'});
  });

  test('채우기 중 하루를 벗어나면 기존 편집을 보존하고 실행 취소 기록을 남기지 않는다', () {
    final day = _day({1: null, 2: null, 3: null});
    day.setTime(1, '09:00');
    expect(day.fill(1, -1, 15), isFalse);
    expect(day.fill(1, 23 * 60, 30), isFalse);
    expect(day.changes, {1: '09:00'});
    day.undo();
    expect(day.canUndo, isFalse);
    expect(day.fill(1, 23 * 60 - 1, 30), isTrue);
    expect(day.values[3], '23:59');
  });

  test('초기화와 실행 취소 모두 시각과 잠금 상태를 함께 복원한다', () {
    final day = _day({6: '11:00', 2: null});
    day.setTime(2, '12:15');
    day.toggleLock(2);
    day.reset();
    expect(day.changes, isEmpty);
    expect(day.locked, isEmpty);
    day.undo();
    expect(day.changes, {2: '12:15'});
    expect(day.locked, {2});
    day.toggleLock(2);
    expect(day.locked, isEmpty);
    day.undo();
    expect(day.locked, {2});
  });
}
