import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_category.dart';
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

  void select(ModelTravel travel) {
    state = travel;
  }

  /// DB에서 여행을 다시 읽는다. 홈 목록은 읽기 전에 먼저 무효화해,
  /// 다시 읽기가 실패해도 방금 커밋한 변경이 목록에 반영되게 한다.
  Future<void> selectById(int travelId) async {
    ref.invalidate(travelListProvider);
    state = await _repository.getTravel(travelId);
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

  Future<void> deleteTrip(int tripId) {
    return _mutate((_) => _repository.deleteTrip(tripId));
  }

  Future<void> addPlace(int tripId, NewPlace place) {
    return _mutate((_) => _repository.addPlace(tripId, place));
  }

  /// 위치를 다시 연결한다(같은 행의 메모·시각·순서는 유지).
  Future<void> relinkPlace(int placeId, NewPlace place) {
    return _mutate((_) => _repository.relinkPlace(placeId, place));
  }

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
  Future<int> addPlaceReturningId(int tripId, NewPlace place) async {
    final travel = state;
    if (travel == null) throw StateError('No travel is selected.');

    final int placeId;
    try {
      placeId = await _repository.addPlaceReturningId(tripId, place);
    } catch (_) {
      await _refreshSafely(travel.id);
      rethrow;
    }
    await _refreshSafely(travel.id);
    return placeId;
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
      (_) => _repository.savePlaceEdit(
        placeId,
        memo: memo,
        visitTime: visitTime,
        userLabel: userLabel,
        tripId: tripId,
      ),
    );
  }

  /// 사용자가 고른 분류를 저장한다. null이면 자동 분류로 되돌린다.
  Future<void> updatePlaceCategory(int placeId, PlaceCategory? userCategory) {
    return _mutate(
      (_) => _repository.updatePlaceCategory(placeId, userCategory),
    );
  }

  Future<void> deletePlace(int placeId) {
    return _mutate((_) => _repository.deletePlace(placeId));
  }

  Future<void> movePlace(int placeId, int toTripId) {
    return _mutate((_) => _repository.movePlace(placeId, toTripId));
  }

  /// 드래그 직후 목록이 튀지 않도록 화면 상태를 먼저 바꾸고 DB에 저장한다.
  Future<void> reorderPlaces(int tripId, int oldIndex, int newIndex) {
    return _mutate((travel) {
      final trip = travel.trips.firstWhere((trip) => trip.id == tripId);
      final reorderedPlaces = [...trip.places];
      final movedPlace = reorderedPlaces.removeAt(oldIndex);
      reorderedPlaces.insert(newIndex, movedPlace);

      state = travel.copyWith(
        trips: [
          for (final each in travel.trips)
            each.id == tripId ? each.copyWith(places: reorderedPlaces) : each,
        ],
      );

      return _repository.reorderPlaces(
        reorderedPlaces.map((place) => place.id).toList(),
      );
    });
  }

  /// 다시 읽기만 한다. 실패해도 이미 커밋된 쓰기를 실패로 만들지 않도록 기록만 남긴다.
  Future<void> _refreshSafely(int travelId) async {
    try {
      await selectById(travelId);
    } catch (error) {
      logErrorSafely('Failed to refresh the current travel', error);
    }
  }

  Future<void> _mutate(Future<void> Function(ModelTravel travel) write) async {
    final travel = state;
    if (travel == null) return;

    try {
      await write(travel);
    } finally {
      // 장소 이동·삭제, 일차 삭제는 사진의 일차·장소도 바꾼다.
      invalidatePhotoProviders(ref.invalidate);
      // 쓰기가 실패해도 화면이 DB와 어긋나지 않도록 항상 다시 읽는다.
      await selectById(travel.id);
    }
  }
}
