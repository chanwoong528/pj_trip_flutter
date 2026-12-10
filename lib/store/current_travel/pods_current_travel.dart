import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/store/pods_travel.dart';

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

  Future<void> selectById(int travelId) async {
    state = await _repository.getTravel(travelId);
    ref.invalidate(travelListProvider);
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

  Future<void> _mutate(Future<void> Function(ModelTravel travel) write) async {
    final travel = state;
    if (travel == null) return;

    try {
      await write(travel);
    } finally {
      // 쓰기가 실패해도 화면이 DB와 어긋나지 않도록 항상 다시 읽는다.
      await selectById(travel.id);
    }
  }
}
