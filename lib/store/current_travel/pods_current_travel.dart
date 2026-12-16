import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_category.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/domain/trip_pace.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:pj_trip/utils/safe_log.dart';

part 'pods_current_travel.g.dart';

/// 지도 화면에서 보고 있는 여행(일차·장소 포함).
///
/// 모든 변경은 Repository에 쓴 뒤 DB에서 다시 읽어 상태를 맞춘다.
@Riverpod(keepAlive: true)
class CurrentTravel extends _$CurrentTravel {
  @override
  ModelTravel? build() => null;

  TravelRepository get _repository => ref.read(travelRepositoryProvider);

  // 선택한 여행이 바뀌거나 더 최근에 시작한 조회가 있으면 이전 응답은 버린다.
  int _selection = 0;
  int _refresh = 0;

  void select(ModelTravel travel) {
    _selection++;
    state = travel;
  }

  /// DB에서 여행을 다시 읽는다. 홈 목록은 읽기 전에 먼저 무효화해,
  /// 다시 읽기가 실패해도 방금 커밋한 변경이 목록에 반영되게 한다.
  Future<void> selectById(int travelId) async {
    final selection = ++_selection;
    ref.invalidate(travelListProvider);
    final travel = await _repository.getTravel(travelId);
    if (selection != _selection) return;
    if (travel == null) throw StateError('Travel does not exist.');
    select(travel);
  }

  Future<void> updateInfo({
    required String travelName,
    required DateTime? startDate,
  }) {
    return _mutate(
      (travel) => _repository.updateTravel(
        travel.id,
        travelName: travelName,
        startDate: startDate,
      ),
    );
  }

  Future<void> addTrip() {
    return _mutate((travel) => _repository.addTrip(travel.id));
  }

  Future<void> _writeJournal(int tripId, Future<void> Function() write) =>
      _mutate((travel) {
        if (!travel.trips.any((trip) => trip.id == tripId)) {
          throw StateError('Journal day is no longer selected.');
        }
        return write();
      });

  Future<void> saveJournal(int tripId, String journal, String? mood) =>
      _writeJournal(
        tripId,
        () => _repository.saveJournal(
          tripId: tripId,
          journal: journal,
          mood: mood,
        ),
      );

  Future<void> setDayCover(int tripId, String? photoId) => _writeJournal(
    tripId,
    () => _repository.setDayCover(tripId: tripId, photoId: photoId),
  );

  Future<void> setVisited(int tripId, int placeId, bool visited) =>
      _writeJournal(
        tripId,
        () => _repository.setVisited(
          tripId: tripId,
          placeId: placeId,
          visited: visited,
        ),
      );

  Future<void> applyDayRoute(ModelTrip expected, ModelTrip result) =>
      _mutate((travel) {
        // 미리보기를 연 이후 다녀온 곳이 달라지면 기존 추천으로 옮기지 않는다.
        final day = travel.trips.where((t) => t.id == expected.id).firstOrNull;
        if (day == null ||
            day.places.length != expected.places.length ||
            day.places.length != result.places.length ||
            day.places.indexed.any(
              (entry) =>
                  entry.$2.visited != expected.places[entry.$1].visited &&
                  entry.$2.id != result.places[entry.$1].id,
            )) {
          throw const StaleDayRoute();
        }
        return _repository.applyDayRoute(
          travelId: travel.id,
          expected: expected,
          orderedIds: [for (final p in result.places) p.id],
          locks: {for (final p in result.places) p.id: p.routeLocked},
          estimates: {
            for (final p in result.places)
              if (p.timeEstimated) p.id: p.visitTime!,
          },
        );
      });

  Future<void> applyPaceMove(PaceMove move, {required bool undo}) =>
      _mutate((travel) {
        if (travel.id != move.from.travelId) throw const StaleDayRoute();
        return _repository.applyPaceMove(move, undo: undo).then(_refreshLabels);
      });

  Future<void> saveSchedule(ModelTrip before, ModelTrip after) =>
      _mutate((travel) {
        if (travel.id != before.travelId) throw const StaleDayTimes();
        return _repository.saveSchedule(before, after);
      });

  Future<void> updateDayTimes({
    required int travelId,
    required int tripId,
    required Map<int, String?> expected,
    required Map<int, String?> changes,
    Map<int, bool> expectedLocks = const {},
    Map<int, bool> lockChanges = const {},
    Set<int>? expectedEstimates,
    Set<int>? estimates,
  }) async {
    // 이전 여행에서 열린 편집창이나 되돌리기 버튼이 남아 있을 수 있다.
    if (state?.id != travelId) throw const StaleDayTimes();
    await _mutate(
      (travel) => _repository.updateDayTimes(
        travelId: travel.id,
        tripId: tripId,
        expected: expected,
        changes: changes,
        expectedLocks: expectedLocks,
        lockChanges: lockChanges,
        expectedEstimates: expectedEstimates,
        estimates: estimates,
      ),
    );
  }

  Future<void> deleteTrip(int tripId) {
    return _mutate((_) async {
      await _repository.deleteTrip(tripId);
      invalidatePhotoProviders(ref.invalidate);
    });
  }

  Future<void> addPlace(int tripId, NewPlace place) {
    return _mutate((_) => _repository.addPlace(tripId, place));
  }

  Future<void> appendPlannedDays(
    ModelTravel expected,
    int firstDayId,
    TravelCourse course,
  ) => _mutate((travel) {
    if (expected.id != travel.id) throw const StaleDayRoute();
    return _repository.appendPlannedDays(expected, firstDayId, course);
  });

