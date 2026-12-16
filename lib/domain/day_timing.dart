import 'package:pj_trip/domain/day_plan.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/visit_time.dart';

/// 한 일차의 방문 시각과 고정을 목록 순서대로 편집한다.
class DayTiming {
  DayTiming(ModelTrip trip)
    : originalSettings = trip.plan,
      _visited = {
        for (final p in trip.places)
          if (p.visited) p.id,
      },
      originalEstimates = Set.unmodifiable(
        trip.places.where((p) => p.timeEstimated).map((p) => p.id),
      ),
      original = Map.unmodifiable({
        for (final place in trip.places) place.id: place.visitTime,
      }),
      originalLocks = Map.unmodifiable({
        for (final place in trip.places)
          place.id: place.timeLocked && place.visitTime != null,
      });

  final Map<int, String?> original;
  final Map<int, bool> originalLocks;
  final Set<int> originalEstimates;
  final Set<int> _visited;
  final DayPlan originalSettings;
  late DayPlan settings = originalSettings;
  bool get settingsChanged => settings != originalSettings;
  late Set<int> estimates = originalEstimates;
  late final Set<int> _initialLocks = Set.unmodifiable(
    originalLocks.keys.where((id) => originalLocks[id]!),
  );
  late Map<int, String?> values = original;
  late Set<int> locked = _initialLocks;
  final _history = <(Map<int, String?>, Set<int>, Set<int>, DayPlan)>[];

  Map<int, String?> get changes => {
    for (final id in original.keys)
      if (values[id] != original[id] ||
          estimates.contains(id) != originalEstimates.contains(id))
        id: values[id],
  };

  /// 시각이 없는 장소에서 누른 자물쇠는 이번 자동 채우기에서만 제외한다.
  Map<int, bool> get savedLocks => {
    for (final id in original.keys)
      id: values[id] != null && locked.contains(id),
  };

  /// 이미 고정된 시각을 직접 바꿔 재고정한 경우에도 그 의사를 명시한다.
  Map<int, bool> get lockChanges => {
    for (final entry in savedLocks.entries)
      if (originalLocks[entry.key] != entry.value ||
          (entry.value && values[entry.key] != original[entry.key]))
        entry.key: entry.value,
  };

  bool get hasChanges =>
      settingsChanged ||
      original.keys.any(
        (id) =>
            values[id] != original[id] ||
            estimates.contains(id) != originalEstimates.contains(id) ||
            (values[id] != null && locked.contains(id) != originalLocks[id]),
      );
  bool get canReset =>
      hasChanges ||
      locked.length != _initialLocks.length ||
      !locked.containsAll(_initialLocks);

  bool get canUndo => _history.isNotEmpty;

  void undo() {
    if (!canUndo) return;
    final (times, locks, estimated, inputs) = _history.removeLast();
    values = times;
    locked = locks;
    estimates = estimated;
    settings = inputs;
  }

  void reset() {
    if (!canReset) return;
    _history.add((values, locked, estimates, settings));
    values = original;
    locked = _initialLocks;
    estimates = originalEstimates;
    settings = originalSettings;
  }

  void toggleLock(int placeId) {
    if (!original.containsKey(placeId)) return;
    final next = {...locked};
    if (!next.remove(placeId)) next.add(placeId);
    _history.add((values, locked, estimates, settings));
    locked = Set.unmodifiable(next);
    if (next.contains(placeId)) {
      estimates = Set.unmodifiable(estimates.difference({placeId}));
    }
  }

  bool setTime(int placeId, String? value) {
    if (!original.containsKey(placeId) || locked.contains(placeId)) return true;
    if (value != null && visitMinutes(value) == null) return false;
    return _apply({placeId: value});
  }

  /// 여유 시간 검토에서 확인한 시각만 한 번에 채우고 한 번에 되돌린다.
  bool applyPace(
    Map<int, String> additions, {
    DayPlan? inputs,
    bool conditionsOnly = false,
  }) {
    for (final e in additions.entries) {
      if (_visited.contains(e.key) ||
          !original.containsKey(e.key) ||
          (values[e.key] != null && !estimates.contains(e.key)) ||
          locked.contains(e.key) ||
          visitMinutes(e.value) == null) {
        return false;
      }
    }
    if (conditionsOnly) {
      return _apply({
        for (final id in estimates)
          if (!_visited.contains(id) && !locked.contains(id)) id: null,
      }, inputs: inputs);
    }
    return _apply(additions, calculated: true, inputs: inputs);
  }

  /// 집합 공지에서 제안한 시각은 사용자가 직접 선택해야 기존 고정을 바꾼다.
  bool replaceLockedTime(int placeId, String value) {
    if (!locked.contains(placeId) || values[placeId] == null) return false;
    if (visitMinutes(value) == null) return false;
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
    return _apply(updates, keepSource: true);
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
  bool _apply(
    Map<int, String?> updates, {
    bool calculated = false,
    DayPlan? inputs,
    bool keepSource = false,
  }) {
    final next = {...estimates};
    if (calculated) {
      next.addAll(updates.keys);
    } else if (!keepSource) {
      next.removeAll(updates.keys);
    }
    if ((inputs != null && inputs != settings) ||
        updates.entries.any(
          (entry) =>
              values[entry.key] != entry.value ||
              next.contains(entry.key) != estimates.contains(entry.key),
        )) {
      _history.add((values, locked, estimates, settings));
      settings = inputs ?? settings;
      values = Map.unmodifiable({...values, ...updates});
      estimates = Set.unmodifiable(next);
    }
    return true;
  }
}
