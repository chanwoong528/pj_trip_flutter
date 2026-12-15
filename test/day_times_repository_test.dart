import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_category.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _busan = PlaceCandidate(
  title: '부산',
  address: '대한민국',
  lat: 35.18,
  lng: 129.08,
);

void main() {
  late Database database;
  late TravelRepository repository;
  late int travelId, otherId, day, nextDay, station, lunch, hotel;
  late Map<int, String?> original;
  final oldTime = DateTime.fromMillisecondsSinceEpoch(1000);
  final stale = throwsA(isA<StaleDayTimes>());

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: AppDatabase.openOptions,
    );
    repository = TravelRepository(database);
    travelId = await repository.createTravel(
      travelName: '친구들과 부산',
      destination: _busan,
      dayCount: 2,
    );
    otherId = await repository.createTravel(
      travelName: '다른 여행',
      destination: _busan,
      dayCount: 1,
    );
    final trips = (await repository.getTravel(travelId))!.trips;
    day = trips.first.id;
    nextDay = trips.last.id;
    station = await repository.addPlaceReturningId(
      day,
      NewPlace.manualPin(lat: 35.11, lng: 129.04, userLabel: '부산역'),
    );
    lunch = await repository.addPlaceReturningId(day, NewPlace.nameOnly('점심'));
    hotel = await repository.addPlaceReturningId(
      nextDay,
      NewPlace.nameOnly('숙소'),
    );
    await repository.updatePlaceDetail(
      station,
      memo: '예약번호',
      visitTime: '09:00',
      userLabel: '역 앞',
    );
    await repository.updatePlaceCategory(station, PlaceCategory.move);
    await database.update('travel', {'modifiedAtSeconds': 1});
    original = {station: '09:00', lunch: null};
  });

  tearDown(() => database.close());

  Future<void> save(Map<int, String?> changes, {Map<int, String?>? expected}) {
    return repository.updateDayTimes(
      travelId: travelId,
      tripId: day,
      expected: expected ?? original,
      changes: changes,
    );
  }

  Future<List<Map<String, Object?>>> allPlaces() =>
      database.query('place', orderBy: 'id');

  Future<DateTime?> edited(int id) async =>
      (await repository.getTravel(id))!.modifiedAt;

  test('시각만 지정·해제하고 같은 방식으로 되돌린다. 다른 일차와 여행은 유지한다', () async {
    final before = await allPlaces();
    final after = {station: null, lunch: '12:10'};
    await save({lunch: '12:10', station: null});
    expect(await allPlaces(), [
      {...before[0], 'visitTime': null},
      {...before[1], 'visitTime': '12:10'},
      before[2],
    ]);
    expect((await edited(travelId))!.isAfter(oldTime), isTrue);
    expect(await edited(otherId), oldTime);

    await save(original, expected: after);
    expect(await allPlaces(), before);
  });

  test('실제 변경이 없으면 수정 시각도 유지한다', () async {
    await save({});
    await save(original);
    expect(await edited(travelId), oldTime);
  });

  test('잘못된 시각이나 다른 날 장소를 섞으면 전체를 거절한다', () async {
    final before = await allPlaces();
    for (final time in ['', '9:00', '24:00', '23:60', '12:00 ']) {
      await expectLater(
        save({station: '00:00', lunch: time}),
        throwsFormatException,
      );
    }
    await expectLater(
      save({station: '09:30', hotel: null}),
      throwsArgumentError,
    );
    expect(await allPlaces(), before);
    expect(await edited(travelId), oldTime);
  });

  test('여행과 일차가 맞지 않거나 일차가 없으면 빈 목록이어도 거절한다', () async {
    await expectLater(
      repository.updateDayTimes(
        travelId: otherId,
        tripId: day,
        expected: original,
        changes: {station: '11:00'},
      ),
      stale,
    );
    await expectLater(
      repository.updateDayTimes(
        travelId: travelId,
        tripId: -1,
        expected: {},
        changes: {},
      ),
      stale,
    );
    expect(await edited(travelId), oldTime);
    expect(await edited(otherId), oldTime);
  });

  test('장소 순서가 달라지거나 장소가 추가되면 기존 시각을 덮어쓰지 않는다', () async {
    await repository.reorderPlaces([lunch, station]);
    final reordered = await allPlaces();
    await expectLater(save({station: '10:00'}), stale);
    expect(await allPlaces(), reordered);

    final reversed = {lunch: null, station: '09:00'};
    await save({lunch: '12:00'}, expected: reversed);
    await repository.movePlace(hotel, day);
    final added = await allPlaces();
    await expectLater(
      save({lunch: null}, expected: {...reversed, lunch: '12:00'}),
      stale,
    );
    expect(await allPlaces(), added);
  });

  test('다른 장소 시각이 바뀌면 부분 저장과 되돌리기를 모두 거절한다', () async {
    await save({station: '09:10'});
    final after = {...original, station: '09:10'};
    await expectLater(save({lunch: '12:10'}), stale);
    await save({lunch: '12:30'}, expected: after);
    final latest = await allPlaces();
    await expectLater(save({station: '09:00'}, expected: after), stale);
    expect(await allPlaces(), latest);
  });

  test('저장 요청 시점의 시각과 장소 목록을 사용한다', () async {
    final changes = {station: '00:00', lunch: '23:59'};
    final pending = save(changes);
    original.clear();
    changes[station] = '08:30';
    await pending;
    final places = (await repository.getTravel(travelId))!.trips.first.places;
    expect(places.map((place) => place.visitTime), ['00:00', '23:59']);
  });

  test('지도와 홈이 갱신되고 여행을 바꾼 뒤에는 이전 여행의 되돌리기를 막는다', () async {
    final container = ProviderContainer(
      overrides: [travelRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final current = container.read(currentTravelProvider.notifier);
    await current.selectById(travelId);
    container.listen(travelListProvider, (_, _) {});
    await container.read(travelListProvider.future);

    await current.updateDayTimes(
      travelId: travelId,
      tripId: day,
      expected: original,
      changes: {station: '09:15'},
    );
    final selected = container.read(currentTravelProvider)!;
    final home = await container.read(travelListProvider.future);
    final listed = home.firstWhere((item) => item.id == travelId);
    for (final travel in [selected, listed]) {
      expect(travel.trips.first.places.first.visitTime, '09:15');
    }

    await current.selectById(otherId);
    await expectLater(
      current.updateDayTimes(
        travelId: travelId,
        tripId: day,
        expected: {...original, station: '09:15'},
        changes: {station: '09:00'},
      ),
      stale,
    );
    expect(container.read(currentTravelProvider)!.id, otherId);
    expect((await allPlaces()).first['visitTime'], '09:15');
    expect(await edited(otherId), oldTime);
  });
}
