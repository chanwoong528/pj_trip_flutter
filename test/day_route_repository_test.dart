import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _busan = PlaceCandidate(
  title: '부산',
  address: '대한민국',
  lat: 35.18,
  lng: 129.08,
);

NewPlace _station({String id = '123', String query = '부산역'}) =>
    NewPlace.fromCandidate(
      PlaceCandidate(
        title: '역',
        address: '',
        lat: 35.11,
        lng: 129.04,
        provider: PlaceProvider.kakao,
        providerPlaceId: id,
        userQuery: query,
      ),
    );

void main() {
  late Database db;
  late TravelRepository repository;
  late int travelId, day, nextDay, station, park, beach, hotel, otherPlace;
  late ModelTrip original;
  late List<int> initialIds, suggested;
  final stale = throwsA(isA<StaleDayRoute>());

  Future<ModelTrip> readDay() async =>
      (await repository.getTravel(travelId))!.trips.first;

  Future<List<Map<String, Object?>>> places() =>
      db.query('place', orderBy: 'id');

  Future<void> apply({ModelTrip? expected, List<int>? ids}) =>
      repository.applyDayRoute(
        travelId: travelId,
        expected: expected ?? original,
        orderedIds: ids ?? suggested,
      );

  setUpAll(sqfliteFfiInit);
  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: AppDatabase.openOptions,
    );
    addTearDown(db.close);
    repository = TravelRepository(db);
    travelId = await repository.createTravel(
      travelName: '부산 나들이',
      destination: _busan,
      dayCount: 2,
    );
    final trips = (await repository.getTravel(travelId))!.trips;
    day = trips.first.id;
    nextDay = trips.last.id;
    station = await repository.addPlaceReturningId(day, _station());
    park = await repository.addPlaceReturningId(
      day,
      NewPlace.manualPin(lat: 35.16, lng: 129.05, userLabel: '공원'),
    );
    beach = await repository.addPlaceReturningId(
      day,
      NewPlace.manualPin(lat: 35.15, lng: 129.12, userLabel: '해변'),
    );
    hotel = await repository.addPlaceReturningId(day, NewPlace.nameOnly('숙소'));
    otherPlace = await repository.addPlaceReturningId(
      nextDay,
      NewPlace.nameOnly('점심'),
    );
    await repository.updatePlaceDetail(
      station,
      memo: '승차권',
      visitTime: '09:00',
      userLabel: '집합',
    );
    original = await readDay();
    initialIds = [station, park, beach, hotel];
    suggested = [station, beach, park, hotel];
    await db.update('travel', {'modifiedAtSeconds': 1});
  });

  test('고정은 장소별로 저장·복원하고, 이전 추천을 거절하며 공유 수정 시각을 보존한다', () async {
    await repository.applyDayRoute(
      travelId: travelId,
      expected: original,
      orderedIds: initialIds,
      locks: {station: false, park: true},
    );
    final after = await readDay();
    expect(after.places.map((p) => p.routeLocked), [false, true, null, null]);
    expect(
      (await repository.getTravel(travelId))!.modifiedAt,
      DateTime.fromMillisecondsSinceEpoch(1000),
    );
    await expectLater(apply(), stale);
    final backup = await repository.exportBackup();
    await repository.importBackup(backup);
    final restored = (await repository.getTravels()).singleWhere(
      (t) => t.id != travelId,
    );
    expect(restored.trips.first.places.map((p) => p.routeLocked), [
      false,
      true,
      null,
      null,
    ]);
    await repository.applyDayRoute(
      travelId: travelId,
      expected: after,
      orderedIds: initialIds,
      locks: {station: null, park: null},
    );
    expect(
      (await readDay()).places.every((p) => p.routeLocked == null),
      isTrue,
    );
  });

  test('적용과 되돌리기는 순서만 바꾸고 추천 이후에 쓴 일기와 방문 기록도 유지한다', () async {
    await repository.saveJournal(tripId: day, journal: '비 갠 오후', mood: 'calm');
    await repository.setVisited(tripId: day, placeId: park, visited: true);
    await repository.updatePlaceDetail(
      park,
      memo: '산책',
      visitTime: null,
      userLabel: '시민공원',
    );
    final before = await places();
    final days = await db.query('trip', orderBy: 'id');
    await db.update('travel', {'modifiedAtSeconds': 1});
    await apply();
    final travel = (await repository.getTravel(travelId))!;
    final stops = travel.trips.first.places;
    expect(stops.map((p) => p.id), suggested);
    expect(stops.map((p) => p.placeOrder), [0, 1, 2, 3]);
    expect(travel.modifiedAt!.millisecondsSinceEpoch, greaterThan(1000));
    expect(await places(), [
      for (final row in before)
        if (row['tripId'] == day)
          {...row, 'placeOrder': suggested.indexOf(row['id'] as int)}
        else
          row,
    ]);
    expect(await db.query('trip', orderBy: 'id'), days);

    // 미리보기의 장소 객체에는 재배열 전 placeOrder 값이 남아 있다.
    final preview = original.copyWith(
      places: [
        for (final id in suggested)
          original.places.firstWhere((p) => p.id == id),
      ],
    );
    await apply(expected: preview, ids: initialIds);
    expect(await places(), before);
    expect(await db.query('trip', orderBy: 'id'), days);
  });

  test('중복·누락·추가·다른 일차가 섞인 순서와 다른 여행의 요청을 거절한다', () async {
    final before = await places();
    for (final ids in [
      [station, beach, beach, hotel],
      [station, beach, park],
      [...suggested, otherPlace],
      [station, otherPlace, park, hotel],
    ]) {
      await expectLater(apply(ids: ids), throwsArgumentError);
    }
    final otherTravel = await repository.createTravel(
      travelName: '다른 여행',
      destination: _busan,
      dayCount: 1,
    );
    await expectLater(
      repository.applyDayRoute(
        travelId: otherTravel,
        expected: original,
        orderedIds: suggested,
      ),
      stale,
    );
    final wrongDay = ModelTrip(
      id: day,
      travelId: travelId,
      tripName: '',
      tripOrder: 2,
      places: original.places,
    );
    await expectLater(apply(expected: wrongDay), stale);
    expect(await places(), before);
  });

  test('장소 순서를 바꾸거나 다른 일차로 이동하면 이전 제안을 적용하지 않는다', () async {
    await repository.reorderPlaces([station, hotel, park, beach]);
    final reordered = await places();
    await expectLater(apply(), stale);
    expect(await places(), reordered);
    final current = await readDay();
    await repository.movePlace(park, nextDay);
    final moved = await places();
    await expectLater(apply(expected: current), stale);
    expect(await places(), moved);
  });

  test('위치를 다시 연결하거나 검색어와 핀 좌표가 달라지면 적용하지 않는다', () async {
    for (final (id, location) in [
      (station, _station(id: '456')),
      (station, _station(id: '456', query: '부산 동구 역')),
      (park, NewPlace.manualPin(lat: 35.16, lng: 129.06)),
      (hotel, _station(id: '789')),
    ]) {
      final previous = await readDay();
      await repository.relinkPlace(id, location);
      final linked = await places();
      await expectLater(apply(expected: previous), stale);
      expect(await places(), linked);
    }
  });

  test('추천 적용 후 시간이 달라지면 되돌리기도 거절한다', () async {
    await apply();
    final after = await readDay();
    await repository.updateDayTimes(
      travelId: travelId,
      tripId: day,
      expected: {for (final place in after.places) place.id: place.visitTime},
      changes: {station: '10:00'},
    );
    final changed = await places();
    await expectLater(apply(expected: after, ids: initialIds), stale);
    expect(await places(), changed);
  });

  test('변화가 없으면 수정 시각을 유지하고 요청 직후 입력 목록이 바뀌어도 안전하다', () async {
    await apply(ids: initialIds);
    expect(
      (await repository.getTravel(travelId))!.modifiedAt,
      DateTime.fromMillisecondsSinceEpoch(1000),
    );
    final ids = [...suggested];
    final stops = [...original.places];
    final pending = apply(
      expected: original.copyWith(places: stops),
      ids: ids,
    );
    ids[0] = otherPlace;
    stops.removeLast();
    await pending;
    expect((await readDay()).places.map((p) => p.id), suggested);
  });

  test('한 장소의 순서를 쓰지 못하면 앞선 변경과 수정 시각까지 되돌린다', () async {
    final before = await places();
    await db.execute('''
      CREATE TEMP TRIGGER skip_place BEFORE UPDATE OF placeOrder ON place
      WHEN OLD.id = $park BEGIN SELECT RAISE(IGNORE); END
    ''');
    await expectLater(apply(), stale);
    expect(await places(), before);
    expect(
      (await repository.getTravel(travelId))!.modifiedAt,
      DateTime.fromMillisecondsSinceEpoch(1000),
    );
  });
}
