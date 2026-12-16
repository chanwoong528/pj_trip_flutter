import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:pj_trip/utils/safe_log.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _tokyo = PlaceCandidate(
  title: '도쿄',
  address: '일본',
  lat: 35.6895,
  lng: 139.6917,
);

/// 사용자가 [label]이라고 이름 붙인 구글 장소.
NewPlace _place(String label) {
  return NewPlace.fromCandidate(
    PlaceCandidate(
      title: 'API $label',
      address: '주소',
      lat: 35.6,
      lng: 139.7,
      provider: PlaceProvider.google,
      providerPlaceId: 'g-$label',
    ),
    userLabel: label,
  );
}

/// v3에서 place 테이블에 있으면 안 되는 열(API 응답 값).
const _forbiddenPlaceColumns = [
  'placeName',
  'placeAddress',
  'lat',
  'lng',
  'navigationUrl',
];

Future<int> _freePageCount(Database database) async {
  final rows = await database.rawQuery('PRAGMA freelist_count');
  return rows.single.values.single! as int;
}

Future<List<String>> _columnsOf(Database database, String table) async {
  final rows = await database.rawQuery('PRAGMA table_info($table)');
  return rows.map((row) => row['name'] as String).toList();
}

/// v1 스키마 + v2 열(user_version 2)로 만든, 이전 버전 앱의 DB.
Future<void> _createV2Database(String path) async {
  final legacy = await databaseFactoryFfi.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: 2,
      onCreate: (database, version) async {
        await database.execute(
          'CREATE TABLE travel (id INTEGER PRIMARY KEY AUTOINCREMENT, travelName TEXT, placeName TEXT, lat REAL, lng REAL, isSponsored INTEGER DEFAULT 0, sponsorName TEXT, description TEXT, placeAddress TEXT, navigationUrl TEXT, boundsLowLatitude REAL, boundsLowLongitude REAL, boundsHighLatitude REAL, boundsHighLongitude REAL, startDate TEXT)',
        );
        await database.execute(
          'CREATE TABLE trip (id INTEGER PRIMARY KEY AUTOINCREMENT, travelId INTEGER, tripName TEXT, tripOrder INTEGER)',
        );
        await database.execute(
          'CREATE TABLE place (id INTEGER PRIMARY KEY AUTOINCREMENT, tripId INTEGER, placeOrder INTEGER, placeName TEXT, lat REAL, lng REAL, placeAddress TEXT, navigationUrl TEXT, memo TEXT, visitTime TEXT)',
        );
      },
    ),
  );
  await legacy.insert('travel', {
    'travelName': '부산 여행',
    'placeName': '부산광역시',
    'lat': 35.1796,
    'lng': 129.0756,
    'startDate': '2027-05-01',
  });
  await legacy.insert('trip', {
    'travelId': 1,
    'tripName': 'd1',
    'tripOrder': 1,
  });
  await legacy.insert('trip', {
    'travelId': 1,
    'tripName': 'd2',
    'tripOrder': 2,
  });
  // 1일차: 순번이 비어 있거나 뒤섞인 행.
  await legacy.insert('place', {
    'tripId': 1,
    'placeOrder': 2,
    'placeName': '광안리',
    'lat': 35.1532,
    'lng': 129.1186,
    'placeAddress': '수영구',
    'navigationUrl': 'http://place.map.kakao.com/1',
    'memo': '야경',
    'visitTime': '21:00',
  });
  await legacy.insert('place', {
    'tripId': 1,
    'placeOrder': 0,
    'placeName': '해운대',
    'lat': 35.1587,
    'lng': 129.1604,
    'placeAddress': '해운대구',
    'memo': '아침 산책',
    'visitTime': '08:00',
  });
  await legacy.insert('place', {
    'tripId': 2,
    'placeOrder': 0,
    'placeName': '감천문화마을',
    'lat': 35.0975,
    'lng': 129.0106,
    'placeAddress': '사하구',
    'memo': null,
    'visitTime': null,
  });
  await legacy.close();
}

