import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/day_timing.dart';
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

  Future<void> save(
    Map<int, String?> changes, {
    Map<int, String?>? expected,
    Map<int, bool> expectedLocks = const {},
    Map<int, bool> lockChanges = const {},
  }) {
    return repository.updateDayTimes(
      travelId: travelId,
      tripId: day,
      expected: expected ?? original,
      changes: changes,
      expectedLocks: expectedLocks,
      lockChanges: lockChanges,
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

  test('시각 고정만 저장하고 해제하면 동선 고정과 공유 일정의 수정 시각은 유지한다', () async {
    final before = await allPlaces();
    final travel = (await repository.getTravel(travelId))!;
    final locks = {station: true};
    await save({}, lockChanges: locks);
    final saved = (await repository.getTravel(travelId))!;
    final place = saved.trips.first.places.first;
    expect(place.timeLocked, isTrue);
    expect(place.withRouteLock(false).timeLocked, isTrue);
    expect(place.withVisitTime(null).timeLocked, isFalse);
    expect(await allPlaces(), [
      {...before.first, 'timeLocked': 1},
      ...before.skip(1),
    ]);
    final preview = travel.withDayTimes(day, {}, locks: locks);
    expect(preview.toBackupJson(), saved.toBackupJson());
    expect(saved.modifiedAt, oldTime);

    await save({}, expectedLocks: locks, lockChanges: {station: false});
    expect(await allPlaces(), before);
    expect(await edited(travelId), oldTime);
  });

  test('시간표를 다시 열어 두 번째로 미뤄도 17시 기차는 그대로다', () async {
    await save({station: '17:00', lunch: '12:00'});
    await repository.reorderPlaces([lunch, station]);
    for (final firstEdit in [true, false]) {
      final trip = (await repository.getTravel(travelId))!.trips.first;
      final editor = DayTiming(trip);
      if (firstEdit) editor.toggleLock(station);
      expect(editor.locked, contains(station));
      expect(editor.shift(lunch, 30), isTrue);
      await save(
        editor.changes,
        expected: editor.original,
        expectedLocks: editor.originalLocks,
        lockChanges: editor.lockChanges,
      );
    }
    final saved = (await repository.getTravel(travelId))!.trips.first;
    expect(saved.places.map((place) => place.visitTime), ['13:00', '17:00']);
    expect(saved.places.last.timeLocked, isTrue);
  });

  test('고정된 시간은 일괄 수정하지 못하고 다른 창의 고정이 바뀌면 저장과 복원을 막는다', () async {
    final locks = {station: true};
    await save({}, lockChanges: locks);
    final before = await allPlaces();
    await expectLater(save({lunch: '12:00'}), stale);
    await expectLater(
      save({station: '09:30', lunch: '12:00'}, expectedLocks: locks),
      throwsArgumentError,
    );
    expect(await allPlaces(), before);
    await save({lunch: '12:00'}, expectedLocks: locks);
    final after = {...original, lunch: '12:00'};
    await save(
      {},
      expected: after,
      expectedLocks: locks,
      lockChanges: {station: false},
    );
    final latest = await allPlaces();
    await expectLater(
      save({lunch: null}, expected: after, expectedLocks: locks),
      stale,
    );
    expect(await allPlaces(), latest);
  });

  test('시각과 고정을 동시에 변경하고 명시적으로 재고정하거나 미정까지 되돌린다', () async {
    final before = await allPlaces();
    final locks = {station: true, lunch: true};
    await save({lunch: '12:00'}, lockChanges: locks);
    await save(
      {station: '09:30'},
      expected: {...original, lunch: '12:00'},
      expectedLocks: locks,
      lockChanges: {station: true},
    );
    expect(await allPlaces(), [
      {...before[0], 'visitTime': '09:30', 'timeLocked': 1},
      {...before[1], 'visitTime': '12:00', 'timeLocked': 1},
      before[2],
    ]);
    await save(
      original,
      expected: {station: '09:30', lunch: '12:00'},
      expectedLocks: locks,
      lockChanges: {station: false, lunch: false},
    );
    expect(await allPlaces(), before);
  });

  test('미정이거나 다른 일차의 장소를 고정하면 시각까지 모두 저장하지 않는다', () async {
    final before = await allPlaces();
    for (final id in [lunch, hotel]) {
      await expectLater(
        save({station: '09:30'}, lockChanges: {id: true}),
        throwsArgumentError,
      );
    }
    expect(await allPlaces(), before);
  });

  test('장소 상세에서 시각을 바꾸거나 일차를 옮겨도 고정을 보존하고 시각을 지우면 해제한다', () async {
    await save({lunch: '12:00'}, lockChanges: {station: true, lunch: true});
    for (final clear in [false, true]) {
      await repository.savePlaceEdit(
        station,
        tripId: nextDay,
        visitTime: clear ? null : '10:00',
        userLabel: null,
        memo: '',
      );
      await repository.updatePlaceDetail(
        lunch,
        visitTime: clear ? null : '12:30',
        userLabel: null,
        memo: '',
      );
      final rows = await allPlaces();
      expect(rows.first['tripId'], nextDay);
      expect(
        rows.take(2).map((row) => row['timeLocked']),
        everyElement(clear ? 0 : 1),
      );
    }
  });

  test('v2 백업은 고정된 시각을 복원하고 시각 없는 고정은 미리보기부터 거절한다', () async {
    await save({}, lockChanges: {station: true});
    final backup =
        jsonDecode(jsonEncode(await repository.exportBackup()))
            as Map<String, dynamic>;
    await repository.importBackup(backup);
    final copy = (await repository.getTravels()).firstWhere(
      (travel) => travel.id != travelId && travel.travelName == '친구들과 부산',
    );
    expect(copy.trips.first.places.map((place) => place.timeLocked), [
      true,
      false,
    ]);
    final place =
        (backup['travels'] as List).last['trips'][0]['places'][0]
            as Map<String, dynamic>;
    expect(place['timeLocked'], isTrue);
    place['visitTime'] = null;
    expect(() => repository.previewBackup(backup), throwsFormatException);
    await expectLater(repository.importBackup(backup), throwsFormatException);
    expect(await repository.getTravels(), hasLength(4));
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
      lockChanges: {station: true},
    );
    final selected = container.read(currentTravelProvider)!;
    final home = await container.read(travelListProvider.future);
    final listed = home.firstWhere((item) => item.id == travelId);
    for (final travel in [selected, listed]) {
      expect(travel.trips.first.places.first.visitTime, '09:15');
      expect(travel.trips.first.places.first.timeLocked, isTrue);
    }

    await current.selectById(otherId);
    await expectLater(
      current.updateDayTimes(
        travelId: travelId,
        tripId: day,
        expected: {...original, station: '09:15'},
        changes: {station: '09:00'},
        expectedLocks: {station: true},
        lockChanges: {station: false},
      ),
      stale,
    );
    expect(container.read(currentTravelProvider)!.id, otherId);
    expect((await allPlaces()).first['visitTime'], '09:15');
    expect(await edited(otherId), oldTime);
  });
}