  Future<void> appendCourseDay(int tripId, CourseDay day) => _mutate(
    (travel) => _repository.appendCourseDay(
      travelId: travel.id,
      tripId: tripId,
      day: day,
    ),
  );

  /// 위치를 다시 연결한다(같은 행의 메모·시각·순서는 유지).
  Future<void> relinkPlace(int placeId, NewPlace place) {
    return _mutate((_) => _repository.relinkPlace(placeId, place));
  }

  Future<void> connectMissingPlaces(
    ModelTrip expected,
    Map<int, NewPlace> links,
  ) => _mutate(
    (travel) => _repository.connectMissingPlaces(
      travelId: travel.id,
      expected: expected,
      links: links,
    ),
  );

  Future<void> updatePlaceDetail(
    int placeId, {
    required String memo,
    required String? visitTime,
    required String? userLabel,
  }) {
    return _mutate(
      (_) => _repository.updatePlaceDetail(
        placeId,
        memo: memo,
        visitTime: visitTime,
        userLabel: userLabel,
      ),
    );
  }

  /// 장소를 추가하고 새 장소의 ID를 돌려준다(검색 화면의 "담기 취소"용).
  ///
  /// INSERT가 커밋되면 이어지는 새로고침이 실패해도 저장 성공으로 보고 ID를 돌려준다.
  /// (실패로 알리면 사용자가 다시 눌러 같은 장소가 두 번 저장되고, 첫 행은 취소할 수 없다.)
  Future<int> addPlaceReturningId(int tripId, NewPlace place) {
    return _mutate((_) => _repository.addPlaceReturningId(tripId, place));
  }

  void _refreshLabels(void _) {
    ref.invalidate(dayPhotosProvider);
    ref.invalidate(journalPhotosProvider);
  }

  /// 장소 상세의 변경을 한 번에 저장한다. 실패하면 아무것도 바뀌지 않는다.
  Future<void> savePlaceEdit(
    int placeId, {
    required String memo,
    required String? visitTime,
    required String? userLabel,
    required int tripId,
  }) {
    return _mutate(
      (_) => _repository
          .savePlaceEdit(
            placeId,
            memo: memo,
            visitTime: visitTime,
            userLabel: userLabel,
            tripId: tripId,
          )
          .then(_refreshLabels),
    );
  }

  /// 장소의 사용자 이름만 저장한다(공유 미리보기에서 이름을 정할 때).
  Future<void> updatePlaceLabel(int placeId, String? userLabel) {
    return _mutate((_) => _repository.updatePlaceLabel(placeId, userLabel));
  }

  /// 사용자가 고른 분류를 저장한다. null이면 자동 분류로 되돌린다.
  Future<void> updatePlaceCategory(int placeId, PlaceCategory? userCategory) {
    return _mutate(
      (_) => _repository.updatePlaceCategory(placeId, userCategory),
    );
  }

  Future<void> deletePlace(int placeId) {
    return _mutate(
      (_) => _repository.deletePlace(placeId).then(_refreshLabels),
    );
  }

  Future<void> movePlace(int placeId, int toTripId) {
    return _mutate(
      (_) => _repository.movePlace(placeId, toTripId).then(_refreshLabels),
    );
  }

  /// 드래그 직후 목록이 튀지 않도록 화면 상태를 먼저 바꾸고 DB에 저장한다.
  Future<void> reorderPlaces(int tripId, int oldIndex, int newIndex) {
    return _mutate((travel) async {
      final trip = travel.trips.firstWhere((trip) => trip.id == tripId);
      final reorderedPlaces = [...trip.places];
      final movedPlace = reorderedPlaces.removeAt(oldIndex);
      reorderedPlaces.insert(newIndex, movedPlace);

      final optimistic = travel.copyWith(
        trips: [
          for (final each in travel.trips)
            each.id == tripId ? each.reordered(reorderedPlaces) : each,
        ],
      );

      state = optimistic;
      try {
        await _repository.reorderPlaces(
          reorderedPlaces.map((place) => place.id).toList(),
        );
      } catch (_) {
        if (identical(state, optimistic)) state = travel;
        rethrow;
      }
    });
  }

  /// 쓰기가 끝난 뒤의 조회 실패는 저장 실패로 알리지 않는다. 재시도 시 중복 저장될 수 있다.
  Future<void> _refreshSafely(int travelId, int selection) async {
    final refresh = ++_refresh;
    bool isCurrent() => selection == _selection && refresh == _refresh;
    ModelTravel? next;
    try {
      next = await _repository.getTravel(travelId);
    } catch (error) {
      logErrorSafely('Failed to refresh the current travel', error);
      if (!isCurrent()) return;
      // 단건 조회가 실패해도 홈에서 새로 읽는 여행 목록에 저장 결과가 있을 수 있다.
      try {
        final travels = await ref.read(travelListProvider.future);
        next = travels.where((travel) => travel.id == travelId).firstOrNull;
      } catch (error) {
        logErrorSafely('Failed to refresh the travel list', error);
        return;
      }
    }
    if (isCurrent()) state = next;
  }

  Future<T> _mutate<T>(Future<T> Function(ModelTravel travel) write) async {
    final travel = state;
    if (travel == null) throw StateError('No travel is selected.');
    final selection = _selection;

    try {
      return await write(travel);
    } finally {
      ref.invalidate(travelListProvider);
      if (selection == _selection) await _refreshSafely(travel.id, selection);
    }
  }
}
