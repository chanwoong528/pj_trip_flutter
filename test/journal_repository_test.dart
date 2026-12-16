import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _busan = PlaceCandidate(
  title: '부산',
  address: '대한민국',
  lat: 35.18,
  lng: 129.08,
);
const _entry = '오늘은 해가 늦게 졌다.\n  다시 오고 싶은 바다 🌊';
const _cover = 'private-cover-id';

Future<void> _photo(
  Database db,
  int day,
  String id, {
  bool draft = false,
}) async {
  await db.insert(draft ? 'photo_draft' : 'photo', {
    'id': id,
    'trip_id': day,
    'file_path': 'personal/$id.jpg',
    'sort_order': 0,
    'created_at': '2026-12-15T11:30:00',
    if (draft) ...{'source': 'picker', 'gallery_state': 'notNeeded'},
  });
}

String _share(ModelTravel travel, {required bool memo}) => buildItineraryText(
  travel: travel,
  dayLabel: (day) => '$day일차',
  placeLabel: (number) => '장소 $number',
  localeName: 'ko',
  includeMemo: memo,
);

void main() {
  setUpAll(sqfliteFfiInit);

  test('v7의 장소·메모·사진을 유지하고 재업그레이드해도 기록과 고정을 초기화하지 않는다', () async {
    final options = AppDatabase.openOptions;
    final upgrade = options.onUpgrade!;
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: AppDatabase.schemaVersion,
        onConfigure: options.onConfigure,
        onCreate: (db, version) async {
          // v7에서 마이그레이션과 저장소 조회에 쓰이는 열과 기존 행을 준비한다.
          await db.execute('''CREATE TABLE travel(
            id INTEGER PRIMARY KEY, travelName TEXT, placeName TEXT,
            lat REAL, lng REAL, modifiedAtSeconds INTEGER)''');
          await db.execute(
            '''CREATE TABLE trip(
            id INTEGER PRIMARY KEY, travelId INTEGER, tripName TEXT, tripOrder INTEGER)''',
          );
          await db.execute('''CREATE TABLE place(
            id INTEGER PRIMARY KEY, tripId INTEGER, placeOrder INTEGER, provider TEXT,
            userLabel TEXT, memo TEXT, visitTime TEXT, userCategory TEXT)''');
          await db.execute('''CREATE TABLE photo(
            id TEXT PRIMARY KEY, trip_id INTEGER REFERENCES trip(id),
            file_path TEXT, sort_order INTEGER, created_at TEXT)''');
          await db.execute(
            "INSERT INTO travel VALUES(8,'옛 여행','부산',35.18,129.08,42)",
          );
          await db.execute("INSERT INTO trip VALUES(17,8,'Day 1',1)");
          await db.execute(
            "INSERT INTO place VALUES(29,17,0,'unlinked','광안리','야경','21:00','sight')",
          );
          await _photo(db, 17, _cover);
          await upgrade(db, 7, version);
        },
      ),
    );
    addTearDown(db.close);
    expect(await db.getVersion(), AppDatabase.schemaVersion);
    final repository = TravelRepository(db);
    final old = (await repository.getTravels()).single.trips.single;
    expect(old.journal, isEmpty);
    expect(old.mood, isNull);
    expect(old.coverPhotoId, isNull);
    expect(old.places.single.visited, isFalse);
    expect(old.places.single.memo, '야경');
    expect(old.places.single.visitTime, '21:00');
    expect(old.places.single.timeLocked, isFalse);
    expect(old.places.single.userLabel, '광안리');
    expect((await repository.photos.photos(17)).single.id, _cover);

    await repository.saveJournal(tripId: 17, journal: _entry, mood: 'happy');
    await repository.setVisited(tripId: 17, placeId: 29, visited: true);
    await repository.setDayCover(tripId: 17, photoId: _cover);
    await repository.updateDayTimes(
      travelId: 8,
      tripId: 17,
      expected: {29: '21:00'},
      changes: {},
      lockChanges: {29: true},
    );
    await upgrade(db, 7, AppDatabase.schemaVersion);
    final saved = (await repository.getTravels()).single;
    final day = saved.trips.single;
    expect(day.journal, _entry);
    expect(day.mood, 'happy');
    expect(day.coverPhotoId, _cover);
    expect(day.places.single.visited, isTrue);
    expect(day.places.single.timeLocked, isTrue);
    expect(saved.modifiedAt, DateTime.fromMillisecondsSinceEpoch(42000));
  });

  group('일차별 추억', () {
    late Database db;
    late TravelRepository repository;
    late int travelId, day, nextDay, place;

    Future<ModelTravel> read() async => (await repository.getTravel(travelId))!;

    setUp(() async {
      db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: AppDatabase.openOptions,
      );
      addTearDown(db.close);
      repository = TravelRepository(db);
      travelId = await repository.createTravel(
        travelName: '여름 여행',
        destination: _busan,
        dayCount: 2,
      );
      final trips = (await read()).trips;
      day = trips.first.id;
      nextDay = trips.last.id;
      place = await repository.addPlaceReturningId(
        day,
        NewPlace.nameOnly('해변'),
      );
      await repository.updatePlaceDetail(
        place,
        memo: '식사 예약',
        visitTime: '13:00',
        userLabel: '해변',
      );
      await _photo(db, day, _cover);
      await db.update('travel', {'modifiedAtSeconds': 1});
    });

    Future<void> record() async {
      await repository.saveJournal(
        tripId: day,
        journal: _entry,
        mood: 'wistful',
      );
      await repository.setVisited(tripId: day, placeId: place, visited: true);
      await repository.setDayCover(tripId: day, photoId: _cover);
    }

    test('시간표 편집·복사 시 기록이 유지되고 메모 포함 공유에도 일기와 방문 정보는 노출되지 않는다', () async {
      final before = await read();
      await record();
      final saved = await read();
      expect(saved.modifiedAt, before.modifiedAt);
      for (final memo in [false, true]) {
        expect(_share(saved, memo: memo), _share(before, memo: memo));
      }
      final copy = saved.withDayTimes(day, {place: '13:30'}).trips.first;
      expect(copy.journal, _entry);
      expect(copy.mood, 'wistful');
      expect(copy.coverPhotoId, _cover);
      expect(copy.places.single.visited, isTrue);
      expect(copy.places.single.visitTime, '13:30');
      expect(copy.places.single.memo, '식사 예약');
      expect(saved.trips.first.places.single.visitTime, '13:00');
      expect(saved.trips.last.journal, isEmpty);
      expect(saved.trips.last.mood, isNull);
      expect(saved.trips.last.coverPhotoId, isNull);
    });

    test('기분은 정해진 값만 허용하고 일기·기분·방문을 비워도 표지는 보존한다', () async {
      await record();
      for (final mood in ['happy', 'calm', 'excited', 'tired', 'wistful']) {
        await repository.saveJournal(tripId: day, journal: _entry, mood: mood);
        expect((await read()).trips.first.mood, mood);
      }
      await expectLater(
        repository.saveJournal(tripId: day, journal: '덮어쓰기', mood: 'unknown'),
        throwsArgumentError,
      );
      expect((await read()).trips.first.journal, _entry);
      await repository.saveJournal(tripId: day, journal: '', mood: null);
      await repository.setVisited(tripId: day, placeId: place, visited: false);
      final empty = (await read()).trips.first;
      expect(empty.journal, isEmpty);
      expect(empty.mood, isNull);
      expect(empty.places.single.visited, isFalse);
      expect(empty.coverPhotoId, _cover);
      expect(empty.places.single.memo, '식사 예약');
    });

    test('다른 여행·일차의 사진과 장소, 미확정 사진은 기존 기록을 덮어쓰지 못한다', () async {
      final otherTravel = await repository.createTravel(
        travelName: '다른 여행',
        destination: _busan,
        dayCount: 1,
      );
      final otherDay = (await repository.getTravel(
        otherTravel,
      ))!.trips.single.id;
      await _photo(db, otherDay, 'other-trip');
      await _photo(db, nextDay, 'next-day');
      await _photo(db, day, 'draft', draft: true);
      await record();
      for (final id in ['other-trip', 'next-day', 'draft', 'missing']) {
        await expectLater(
          repository.setDayCover(tripId: day, photoId: id),
          throwsStateError,
        );
      }
      for (final id in [otherDay, nextDay]) {
        await expectLater(
          repository.setVisited(tripId: id, placeId: place, visited: false),
          throwsStateError,
        );
      }
      await expectLater(
        repository.setDayCover(tripId: -1, photoId: null),
        throwsStateError,
      );
      await expectLater(
        repository.saveJournal(tripId: -1, journal: '', mood: null),
        throwsStateError,
      );
      final original = (await read()).trips.first;
      expect(original.coverPhotoId, _cover);
      expect(original.places.single.visited, isTrue);
      expect(
        (await repository.getTravel(otherTravel))!.trips.single.coverPhotoId,
        isNull,
      );
    });

    test('표지 해제는 원본을 남기며 선택한 사진을 지우면 표지만 해제된다', () async {
      await record();
      await repository.setDayCover(tripId: day, photoId: null);
      expect((await read()).trips.first.coverPhotoId, isNull);
      expect((await repository.photos.photos(day)).single.id, _cover);
      await repository.setDayCover(tripId: day, photoId: _cover);
      await _photo(db, day, 'unused');
      await db.delete('photo', where: 'id = ?', whereArgs: ['unused']);
      expect((await read()).trips.first.coverPhotoId, _cover);
      await db.delete('photo', where: 'id = ?', whereArgs: [_cover]);
      final saved = await read();
      expect(saved.trips.first.coverPhotoId, isNull);
      expect(saved.trips.first.journal, _entry);
      expect(saved.modifiedAt, DateTime.fromMillisecondsSinceEpoch(1000));
    });

    test('v2 백업으로 일기·기분·방문은 복원하고 사진과 표지 ID는 양방향으로 제외한다', () async {
      await record();
      await repository.saveJournal(
        tripId: nextDay,
        journal: '장소 없는 날',
        mood: null,
      );
      final encoded = jsonEncode(await repository.exportBackup());
      for (final field in ['coverPhotoId', _cover, 'personal/', 'file_path']) {
        expect(encoded, isNot(contains(field)));
      }
      final backup = jsonDecode(encoded) as Map<String, dynamic>;
      expect(backup['version'], 2);
      final first = backup['travels'][0]['trips'][0] as Map<String, dynamic>;
      expect(first['places'][0]['visited'], true);
      first['coverPhotoId'] = _cover;
      expect(repository.previewBackup(backup).travelCount, 1);
      expect(await repository.importBackup(backup), 1);
      final copy = (await repository.getTravels()).firstWhere(
        (travel) => travel.id != travelId,
      );
      final restored = copy.trips.first;
      expect(restored.journal, _entry);
      expect(restored.mood, 'wistful');
      expect(restored.places.single.visited, isTrue);
      expect(restored.coverPhotoId, isNull);
      expect(await repository.photos.photos(restored.id), isEmpty);
      expect(copy.trips.last.journal, '장소 없는 날');
      expect(copy.modifiedAt, (await read()).modifiedAt);
    });

    test('기본값은 생략하며 기록 필드가 없는 이전 v2 백업도 읽는다', () async {
      final backup = await repository.exportBackup();
      final encoded = jsonEncode(backup);
      for (final field in ['journal', 'mood', 'visited']) {
        expect(encoded, isNot(contains('"$field"')));
      }
      await repository.importBackup(backup);
      final copy = (await repository.getTravels()).firstWhere(
        (travel) => travel.id != travelId,
      );
      expect(copy.trips.first.journal, isEmpty);
      expect(copy.trips.first.mood, isNull);
      expect(copy.trips.first.places.single.visited, isFalse);
    });

    test('형식이 틀린 일기·기분·방문은 미리보기와 가져오기가 모두 거절한다', () async {
      for (final (field, bad) in [
        ('journal', 42),
        ('mood', 'unknown'),
        ('visited', 'true'),
      ]) {
        final backup = await repository.exportBackup();
        final trip = backup['travels'][0]['trips'][0] as Map<String, dynamic>;
        final target = field == 'visited' ? trip['places'][0] : trip;
        target[field] = bad;
        expect(() => repository.previewBackup(backup), throwsFormatException);
        await expectLater(
          repository.importBackup(backup),
          throwsFormatException,
        );
      }
      expect(await repository.getTravels(), hasLength(1));
    });
  });
}
