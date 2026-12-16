import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _tokyo = PlaceCandidate(
  title: '도쿄',
  address: '일본',
  lat: 35.6895,
  lng: 139.6917,
);

final _tower = NewPlace.fromCandidate(
  const PlaceCandidate(
    title: 'Tokyo Tower',
    address: 'Minato',
    lat: 35.6586,
    lng: 139.7454,
    provider: PlaceProvider.google,
    providerPlaceId: 'g-tower',
  ),
);

/// 다시 읽기([getTravel])나 장소 추가를 실패하게 할 수 있는 저장소.
class _FlakyReadRepository extends TravelRepository {
  _FlakyReadRepository(super.database);

  bool failsRead = false;
  bool failsInsert = false;
  Completer<ModelTravel?>? delayedRead;
  Completer<void>? delayedWrite;

  @override
  Future<void> addTrip(int travelId) async {
    await delayedWrite?.future;
    await super.addTrip(travelId);
  }

  @override
  Future<int> addPlaceReturningId(int tripId, NewPlace place) {
    if (failsInsert) throw StateError('insert failed');
    return super.addPlaceReturningId(tripId, place);
  }

  @override
  Future<ModelTravel?> getTravel(int travelId) {
    if (failsRead) throw StateError('read failed');
    return delayedRead?.future ?? super.getTravel(travelId);
  }
}

void main() {
  late Database database;
  late _FlakyReadRepository repository;
  late ProviderContainer container;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: AppDatabase.openOptions,
    );
    repository = _FlakyReadRepository(database);
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database),
        travelRepositoryProvider.overrideWithValue(repository),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  Future<ModelTravel> openTokyoTravel() async {
    final travelId = await repository.createTravel(
      travelName: '도쿄 여행',
      destination: _tokyo,
      dayCount: 2,
      startDate: null,
    );
    await container.read(currentTravelProvider.notifier).selectById(travelId);
    return container.read(currentTravelProvider)!;
  }

  test('추천 후 방문 표시가 바뀐 장소를 오래된 추천으로 이동하지 않는다', () async {
    final travel = await openTokyoTravel();
    final tripId = travel.trips.first.id;
    final current = container.read(currentTravelProvider.notifier);
    final id = await current.addPlaceReturningId(tripId, _tower);
    await current.addPlaceReturningId(tripId, NewPlace.nameOnly('점심'));
    final expected = container.read(currentTravelProvider)!.trips.first;
    await current.setVisited(tripId, id, true);
    final plan = expected.copyWith(places: expected.places.reversed.toList());
    await expectLater(
      current.applyDayRoute(expected, plan),
      throwsA(isA<StaleDayRoute>()),
    );
    final saved = (await repository.getTravel(travel.id))!.trips.first;
    expect(saved.places.first.id, id);
    expect(saved.places.first.visited, isTrue);
  });

  test('addPlaceReturningId: 커밋 뒤 새로고침만 실패하면 저장 성공으로 ID를 돌려준다', () async {
    final travel = await openTokyoTravel();
    final dayOne = travel.trips.first;

    repository.failsRead = true;
    final placeId = await container
        .read(currentTravelProvider.notifier)
        .addPlaceReturningId(dayOne.id, _tower);

    repository.failsRead = false;
    final saved = await repository.getTravel(travel.id);
    final savedPlaces = saved!.trips.first.places;
    expect(savedPlaces.map((place) => place.id), [placeId]);

    // 돌려받은 ID로 바로 취소할 수 있다.
    await container.read(currentTravelProvider.notifier).deletePlace(placeId);
    final afterUndo = await repository.getTravel(travel.id);
    expect(afterUndo!.trips.first.places, isEmpty);
  });

  test('늦게 끝난 열기 요청이 사용자가 새로 선택한 여행을 덮지 않는다', () async {
    final first = await openTokyoTravel();
    final second = await openTokyoTravel();
    final current = container.read(currentTravelProvider.notifier);
    final pending = repository.delayedRead = Completer<ModelTravel?>();
    final opening = current.selectById(first.id);
    current.select(second);
    pending.complete(first);
    await opening;
    expect(container.read(currentTravelProvider)?.id, second.id);
  });

  test('다른 여행을 연 뒤에 끝난 저장은 원래 여행만 수정한다', () async {
    final first = await openTokyoTravel();
    final second = await openTokyoTravel();
    final current = container.read(currentTravelProvider.notifier);
    current.select(first);
    final pending = repository.delayedWrite = Completer<void>();
    final saving = current.addTrip();
    current.select(second);
    pending.complete();
    await saving;
    expect(container.read(currentTravelProvider)?.id, second.id);
    expect((await repository.getTravel(first.id))!.trips, hasLength(3));
    expect((await repository.getTravel(second.id))!.trips, hasLength(2));
  });

  test('일차 추가 뒤 단건 조회만 실패하면 홈 목록에서 저장한 결과를 복구한다', () async {
    final travel = await openTokyoTravel();
    repository.failsRead = true;
    await container.read(currentTravelProvider.notifier).addTrip();
    expect(container.read(currentTravelProvider)!.trips, hasLength(3));
    repository.failsRead = false;
    expect((await repository.getTravel(travel.id))!.trips, hasLength(3));
  });

  test('없는 여행을 열거나 여행을 선택하지 않고 저장하면 실패를 알린다', () async {
    final current = container.read(currentTravelProvider.notifier);
    await expectLater(current.selectById(99), throwsStateError);
    await expectLater(current.addTrip(), throwsStateError);
  });

  test('addPlaceReturningId: INSERT 자체가 실패하면 예외를 던진다', () async {
    final travel = await openTokyoTravel();
    repository.failsInsert = true;

    await expectLater(
      container
          .read(currentTravelProvider.notifier)
          .addPlaceReturningId(travel.trips.first.id, _tower),
      throwsStateError,
    );
    final saved = await repository.getTravel(travel.id);
    expect(saved!.trips.expand((trip) => trip.places), isEmpty);
  });

  test('selectById: 다시 읽기가 실패해도 홈 목록은 먼저 무효화된다', () async {
    final subscription = container.listen(travelListProvider, (_, _) {});
    expect(await container.read(travelListProvider.future), isEmpty);

    final travelId = await repository.createTravel(
      travelName: '도쿄 여행',
      destination: _tokyo,
      dayCount: 1,
      startDate: null,
    );
    repository.failsRead = true;
    await expectLater(
      container.read(currentTravelProvider.notifier).selectById(travelId),
      throwsStateError,
    );

    final travels = await container.read(travelListProvider.future);
    expect(travels.map((travel) => travel.id), [travelId]);
    subscription.close();
  });
}
