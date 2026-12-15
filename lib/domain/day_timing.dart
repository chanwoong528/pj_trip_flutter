import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/visit_time.dart';

/// 한 일차의 방문 시각을 목록 순서대로 편집한다. 저장할 때만 [changes]를 사용한다.
class DayTiming {
  DayTiming(ModelTrip trip)
    : original = Map.unmodifiable({
        for (final place in trip.places) place.id: place.visitTime,
      });

  final Map<int, String?> original;
  late Map<int, String?> values = original;
  Set<int> locked = const {};
  final _history = <(Map<int, String?>, Set<int>)>[];

  Map<int, String?> get changes => {
    for (final id in original.keys)
      if (values[id] != original[id]) id: values[id],
  };

  bool get canUndo => _history.isNotEmpty;

  void undo() {
    if (!canUndo) return;
    final (times, locks) = _history.removeLast();
    values = times;
    locked = locks;
  }

  void reset() {
    if (locked.isEmpty && changes.isEmpty) return;
    _history.add((values, locked));
    values = original;
    locked = const {};
  }

  void toggleLock(int placeId) {
    if (!original.containsKey(placeId)) return;
    final next = {...locked};
    if (!next.remove(placeId)) next.add(placeId);
    _history.add((values, locked));
    locked = Set.unmodifiable(next);
  }

  bool setTime(int placeId, String? value) {
    if (!original.containsKey(placeId) || locked.contains(placeId)) return true;
    if (value != null && visitMinutes(value) == null) return false;
    return _apply({placeId: value});
  }

  /// 고정한 장소와 미정인 장소를 제외하고 선택한 장소부터 같은 분 수만큼 옮긴다.
  bool shift(int startId, int minutes) {
    final updates = <int, String?>{};
    for (final id in original.keys.skipWhile((id) => id != startId)) {
      if (locked.contains(id)) continue;
      final current = visitMinutes(values[id]);
      if (current == null) continue;
      final next = current + minutes;
      if (!_withinDay(next)) return false;
      updates[id] = visitClock(next);
    }
    return _apply(updates);
  }

  /// 시작 장소 이외에는 미정인 시각만 채운다. 확정된 시각부터 간격을 다시 센다.
  bool fill(int startId, int firstMinutes, int interval) {
    final updates = <int, String?>{};
    var next = firstMinutes;
    for (final id in original.keys.skipWhile((id) => id != startId)) {
      if (locked.contains(id) || (id != startId && values[id] != null)) {
        final current = visitMinutes(values[id]);
        if (current != null) next = current + interval;
        continue;
      }
      // 실제로 채우는 시각만 검사한다. 마지막 장소 이후의 간격은 무시한다.
      if (!_withinDay(next)) return false;
      updates[id] = visitClock(next);
      next += interval;
    }
    return _apply(updates);
  }

  bool _withinDay(int minutes) => minutes >= 0 && minutes < 24 * 60;

  /// 모든 시각이 유효할 때만 한 번에 반영하고 실행 취소 기록도 한 건만 남긴다.
  bool _apply(Map<int, String?> updates) {
    if (updates.entries.any((entry) => values[entry.key] != entry.value)) {
      _history.add((values, locked));
      values = Map.unmodifiable({...values, ...updates});
    }
    return true;
  }
}