void main() {
  late Database database;
  late TravelRepository repository;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: AppDatabase.openOptions,
    );
    repository = TravelRepository(database);
  });

  tearDown(() => database.close());

  Future<int> createTokyoTravel({int dayCount = 3}) {
    return repository.createTravel(
      travelName: '도쿄 여행',
      destination: _tokyo,
      dayCount: dayCount,
      startDate: DateTime(2027, 3, 14),
    );
  }

  test('여행을 만들면 일차가 순서대로 생긴다', () async {
    final travelId = await createTokyoTravel();
    final travel = (await repository.getTravel(travelId))!;

    expect(travel.travelName, '도쿄 여행');
    expect(travel.startDate, DateTime(2027, 3, 14));
    expect(travel.trips.map((trip) => trip.tripOrder), [1, 2, 3]);
    expect(travel.dateOfTrip(3), DateTime(2027, 3, 16));
    expect(travel.isInKorea, isFalse);
  });

  test('일정이 실제로 변경될 때만 해당 여행의 수정 시각을 기록하고 백업해도 보존한다', () async {
    final travelId = await createTokyoTravel(dayCount: 2);
    final otherId = await createTokyoTravel(dayCount: 1);
    final travel = (await repository.getTravel(travelId))!;
    final firstDay = travel.trips.first.id;
    const oldSeconds = 1672531200;
    final old = DateTime.fromMillisecondsSinceEpoch(
      oldSeconds * Duration.millisecondsPerSecond,
    );
    Future<void> resetTime() async {
      await database.update('travel', {'modifiedAtSeconds': oldSeconds});
    }

    Future<DateTime?> lastEdit(int id) async =>
        (await repository.getTravel(id))!.modifiedAt;
    Future<void> checkEdit(Future<void> Function() edit) async {
      await resetTime();
      await edit();
      expect(await lastEdit(travelId), isNot(old));
      expect(await lastEdit(travelId), isNotNull);
      expect(await lastEdit(otherId), old);
    }

    await checkEdit(
      () => repository.addPlace(firstDay, NewPlace.nameOnly('집합')),
    );
    final id = (await repository.getTravel(
      travelId,
    ))!.trips.first.places.single.id;
    await resetTime();
    await repository.updatePlaceLabel(id, '집합');
    await repository.updateTravel(
      travelId,
      travelName: travel.travelName,
      startDate: travel.startDate,
    );
    await repository.reorderPlaces([id]);
    final backup = await repository.exportBackup();
    expect(await lastEdit(travelId), old);
    await repository.importBackup(backup);
    final restored = (await repository.getTravels()).where(
      (item) => item.id > otherId,
    );
    expect(restored.map((item) => item.modifiedAt), [old, old]);
    await checkEdit(() => repository.updatePlaceLabel(id, '호텔 앞'));
    await checkEdit(
      () => repository.updatePlaceDetail(
        id,
        memo: '확인',
        visitTime: '12:30',
        userLabel: '호텔 앞',
      ),
    );
    await checkEdit(() => repository.movePlace(id, travel.trips.last.id));
    await checkEdit(() => repository.deletePlace(id));
    await checkEdit(() => repository.addTrip(travelId));
    await checkEdit(() => repository.deleteTrip(travel.trips.last.id));
    await checkEdit(
      () => repository.updateTravel(
        travelId,
        travelName: '새 이름',
        startDate: travel.startDate,
      ),
    );
  });

  test('기존 여행은 수정 시각 없이 열리고 변경이 롤백되면 시각도 그대로 남는다', () async {
    final id = await createTokyoTravel(dayCount: 1);
    final backup = await repository.exportBackup();
    final travel = (backup['travels'] as List).single as Map<String, dynamic>;
    travel.remove('modifiedAtSeconds');
    await repository.importBackup(backup);
    final restored = (await repository.getTravels()).first;
    expect(restored.id, isNot(id));
    expect(restored.modifiedAt, isNull);
    await expectLater(
      database.transaction<void>((txn) async {
        await txn.update(
          'travel',
          {'travelName': '실패한 이름'},
          where: 'id = ?',
          whereArgs: [restored.id],
        );
        throw StateError('roll back');
      }),
      throwsStateError,
    );
    final original = (await repository.getTravel(restored.id))!;
    expect(original.modifiedAt, isNull);
    expect(original.travelName, restored.travelName);
    await repository.addPlace(
      restored.trips.single.id,
      NewPlace.nameOnly('모임'),
    );
    expect((await repository.getTravel(restored.id))!.modifiedAt, isNotNull);
  });

  test('일수가 범위를 벗어나면 만들지 않는다', () async {
    expect(() => createTokyoTravel(dayCount: 0), throwsArgumentError);
    expect(
      () => createTokyoTravel(dayCount: maxTripDays + 1),
      throwsArgumentError,
    );
    expect(await repository.getTravels(), isEmpty);
  });

  test('여행 한 건을 열 때 다른 여행의 손상된 행을 읽지 않는다', () async {
    final firstId = await createTokyoTravel(dayCount: 1);
    final first = (await repository.getTravel(firstId))!;
    await repository.addPlace(first.trips.single.id, _place('A'));
    final otherId = await createTokyoTravel(dayCount: 1);
    await database.update(
      'travel',
      {'lat': 'invalid'},
      where: 'id = ?',
      whereArgs: [otherId],
    );
    final loaded = (await repository.getTravel(firstId))!;
    expect(loaded.trips.single.places.single.userLabel, 'A');
    expect(await repository.getTravel(-1), isNull);
  });

  test('장소 추가·순서 변경·일차 이동', () async {
    final travelId = await createTokyoTravel();
    var travel = (await repository.getTravel(travelId))!;
    final firstTripId = travel.trips[0].id;
    final secondTripId = travel.trips[1].id;

    await repository.addPlace(firstTripId, _place('A'));
    await repository.addPlace(firstTripId, _place('B'));
    await repository.addPlace(firstTripId, _place('C'));
    await repository.addPlace(secondTripId, _place('X'));

    travel = (await repository.getTravel(travelId))!;
    final places = travel.trips[0].places;
    expect(places.map((place) => place.userLabel), ['A', 'B', 'C']);

    await repository.reorderPlaces([places[2].id, places[0].id, places[1].id]);
    await repository.movePlace(places[0].id, secondTripId);

    travel = (await repository.getTravel(travelId))!;
    expect(travel.trips[0].places.map((place) => place.userLabel), ['C', 'B']);
    expect(travel.trips[1].places.map((place) => place.userLabel), ['X', 'A']);
  });

  test('장소를 저장하면 ID·검색어·사용자 이름만 남고 API 값은 저장하지 않는다', () async {
    final travelId = await createTokyoTravel();
    final tripId = (await repository.getTravel(travelId))!.trips[0].id;
    const kakaoResult = PlaceCandidate(
      title: 'API상호',
      address: 'API주소',
      lat: 37.123456,
      lng: 127.654321,
      provider: PlaceProvider.kakao,
      providerPlaceId: '12345',
      userQuery: '성수 카페',
    );

    await repository.addPlace(tripId, NewPlace.fromCandidate(kakaoResult));

    final columns = await _columnsOf(database, 'place');
    for (final column in _forbiddenPlaceColumns) {
      expect(columns, isNot(contains(column)));
    }
    final row = (await database.query('place')).single;
    expect(row['provider'], 'kakao');
    expect(row['providerPlaceId'], '12345');
    expect(row['userQuery'], '성수 카페');
    expect(row['userLabel'], isNull, reason: 'API 상호를 기본값으로 채우지 않는다');
    expect(row['pinLat'], isNull);
    expect(row.values, isNot(contains('API상호')));
    expect(row.values, isNot(contains(37.123456)));
  });

  test('직접 핀은 사용자 좌표와 이름을 저장한다', () async {
    final travelId = await createTokyoTravel();
    final tripId = (await repository.getTravel(travelId))!.trips[0].id;

    await repository.addPlace(
      tripId,
      NewPlace.manualPin(lat: 35.66, lng: 139.70, userLabel: ' 숙소 '),
    );

    final place = (await repository.getTravel(
      travelId,
    ))!.trips[0].places.single;
    expect(place.provider, PlaceProvider.pin);
    expect(place.pin, const GeoPoint(35.66, 139.70));
    expect(place.pinSource, PinSource.manualPin);
    expect(place.userLabel, '숙소');
  });

  test('위치를 다시 연결하면 메모·시각·순서는 그대로다', () async {
    final travelId = await createTokyoTravel();
    final tripId = (await repository.getTravel(travelId))!.trips[0].id;
    await repository.addPlace(tripId, _place('A'));
    await repository.addPlace(tripId, _place('B'));
    final placeId = (await repository.getTravel(
      travelId,
    ))!.trips[0].places.last.id;
    await repository.updatePlaceDetail(
      placeId,
      memo: '메모',
      visitTime: '12:00',
      userLabel: 'B',
    );

    await repository.relinkPlace(
      placeId,
      NewPlace.fromCandidate(
        const PlaceCandidate(
          title: 'new',
          address: '',
          lat: 0,
          lng: 0,
          provider: PlaceProvider.google,
          providerPlaceId: 'g-new',
        ),
      ),
    );

    final place = (await repository.getTravel(travelId))!.trips[0].places.last;
    expect(place.id, placeId);
    expect(place.providerPlaceId, 'g-new');
    expect(place.memo, '메모');
    expect(place.visitTime, '12:00');
    expect(place.userLabel, 'B');
  });

  test('이름만 담은 일정은 백업·복원 후에도 같은 행에 메모와 시각을 유지한 채 위치를 연결한다', () async {
    expect(() => NewPlace.nameOnly('  '), throwsArgumentError);
    final travelId = await createTokyoTravel(dayCount: 1);
    final tripId = (await repository.getTravel(travelId))!.trips.single.id;
    final placeId = await repository.addPlaceReturningId(
      tripId,
      NewPlace.nameOnly('  숙소 로비 집합  '),
    );
    await repository.updatePlaceDetail(
      placeId,
      memo: '인원 확인',
      visitTime: '08:10',
      userLabel: '숙소 로비 집합',
    );
    final backup = await repository.exportBackup();
    expect(repository.previewBackup(backup).legacyPlaceCount, 0);
    await repository.importBackup(backup);
    final restored = (await repository.getTravels()).first;
    final place = restored.trips.single.places.single;
    expect(place.provider, PlaceProvider.unlinked);
    expect(place.userLabel, '숙소 로비 집합');
    expect(place.userQuery, isNull);
    expect(place.providerPlaceId, isNull);
    expect(place.pin, isNull);
    await repository.relinkPlace(
      place.id,
      NewPlace.fromCandidate(
        const PlaceCandidate(
          title: '검색 결과 상호',
          address: '주소',
          lat: 35.67,
          lng: 139.75,
          provider: PlaceProvider.google,
          providerPlaceId: 'hotel',
          userQuery: '호텔',
        ),
      ),
    );
    final linked = (await repository.getTravel(
      restored.id,
    ))!.trips.single.places.single;
    expect(linked.id, place.id);
    expect(linked.userLabel, '숙소 로비 집합');
    expect(linked.visitTime, '08:10');
    expect(linked.memo, '인원 확인');
    expect(linked.providerPlaceId, 'hotel');
    expect(linked.provider, PlaceProvider.google);
  });

  test('메모와 방문 시간을 저장한다', () async {
    final travelId = await createTokyoTravel();
    final tripId = (await repository.getTravel(travelId))!.trips[0].id;
    await repository.addPlace(tripId, _place('A'));
    var place = (await repository.getTravel(travelId))!.trips[0].places.single;
    expect(place.memo, '');
    expect(place.visitTime, isNull);

    await repository.updatePlaceDetail(
      place.id,
      memo: '예약 완료',
      visitTime: '10:30',
      userLabel: '  ',
    );

    place = (await repository.getTravel(travelId))!.trips[0].places.single;
    expect(place.memo, '예약 완료');
    expect(place.visitTime, '10:30');
    expect(place.userLabel, isNull, reason: '빈 이름은 null로 저장한다');
  });

  test('장소 상세 저장: 메모·시각·이름·일차 이동을 한 번에 저장한다(A2)', () async {
    final travelId = await createTokyoTravel();
    var travel = (await repository.getTravel(travelId))!;
    final firstTripId = travel.trips[0].id;
    final secondTripId = travel.trips[1].id;
    await repository.addPlace(secondTripId, _place('X'));
    final placeId = await repository.addPlaceReturningId(
      firstTripId,
      _place('A'),
    );

    await repository.savePlaceEdit(
      placeId,
      memo: '예약',
      visitTime: '09:00',
      userLabel: ' 새 이름 ',
      tripId: secondTripId,
    );

    travel = (await repository.getTravel(travelId))!;
    expect(travel.trips[0].places, isEmpty);
    final moved = travel.trips[1].places.last;
    expect(moved.id, placeId);
    expect(moved.memo, '예약');
    expect(moved.visitTime, '09:00');
    expect(moved.userLabel, '새 이름');
    expect(travel.trips[1].places.map((place) => place.userLabel), [
      'X',
      '새 이름',
    ]);
  });

  test('장소 상세 저장: 일차 이동이 실패하면 메모·시각·이름도 되돌린다(A2)', () async {
    final travelId = await createTokyoTravel();
    final otherTravelId = await createTokyoTravel(dayCount: 1);
    final tripId = (await repository.getTravel(travelId))!.trips[0].id;
    final otherTripId = (await repository.getTravel(
      otherTravelId,
    ))!.trips[0].id;
    final placeId = await repository.addPlaceReturningId(tripId, _place('A'));

    await expectLater(
      repository.savePlaceEdit(
        placeId,
        memo: '바뀐 메모',
        visitTime: '10:00',
        userLabel: '바뀐 이름',
        tripId: otherTripId,
      ),
      throwsStateError,
    );

    final place = (await repository.getTravel(
      travelId,
    ))!.trips[0].places.single;
    expect(place.id, placeId);
    expect(place.memo, '');
    expect(place.visitTime, isNull);
    expect(place.userLabel, 'A');
  });

  test('addPlaceReturningId는 새 장소 ID를 돌려주고, 그 ID로 바로 지울 수 있다(A5 취소)', () async {
    final travelId = await createTokyoTravel();
    final tripId = (await repository.getTravel(travelId))!.trips[0].id;
    await repository.addPlace(tripId, _place('A'));

    final placeId = await repository.addPlaceReturningId(tripId, _place('B'));
    var places = (await repository.getTravel(travelId))!.trips[0].places;
    expect(places.last.id, placeId);
    expect(places.last.placeOrder, 1);

    await repository.deletePlace(placeId);
    places = (await repository.getTravel(travelId))!.trips[0].places;
    expect(places.map((place) => place.userLabel), ['A']);
  });

  test('일차를 지우면 장소도 지워지고 번호를 다시 매긴다', () async {
    final travelId = await createTokyoTravel();
    var travel = (await repository.getTravel(travelId))!;
    await repository.addPlace(travel.trips[0].id, _place('A'));
    await repository.addPlace(travel.trips[1].id, _place('B'));

    await repository.deleteTrip(travel.trips[0].id);

    travel = (await repository.getTravel(travelId))!;
    expect(travel.trips.map((trip) => trip.tripOrder), [1, 2]);
    expect(travel.trips[0].places.single.userLabel, 'B');
    expect(await database.query('place'), hasLength(1));
  });

  test('마지막 남은 일차는 지울 수 없다', () async {
    final travelId = await createTokyoTravel(dayCount: 1);
    final tripId = (await repository.getTravel(travelId))!.trips.single.id;

    expect(() => repository.deleteTrip(tripId), throwsStateError);
  });

  test('일차 추가는 최대 일수를 넘지 않는다', () async {
    final travelId = await createTokyoTravel(dayCount: maxTripDays - 1);

    await repository.addTrip(travelId);
    expect(
      (await repository.getTravel(travelId))!.trips,
      hasLength(maxTripDays),
    );
    expect(() => repository.addTrip(travelId), throwsStateError);
  });

  test('여행을 지우면 일차와 장소가 함께 지워진다', () async {
    final travelId = await createTokyoTravel();
    final otherTravelId = await createTokyoTravel(dayCount: 1);
    final tripId = (await repository.getTravel(travelId))!.trips[0].id;
    await repository.addPlace(tripId, _place('A'));

    await repository.deleteTravel(travelId);

    expect(await repository.getTravel(travelId), isNull);
    expect(await repository.getTravel(otherTravelId), isNotNull);
    expect(await database.query('trip'), hasLength(1));
    expect(await database.query('place'), isEmpty);
  });

  test('백업 v2를 내보내고 가져오면 같은 여행이 추가된다', () async {
    final travelId = await createTokyoTravel(dayCount: 2);
    final tripId = (await repository.getTravel(travelId))!.trips[1].id;
    await repository.addPlace(tripId, _place('A'));
    final placeId = (await repository.getTravel(
      travelId,
    ))!.trips[1].places.single.id;
    await repository.updatePlaceDetail(
      placeId,
      memo: '메모',
      visitTime: '09:00',
      userLabel: 'A',
    );

    await repository.addPlace(
      tripId,
      NewPlace.manualPin(lat: 35.66, lng: 139.70, userLabel: '숙소'),
    );

    for (final table in ['photo', 'photo_draft']) {
      await database.insert(table, {
        'id': 'private-photo-id',
        'file_path': 'photos/private-photo.jpg',
        'trip_id': tripId,
        'created_at': '2027-03-14',
        'sort_order': 0,
        if (table == 'photo_draft') ...{
          'source': 'camera',
          'gallery_state': 'pending',
        },
      });
    }
    final backup = await repository.exportBackup();
    expect(jsonEncode(backup), isNot(contains('private-photo')));
    expect(jsonEncode(backup), isNot(contains('"photo')));
    expect(backup['version'], 2);
    expect(backup['attribution'], contains(contains('OpenStreetMap')));
    final importedCount = await repository.importBackup(
      jsonDecode(jsonEncode(backup)) as Map<String, dynamic>,
    );

    expect(importedCount, 1);
    final travels = await repository.getTravels();
    expect(travels, hasLength(2));
    final imported = travels.first;
    expect(imported.id, isNot(travelId));
    expect(imported.travelName, '도쿄 여행');
    expect(imported.startDate, DateTime(2027, 3, 14));
    expect(imported.trips, hasLength(2));
    final importedPlaces = imported.trips[1].places;
    expect(importedPlaces, hasLength(2));
    expect(importedPlaces[0].provider, PlaceProvider.google);
    expect(importedPlaces[0].providerPlaceId, 'g-A');
    expect(importedPlaces[0].userLabel, 'A');
    expect(importedPlaces[0].memo, '메모');
    expect(importedPlaces[0].visitTime, '09:00');
    expect(importedPlaces[1].provider, PlaceProvider.pin);
    expect(importedPlaces[1].pin, const GeoPoint(35.66, 139.70));
    expect(importedPlaces[1].pinSource, PinSource.manualPin);
  });

  test('백업 v1을 가져오면 장소는 unlinked가 되고 상호·주소·좌표는 버린다', () async {
    final importedCount = await repository.importBackup({
      'format': 'pj_trip_backup',
      'version': 1,
      'travels': [
        {
          'travelName': '부산 여행',
          'placeName': '부산광역시',
          'lat': 35.1796,
          'lng': 129.0756,
          'bounds': null,
          'startDate': '2027-05-01',
          'trips': [
            {
              'tripName': 'Day 1',
              'tripOrder': 1,
              'places': [
                {
                  'placeName': 'V1상호',
                  'lat': 35.111111,
                  'lng': 129.222222,
                  'placeAddress': 'V1주소',
                  'memo': '메모1',
                  'visitTime': '09:30',
                },
                {
                  'placeName': 'V1상호2',
                  'lat': 35.3,
                  'lng': 129.3,
                  'placeAddress': '',
                },
              ],
            },
          ],
        },
      ],
    });

    expect(importedCount, 1);
    final places = (await repository.getTravels()).single.trips.single.places;
    expect(places.map((place) => place.provider), [
      PlaceProvider.unlinked,
      PlaceProvider.unlinked,
    ]);
    expect(places.map((place) => place.memo), ['메모1', '']);
    expect(places.first.visitTime, '09:30');
    expect(places.first.userLabel, isNull);
    expect(places.first.pin, isNull);

    final dump = jsonEncode(await database.query('place'));
    expect(dump, isNot(contains('V1상호')));
    expect(dump, isNot(contains('V1주소')));
    expect(dump, isNot(contains('35.111111')));
  });

  test('백업 v2의 잘못된 장소 값은 거부하고 아무것도 저장하지 않는다', () async {
    Map<String, dynamic> backupWithPlace(Map<String, dynamic> place) => {
      'format': 'pj_trip_backup',
      'version': 2,
      'travels': [
        {
          'travelName': '여행',
          'placeName': '도쿄',
          'lat': 35.0,
          'lng': 139.0,
          'trips': [
            {
              'places': [place],
            },
          ],
        },
      ],
    };

    for (final badPlace in [
      {'provider': 'naver', 'providerPlaceId': '1'},
      {'provider': 'kakao'},
      {'provider': 'google', 'providerPlaceId': ' '},
      {'provider': 'pin', 'pinLat': 35.0},
      {
        'provider': 'pin',
        'pinLat': 135.0,
        'pinLng': 139.0,
        'pinSource': 'manual_pin',
      },
      {'provider': 'unlinked', 'visitTime': '25:99'},
      // 핀 좌표는 provider=pin에만 허용한다.
      {
        'provider': 'google',
        'providerPlaceId': 'g',
        'pinLat': 35.0,
        'pinLng': 139.0,
        'pinSource': 'manual_pin',
      },
      {'provider': 'unlinked', 'pinLat': 35.0, 'pinLng': 139.0},
      {'provider': 'unlinked', 'pinSource': 'manual_pin'},
    ]) {
      expect(
        () => repository.previewBackup(backupWithPlace(badPlace)),
        throwsFormatException,
        reason: 'preview: $badPlace',
      );
      await expectLater(
        repository.importBackup(backupWithPlace(badPlace)),
        throwsFormatException,
        reason: '$badPlace',
      );
    }
    expect(
      () => repository.importBackup({
        'format': 'pj_trip_backup',
        'version': 3,
        'travels': <dynamic>[],
      }),
      throwsFormatException,
    );
    expect(await repository.getTravels(), isEmpty);
  });

  test('백업의 잘못된 날짜·좌표·일수는 미리보기부터 거부하고 기존 여행을 보존한다', () async {
    final savedId = await createTokyoTravel(dayCount: 1);
    final valid = (await repository.getTravel(savedId))!.toBackupJson();
    final bounds = {
      'lowLatitude': 35,
      'lowLongitude': 138,
      'highLatitude': 36,
      'highLongitude': 140,
    };
    for (final version in [1, 2]) {
      for (final invalidField in <Map<String, dynamic>>[
        {'travelName': '  '},
        {'lat': 91.0},
        {'lng': -181.0},
        {'lat': double.nan},
        {'lng': double.infinity},
        {
          'bounds': {...bounds, 'lowLatitude': 37},
        },
        {
          'bounds': {...bounds, 'highLongitude': 181},
        },
        {'startDate': '2027-02-29'},
        {'startDate': 'not a date'},
        {'modifiedAtSeconds': 'bad'},
        {'modifiedAtSeconds': 999999999999999},
        {'trips': []},
        {
          'trips': List.filled(maxTripDays + 1, {'places': []}),
        },
        {
          'trips': [
            {
              'places': [null],
            },
          ],
        },
      ]) {
        final backup = <String, dynamic>{
          'format': 'pj_trip_backup',
          'version': version,
          'travels': [
            valid,
            {...valid, ...invalidField},
          ],
        };
        expect(
          () => repository.previewBackup(backup),
          throwsFormatException,
          reason: '$invalidField',
        );
        await expectLater(
          repository.importBackup(backup),
          throwsFormatException,
          reason: '$invalidField',
        );
      }
    }
    expect((await repository.getTravels()).single.id, savedId);
  });

  test('윤일과 날짜 변경선을 지나는 여행 경계는 백업에서 복구된다', () async {
    final backup = <String, dynamic>{
      'format': 'pj_trip_backup',
      'version': 2,
      'travels': [
        {
          'travelName': '피지',
          'lat': -18,
          'lng': 179,
          'bounds': {
            'lowLatitude': -20,
            'lowLongitude': 177,
            'highLatitude': -17,
            'highLongitude': -179,
          },
          'startDate': '2028-02-29',
          'trips': [
            {'places': []},
          ],
        },
      ],
    };
    expect(repository.previewBackup(backup).travelCount, 1);
    expect(await repository.importBackup(backup), 1);
    final trip = (await repository.getTravels()).single;
    expect(trip.startDate, DateTime(2028, 2, 29));
    expect(trip.bounds!.highLongitude, -179);
  });

  test('백업과 공유 텍스트에 API 상호·주소·응답 좌표가 새지 않는다', () async {
    await initializeDateFormatting('ko');
    final travelId = await createTokyoTravel(dayCount: 1);
    final tripId = (await repository.getTravel(travelId))!.trips.single.id;
    const apiResults = [
      PlaceCandidate(
        title: 'API상호카카오',
        address: 'API주소카카오',
        lat: 37.123456,
        lng: 127.654321,
        provider: PlaceProvider.kakao,
        providerPlaceId: '555',
        userQuery: '사용자검색어',
      ),
      PlaceCandidate(
        title: 'API상호구글',
        address: 'API주소구글',
        lat: 35.987654,
        lng: 139.876543,
        provider: PlaceProvider.google,
        providerPlaceId: 'ChIJ_g',
      ),
    ];
    for (final candidate in apiResults) {
      await repository.addPlace(tripId, NewPlace.fromCandidate(candidate));
    }

    final backupText = jsonEncode(await repository.exportBackup());
    final shareText = buildItineraryText(
      travel: (await repository.getTravel(travelId))!,
      dayLabel: (day) => '$day일차',
      placeLabel: (order) => '장소 $order',
      localeName: 'ko',
    );

    for (final candidate in apiResults) {
      for (final leaked in [
        candidate.title,
        candidate.address,
        '${candidate.lat}',
        '${candidate.lng}',
      ]) {
        expect(backupText, isNot(contains(leaked)), reason: 'backup: $leaked');
        expect(shareText, isNot(contains(leaked)), reason: 'share: $leaked');
      }
    }
    final backup = jsonDecode(backupText) as Map<String, dynamic>;
    final places =
        ((backup['travels'] as List).single['trips'] as List).single['places']
            as List;
    for (final place in places.cast<Map<String, dynamic>>()) {
      for (final key in _forbiddenPlaceColumns) {
        expect(place.containsKey(key), isFalse, reason: key);
      }
    }
    expect(shareText, contains('https://place.map.kakao.com/555'));
    expect(shareText, contains('query_place_id=ChIJ_g'));
  });

  test('잘못된 백업은 거부하고 아무것도 저장하지 않는다', () async {
    expect(
      () => repository.importBackup({'format': 'something_else'}),
      throwsFormatException,
    );
    expect(
      () => repository.importBackup({
        'format': 'pj_trip_backup',
        'version': 1,
        'travels': [
          {'travelName': '정상', 'lat': 1.0, 'lng': 1.0, 'trips': <dynamic>[]},
          {'travelName': null},
        ],
      }),
      throwsFormatException,
    );
    await Future<void>.delayed(Duration.zero);
    expect(await repository.getTravels(), isEmpty);
  });

  test('버전 관리 도입 전 DB(user_version 0)도 데이터 유지한 채 마이그레이션된다', () async {
    final legacyPath = 'legacy_${DateTime.now().microsecondsSinceEpoch}.db';
    await databaseFactoryFfi.deleteDatabase(legacyPath);
    final legacy = await databaseFactoryFfi.openDatabase(legacyPath);
    await legacy.execute(
      'CREATE TABLE travel (id INTEGER PRIMARY KEY AUTOINCREMENT, travelName TEXT, placeName TEXT, lat REAL, lng REAL, isSponsored INTEGER DEFAULT 0, sponsorName TEXT, description TEXT, placeAddress TEXT, navigationUrl TEXT, boundsLowLatitude REAL, boundsLowLongitude REAL, boundsHighLatitude REAL, boundsHighLongitude REAL)',
    );
    await legacy.execute(
      'CREATE TABLE trip (id INTEGER PRIMARY KEY AUTOINCREMENT, travelId INTEGER, tripName TEXT, tripOrder INTEGER)',
    );
    await legacy.execute(
      'CREATE TABLE place (id INTEGER PRIMARY KEY AUTOINCREMENT, tripId INTEGER, placeOrder INTEGER, placeName TEXT, lat REAL, lng REAL, placeAddress TEXT, navigationUrl TEXT)',
    );
    await legacy.insert('travel', {
      'travelName': '부산',
      'placeName': '부산광역시',
      'lat': 35.1796,
      'lng': 129.0756,
    });
    await legacy.insert('trip', {
      'travelId': 1,
      'tripName': 'd1',
      'tripOrder': 1,
    });
    await legacy.insert('place', {
      'tripId': 1,
      'placeOrder': 1,
      'placeName': '<b>해운대</b> 해수욕장',
      'lat': 35.1587,
      'lng': 129.1604,
      'placeAddress': '부산',
      'navigationUrl': 'place_url_x',
    });
    await legacy.close();

    final migrated = await AppDatabase.openWith(databaseFactoryFfi, legacyPath);
    addTearDown(() async {
      await migrated.close();
      await databaseFactoryFfi.deleteDatabase(legacyPath);
    });

    expect(await migrated.getVersion(), AppDatabase.schemaVersion);
    expect(
      await _freePageCount(migrated),
      0,
      reason: 'onCreate 경로로 v3가 돼도 VACUUM한다',
    );
    final travel = (await TravelRepository(migrated).getTravels()).single;
    expect(travel.travelName, '부산');
    expect(travel.isInKorea, isTrue);
    expect(travel.startDate, isNull);
    final place = travel.trips.single.places.single;
    expect(place.provider, PlaceProvider.unlinked);
    expect(place.memo, '');

    await TravelRepository(
      migrated,
    ).updatePlaceDetail(place.id, memo: 'ok', visitTime: null, userLabel: null);
  });

  test('v2 DB를 v3로 올리면 행 수·순서·메모·시각은 남고 API 열은 사라진다', () async {
    final path = 'v2_${DateTime.now().microsecondsSinceEpoch}.db';
    await databaseFactoryFfi.deleteDatabase(path);
    await _createV2Database(path);

    final migrated = await AppDatabase.openWith(databaseFactoryFfi, path);
    addTearDown(() async {
      await migrated.close();
      await databaseFactoryFfi.deleteDatabase(path);
    });

    expect(await migrated.getVersion(), AppDatabase.schemaVersion);
    final freePages = await migrated.rawQuery('PRAGMA freelist_count');
    expect(
      freePages.single.values.single,
      0,
      reason: '업그레이드 직후 VACUUM으로 지운 값이 빈 페이지에 남지 않는다',
    );
    final placeColumns = await _columnsOf(migrated, 'place');
    for (final column in _forbiddenPlaceColumns) {
      expect(placeColumns, isNot(contains(column)));
    }
    expect(
      await _columnsOf(migrated, 'travel'),
      containsAll(['placeName', 'lat', 'lng']),
      reason: 'travel 테이블(OpenStreetMap 값)은 그대로 둔다',
    );

    final travel = (await TravelRepository(migrated).getTravels()).single;
    expect(travel.travelName, '부산 여행');
    expect(travel.startDate, DateTime(2027, 5, 1));
    final dayOne = travel.trips[0].places;
    final dayTwo = travel.trips[1].places;
    expect(dayOne.length + dayTwo.length, 3);
    // 순서는 예전 placeOrder 순으로 0부터 다시 매긴다.
    expect(dayOne.map((place) => place.memo), ['아침 산책', '야경']);
    expect(dayOne.map((place) => place.placeOrder), [0, 1]);
    expect(dayOne.map((place) => place.visitTime), ['08:00', '21:00']);
    expect(dayTwo.single.memo, '');
    expect([...dayOne, ...dayTwo].map((place) => place.provider).toSet(), {
      PlaceProvider.unlinked,
    });

    final dump = jsonEncode(await migrated.query('place'));
    for (final leaked in ['해운대', '광안리', '수영구', '35.1587', 'place.map']) {
      expect(dump, isNot(contains(leaked)));
    }

    // 업그레이드 후에도 정상적으로 쓰고 읽는다.
    await TravelRepository(
      migrated,
    ).addPlace(dayTwo.single.tripId, _place('새'));
    final reloaded = (await TravelRepository(migrated).getTravels()).single;
    expect(reloaded.trips[1].places.map((place) => place.placeOrder), [0, 1]);
  });

  test('VACUUM 전에 앱이 꺼졌어도(빈 페이지가 남은 v3 DB) 다음 실행에서 정리한다', () async {
    final path = 'v3_free_${DateTime.now().microsecondsSinceEpoch}.db';
    await databaseFactoryFfi.deleteDatabase(path);
    final interrupted = await databaseFactoryFfi.openDatabase(
      path,
      options: AppDatabase.openOptions,
    );
    final repository = TravelRepository(interrupted);
    final travelId = await repository.createTravel(
      travelName: 't',
      destination: _tokyo,
      dayCount: 1,
    );
    final tripId = (await repository.getTravel(travelId))!.trips.single.id;
    for (var index = 0; index < 300; index++) {
      await repository.addPlace(tripId, _place('장소 이름 $index' * 20));
    }
    await interrupted.delete('place');
    expect(await _freePageCount(interrupted), greaterThan(0));
    await interrupted.close();

    final reopened = await AppDatabase.openWith(databaseFactoryFfi, path);
    addTearDown(() async {
      await reopened.close();
      await databaseFactoryFfi.deleteDatabase(path);
    });
    expect(await _freePageCount(reopened), 0);
  });

  test('DB 예외 로그에는 SQL 인자(장소 ID·좌표)가 남지 않는다', () async {
    Object? caught;
    try {
      await database.insert('no_such_table', {
        'placeId': 'ChIJ_secret',
        'lat': 35.123456,
      });
    } catch (error) {
      caught = error;
    }

    expect(caught, isA<DatabaseException>());
    expect(caught.toString(), contains('ChIJ_secret'), reason: '원본에는 인자가 있다');
    final logged = describeErrorForLog(caught!);
    expect(logged, isNot(contains('ChIJ_secret')));
    expect(logged, isNot(contains('35.123456')));
  });

  test('백업 v2: 여행 지역과 맞지 않는 공급자는 unlinked로 가져온다', () async {
    Map<String, dynamic> travelWith(
      double lat,
      double lng,
      Map<String, dynamic> place,
    ) => {
      'travelName': '여행',
      'placeName': '',
      'lat': lat,
      'lng': lng,
      'trips': [
        {
          'places': [place],
        },
      ],
    };

    await repository.importBackup({
      'format': 'pj_trip_backup',
      'version': 2,
      'travels': [
        // 해외(도쿄) 여행의 카카오 장소
        travelWith(35.6895, 139.6917, {
          'provider': 'kakao',
          'providerPlaceId': '555',
          'userQuery': '검색어',
          'userLabel': '내 이름',
          'memo': 'm1',
        }),
        // 국내(부산) 여행의 구글 장소
        travelWith(35.1796, 129.0756, {
          'provider': 'google',
          'providerPlaceId': 'ChIJ_x',
          'memo': 'm2',
        }),
        // 맞는 조합은 그대로
        travelWith(35.1796, 129.0756, {
          'provider': 'kakao',
          'providerPlaceId': '777',
          'userQuery': '해운대',
        }),
      ],
    });

    final rows = await database.query('place', orderBy: 'id ASC');
    expect(rows.map((row) => row['provider']), [
      'unlinked',
      'unlinked',
      'kakao',
    ]);
    expect(rows[0]['providerPlaceId'], isNull);
    expect(rows[0]['userQuery'], isNull);
    expect(rows[0]['userLabel'], '내 이름');
    expect(rows[0]['memo'], 'm1');
    expect(rows[1]['providerPlaceId'], isNull);
    expect(rows[1]['memo'], 'm2');
    expect(rows[2]['providerPlaceId'], '777');
  });

  group('previewBackup (가져오기 전 확인)', () {
    Map<String, dynamic> legacyBackup({required int placeCount}) => {
      'format': 'pj_trip_backup',
      'version': 1,
      'travels': [
        {
          'travelName': '부산 여행',
          'placeName': '부산광역시',
          'lat': 35.1796,
          'lng': 129.0756,
          'trips': [
            {
              'places': [
                for (int index = 0; index < placeCount; index++)
                  {'placeName': 'V1상호$index', 'lat': 35.1, 'lng': 129.1},
              ],
            },
          ],
        },
      ],
    };

    test('v2 백업은 여행 수만 세고 재연결 장소는 0, DB에는 쓰지 않는다', () async {
      final travelId = await createTokyoTravel(dayCount: 2);
      final tripId = (await repository.getTravel(travelId))!.trips.first.id;
      await repository.addPlace(tripId, _place('A'));
      await createTokyoTravel();
      final backup =
          jsonDecode(jsonEncode(await repository.exportBackup()))
              as Map<String, dynamic>;

      final preview = repository.previewBackup(backup);

      expect(preview.travelCount, 2);
      expect(preview.legacyPlaceCount, 0);
      expect(await repository.getTravels(), hasLength(2));
    });

    test('v1 백업은 모든 장소를 재연결 필요로 센다', () async {
      final preview = repository.previewBackup(legacyBackup(placeCount: 3));

      expect(preview.travelCount, 1);
      expect(preview.legacyPlaceCount, 3);
      expect(await repository.getTravels(), isEmpty);
    });

    test('같은 백업을 두 번 가져오면 여행이 중복으로 추가된다', () async {
      final backup = legacyBackup(placeCount: 1);
      await repository.importBackup(backup);
      await repository.importBackup(backup);

      expect(await repository.getTravels(), hasLength(2));
    });

    test('형식이 맞지 않으면 FormatException', () {
      expect(
        () => repository.previewBackup({'format': 'other', 'version': 2}),
        throwsFormatException,
      );
      expect(
        () => repository.previewBackup({
          'format': 'pj_trip_backup',
          'version': 99,
          'travels': [],
        }),
        throwsFormatException,
      );
      expect(
        () => repository.previewBackup({
          'format': 'pj_trip_backup',
          'version': 2,
          'travels': 'broken',
        }),
        throwsFormatException,
      );
    });
  });

  Future<void> checkLocalSchema(Database db) async {
    final removed = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE name IN "
      "('live_share', 'revoke_travel_share', 'revoke_day_share')",
    );
    expect(removed, isEmpty);
    expect(await _columnsOf(db, 'place'), contains('timeEstimated'));
  }

  test('새 설치에는 기기에서 사용하는 일정·기록만 준비한다', () async {
    await checkLocalSchema(database);
  });

  for (final version in [10, 11]) {
    test('개발 DB v$version에서 이전 부가 정보만 정리하고 일정과 일기·사진을 보존한다', () async {
      final path =
          'local_${version}_${DateTime.now().microsecondsSinceEpoch}.db';
      addTearDown(() => databaseFactoryFfi.deleteDatabase(path));
      final legacy = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: version,
          onCreate: (db, _) async {
            await db.execute(
              'CREATE TABLE travel(id INTEGER PRIMARY KEY, travelName TEXT)',
            );
            await db.execute(
              'CREATE TABLE trip(id INTEGER PRIMARY KEY, travelId INTEGER, journal TEXT)',
            );
            await db.execute(
              'CREATE TABLE photo(id TEXT PRIMARY KEY, trip_id INTEGER, file_path TEXT)',
            );
            final extra = version == 11
                ? ', timeEstimated INTEGER NOT NULL DEFAULT 0'
                : '';
            await db.execute(
              'CREATE TABLE place(id INTEGER PRIMARY KEY, tripId INTEGER, visitTime TEXT, timeLocked INTEGER$extra)',
            );
            await db.execute(
              'CREATE TABLE live_share(travelId INTEGER, dayId INTEGER, stopping INTEGER)',
            );
            await db.execute(
              'CREATE TRIGGER revoke_travel_share AFTER DELETE ON travel BEGIN UPDATE live_share SET stopping=1 WHERE travelId=OLD.id; END',
            );
            await db.execute(
              'CREATE TRIGGER revoke_day_share AFTER DELETE ON trip BEGIN UPDATE live_share SET stopping=1 WHERE dayId=OLD.id; END',
            );
            await db.execute("INSERT INTO travel VALUES(1, '부산')");
            await db.execute("INSERT INTO trip VALUES(2, 1, '해변 산책')");
            await db.execute(
              "INSERT INTO photo VALUES('image', 2, 'photos/test.jpg')",
            );
            await db.execute(
              "INSERT INTO place(id,tripId,visitTime,timeLocked) VALUES(7,2,'09:00',1),(8,2,'11:20',0)",
            );
            if (version == 11) {
              await db.execute('UPDATE place SET timeEstimated=1 WHERE id=8');
            }
            await db.execute('INSERT INTO live_share VALUES(1, 2, 0)');
          },
        ),
      );
      final before = <String, List<Map<String, Object?>>>{
        for (final table in ['travel', 'trip', 'photo', 'place'])
          table: await legacy.query(table, orderBy: 'id'),
      };
      await legacy.close();
      final migrated = await AppDatabase.openWith(databaseFactoryFfi, path);
      addTearDown(migrated.close);
      await checkLocalSchema(migrated);
      expect(await migrated.getVersion(), AppDatabase.schemaVersion);
      for (final table in before.keys) {
        expect(await migrated.query(table, orderBy: 'id'), [
          for (final row in before[table]!)
            {if (table == 'place') 'timeEstimated': 0, ...row},
        ]);
      }
    });
  }

  test('v6 일정과 사진을 보존하고 업데이트 후 처음 편집할 때만 수정 시각을 기록한다', () async {
    final path = 'v6_${DateTime.now().microsecondsSinceEpoch}.db';
    addTearDown(() => databaseFactoryFfi.deleteDatabase(path));
    // 이전 앱처럼 수정 시각 열과 트리거가 없는 파일을 열어 실제 업그레이드를 거친다.
    final legacy = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 6,
        onCreate: (db, _) async {
          await db.execute('''CREATE TABLE travel(
            id INTEGER PRIMARY KEY, travelName TEXT, placeName TEXT,
            lat REAL, lng REAL, startDate TEXT)''');
          await db.execute(
            '''CREATE TABLE trip(
            id INTEGER PRIMARY KEY, travelId INTEGER, tripName TEXT, tripOrder INTEGER)''',
          );
          await db.execute('''CREATE TABLE place(
            id INTEGER PRIMARY KEY, tripId INTEGER, placeOrder INTEGER, provider TEXT,
            providerPlaceId TEXT, userQuery TEXT, userLabel TEXT, pinLat REAL, pinLng REAL,
            pinSource TEXT, memo TEXT, visitTime TEXT, userCategory TEXT)''');
          await db.execute(
            '''CREATE TABLE photo(
            id TEXT PRIMARY KEY, trip_id INTEGER REFERENCES trip(id),
            place_id INTEGER, file_path TEXT, sort_order INTEGER, created_at TEXT)''',
          );
          await db.execute(
            "INSERT INTO travel VALUES(6, '봄 여행', '도쿄', 35.6, 139.7, '2027-03-14')",
          );
          await db.execute("INSERT INTO trip VALUES(21, 6, 'Day 1', 1)");
          await db.execute(
            '''INSERT INTO place
            (id, tripId, placeOrder, provider, providerPlaceId, userLabel, memo, visitTime, userCategory)
            VALUES(43, 21, 0, 'google', 'g-id', '전망대', '예매 완료', '13:00', 'sight')''',
          );
          await db.execute(
            '''INSERT INTO photo
            VALUES('p1', 21, NULL, 'photos/old.jpg', 0, '2026-12-14T00:00:00Z')''',
          );
        },
      ),
    );
    final photos = await legacy.query('photo');
    final places = await legacy.query('place');
    await legacy.close();

    final migrated = await AppDatabase.openWith(databaseFactoryFfi, path);
    addTearDown(migrated.close);
    expect(await migrated.getVersion(), AppDatabase.schemaVersion);
    final repo = TravelRepository(migrated);
    final travel = (await repo.getTravel(6))!;
    expect(travel.modifiedAt, isNull);
    expect(travel.startDate, DateTime(2027, 3, 14));
    expect(travel.trips.single.places.single.userLabel, '전망대');
    expect(await migrated.query('place'), [
      for (final place in places)
        {
          ...place,
          'visited': 0,
          'routeLocked': null,
          'timeLocked': 0,
          'timeEstimated': 0,
        },
    ]);
    expect(travel.trips.single.journal, isEmpty);
    expect(travel.trips.single.mood, isNull);
    expect(travel.trips.single.coverPhotoId, isNull);
    expect(await migrated.query('photo'), photos);
    await repo.updatePlaceLabel(43, '전망대 입구');
    expect((await repo.getTravel(6))!.modifiedAt, isNotNull);
    expect(await migrated.query('photo'), photos);
  });

  test('v4 DB를 v5로 올리면 사진의 장소 연결이 비고, 장소를 옮겨도 사진은 일차에 남는다', () async {
    final path = 'v4_${DateTime.now().microsecondsSinceEpoch}.db';
    await databaseFactoryFfi.deleteDatabase(path);
    final legacy = await AppDatabase.openWith(databaseFactoryFfi, path);
    final legacyRepository = TravelRepository(legacy);
    final travelId = await legacyRepository.createTravel(
      travelName: 't',
      destination: _tokyo,
      dayCount: 2,
    );
    final trips = (await legacyRepository.getTravel(travelId))!.trips;
    final firstTripId = trips.first.id;
    final secondTripId = trips.last.id;
    final placeId = await legacyRepository.addPlaceReturningId(
      firstTripId,
      _place('A'),
    );
    await legacy.insert('photo', {
      'id': 'legacy',
      'trip_id': firstTripId,
      'place_id': placeId,
      'file_path': 'photos/legacy.jpg',
      'sort_order': 0,
      'created_at': '2026-12-14T00:00:00Z',
    });
    // v4 상태를 흉내 낸다: 장소를 따라 사진을 옮기는 트리거와 버전 4.
    await legacy.execute(
      '''CREATE TRIGGER move_day_photos AFTER UPDATE OF tripId ON place
      BEGIN UPDATE photo SET trip_id=NEW.tripId WHERE place_id=NEW.id; END''',
    );
    await legacy.setVersion(4);
    await legacy.close();

    final migrated = await AppDatabase.openWith(databaseFactoryFfi, path);
    addTearDown(() async {
      await migrated.close();
      await databaseFactoryFfi.deleteDatabase(path);
    });

    expect(await migrated.getVersion(), AppDatabase.schemaVersion);
    final photoTriggers = await migrated.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'trigger' AND lower(sql) LIKE '%photo%'",
    );
    // v8에서 사진 삭제 시 일차의 대표 사진만 해제한다. 장소 연결 트리거는 없다.
    expect(photoTriggers, [
      {'name': 'clear_day_cover'},
    ]);
    final photo = (await migrated.query('photo')).single;
    expect(photo['place_id'], isNull);

    await TravelRepository(migrated).movePlace(placeId, secondTripId);
    final movedPhoto = (await migrated.query('photo')).single;
    expect(movedPhoto['trip_id'], firstTripId);
  });
}
