import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/photo_repository.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/services/photo_backup.dart';
import 'package:pj_trip/services/service_backup.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../tool/create_demo_backup.dart' show createDemoBackup;

const _busan = PlaceCandidate(
  title: '부산',
  address: '대한민국',
  lat: 35.18,
  lng: 129.08,
);
const _createdAt = '2026-04-19T10:11:12.000Z';

/// Archive.add가 같은 이름의 파일을 덮어쓰므로 인코더에 직접 추가한다.
Uint8List _zip(List<(String, List<int>)> entries, {bool compress = false}) {
  final output = OutputMemoryStream();
  final encoder = ZipEncoder()..startEncode(output);
  for (final (name, bytes) in entries) {
    final file = ArchiveFile.bytes(name, bytes);
    if (!compress) file.compression = CompressionType.none;
    encoder.add(file);
  }
  encoder.endEncode();
  return output.getBytes();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Database db;
  late Directory app;
  late File zip;
  late TravelRepository repository;
  late PhotoBackup service;
  late int travelId, day, tomorrow;
  late Uint8List firstImage, secondImage;

  setUpAll(() async {
    sqfliteFfiInit();
    firstImage = await File('assets/images/london.jpg').readAsBytes();
    secondImage = await File('assets/images/danang.jpg').readAsBytes();
  });
  setUp(() async {
    final sandbox = await Directory.systemTemp.createTemp('trip_photo_test_');
    addTearDown(() => sandbox.delete(recursive: true));
    app = await Directory('${sandbox.path}/app').create();
    zip = File('${sandbox.path}/personal.zip');
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: AppDatabase.openOptions,
    );
    addTearDown(db.close);
    repository = TravelRepository(
      db,
      photos: PhotoRepository(db, directory: () async => app),
    );
    service = PhotoBackup(repository);
    travelId = await repository.createTravel(
      travelName: '봄바다',
      destination: _busan,
      dayCount: 2,
    );
    final trips = (await repository.getTravel(travelId))!.trips;
    day = trips.first.id;
    tomorrow = trips.last.id;
    final place = await repository.addPlaceReturningId(
      day,
      NewPlace.nameOnly('산책'),
    );
    await repository.setVisited(tripId: day, placeId: place, visited: true);
    await repository.saveJournal(
      tripId: tomorrow,
      journal: '바람이 불었다.',
      mood: 'calm',
    );
  });

  Future<void> addPhoto(
    int tripId,
    String id,
    int order,
    Uint8List image,
  ) async {
    final path = 'photos/$id.jpg';
    final file = await repository.photos.file(path);
    await file.create(recursive: true);
    await file.writeAsBytes(image);
    await db.insert('photo', {
      'id': id,
      'trip_id': tripId,
      'file_path': path,
      'sort_order': order,
      'created_at': _createdAt,
    });
  }

  Future<void> seed() async {
    await addPhoto(day, 'original-cover', 20, secondImage);
    await addPhoto(day, 'original-start', 10, firstImage);
    await addPhoto(tomorrow, 'original-next', 1, secondImage);
    await repository.setDayCover(tripId: day, photoId: 'original-cover');
    await db.insert('photo_draft', {
      'id': 'private-draft',
      'trip_id': day,
      'file_path': 'photos/pending/private-draft.jpg',
      'source': 'camera',
      'gallery_state': 'failed',
      'sort_order': 1,
      'created_at': _createdAt,
    });
  }

  Future<Map<String, Object>> snapshot() async => {
    for (final table in ['travel', 'trip', 'place', 'photo', 'photo_draft'])
      table: await db.query(table, orderBy: 'id'),
    'files': {
      for (final entry in await app.list(recursive: true).toList())
        if (entry is File) entry.path: getCrc32(await entry.readAsBytes()),
    },
  };

  Future<Map<String, dynamic>> manifest() async {
    final data = (await repository.exportWithPhotos()).backup;
    data['photoBackupVersion'] = 1;
    return data;
  }

  test('인수인계용 예시 ZIP을 앱의 가져오기로 읽으면 여행 6개와 대표 사진 2장이 복원된다', () async {
    final today = DateTime(2027, 1, 1);
    await zip.writeAsBytes(createDemoBackup(today));
    final incoming = await ServiceBackup(repository).readBackup(zip);
    expect(incoming.preview.travelCount, 6);
    expect(incoming.preview.photoCount, 2);
    expect(await incoming.restore(), 6);
    final examples = (await repository.getTravels())
        .where((t) => t.id != travelId)
        .toList();
    final days = examples.expand((trip) => trip.trips).toList();
    expect(days, hasLength(15));
    expect(days.expand((d) => d.places), hasLength(58));
    expect(days.where((d) => d.journal.isNotEmpty), hasLength(4));
    expect(days.where((d) => d.coverPhotoId != null), hasLength(2));
    expect(
      examples.singleWhere((t) => t.placeName == '부산').dayIndexOn(today),
      1,
    );
    expect(examples.singleWhere((t) => t.placeName == '파리').startDate, isNull);
  });

  test('개인 ZIP에서만 사진의 장소 연결을 새 ID로 복원한다', () async {
    await seed();
    final original = (await repository.getTravel(travelId))!.trips.first;
    final stop = await repository.addPlaceReturningId(
      day,
      NewPlace.nameOnly('조용한 해변'),
    );
    final photo = (await repository.photos.photos(day)).last;
    await repository.photos.label(photo, stop);
    expect(
      jsonEncode(await repository.exportBackup()),
      isNot(contains('photoPlaces')),
    );
    await service.write(zip);
    final incoming = await ServiceBackup(repository).readBackup(zip);
    expect(await incoming.restore(), 1);
    final copied = (await repository.getTravels())
        .singleWhere((t) => t.id != travelId)
        .trips
        .first;
    expect(copied.id, isNot(original.id));
    final photos = await repository.photos.photos(copied.id);
    expect(photos.first.placeId, isNull);
    expect(photos.last.placeId, copied.places.last.id);
    expect(photos.last.placeId, isNot(stop));
    expect(copied.places.last.visited, isFalse);
  });

  test('서로 다른 여행과 일차에 확정 사진만 복원하고 새 ID로 원래 순서와 대표 사진을 연결한다', () async {
    await seed();
    final other = await repository.createTravel(
      travelName: '다른 여행',
      destination: _busan,
      dayCount: 1,
    );
    final otherDay = (await repository.getTravel(other))!.trips.single.id;
    await addPhoto(otherDay, 'original-other', 2, firstImage);
    final before = await snapshot();
    await service.write(zip);
    final archive = ZipDecoder().decodeBytes(
      await zip.readAsBytes(),
      verify: true,
    );
    expect(archive.files.map((f) => f.name), [
      'backup.json',
      'photos/00001.jpg',
      'photos/00002.jpg',
      'photos/00003.jpg',
      'photos/00004.jpg',
    ]);
    expect(
      archive.files.every((f) => f.compression == CompressionType.none),
      isTrue,
    );
    final text = utf8.decode(archive.files.first.content);
    for (final private in [
      'original-',
      'private-draft',
      'file_path',
      'coverPhotoId',
      app.path,
    ]) {
      expect(text, isNot(contains(private)));
    }
    // 기존 JSON 가져오기에서도 일정 본문을 그대로 읽을 수 있다.
    final json = jsonDecode(text) as Map<String, dynamic>;
    expect(repository.previewBackup(json).travelCount, 2);
    expect(repository.previewBackup(json).photoCount, 0);
    expect(
      jsonEncode(await repository.exportBackup()),
      isNot(contains('"photos"')),
    );

    final selection = await ServiceBackup(repository).readBackup(zip);
    expect(selection.preview.travelCount, 2);
    expect(selection.preview.photoCount, 4);
    expect(await snapshot(), before);
    expect(await selection.restore(), 2);
    final copied = (await repository.getTravels()).where(
      (travel) => travel.id > other,
    );
    final travel = copied.singleWhere((item) => item.travelName == '봄바다');
    final restored = await repository.photos.photos(travel.trips.first.id);
    expect(restored, hasLength(2));
    expect(travel.trips.first.coverPhotoId, restored.last.id);
    expect(travel.trips.first.places.single.visited, isTrue);
    expect(travel.trips.last.journal, '바람이 불었다.');
    expect(travel.trips.last.mood, 'calm');
    expect(travel.trips.last.coverPhotoId, isNull);
    final last = (await repository.photos.photos(travel.trips.last.id)).single;
    final second = copied.singleWhere((item) => item.travelName == '다른 여행');
    final fourth = (await repository.photos.photos(
      second.trips.single.id,
    )).single;
    final all = [...restored, last, fourth];
    expect(all.map((photo) => photo.id).toSet(), hasLength(4));
    for (final (index, photo) in all.indexed) {
      expect(photo.id, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(photo.filePath, 'photos/${photo.id}.jpg');
      expect(photo.createdAt, _createdAt);
      final file = await repository.photos.file(photo.filePath);
      final expected = index == 0 || index == 3 ? firstImage : secondImage;
      expect(getCrc32(await file.readAsBytes()), getCrc32(expected));
    }
    expect(await db.query('photo_draft'), hasLength(1));
    expect(await db.query('photo'), hasLength(8));
    expect(
      (await repository.getTravel(travelId))!.trips.first.coverPhotoId,
      'original-cover',
    );
  });

  test('사진이 없으면 JSON만 든 ZIP으로 복원하고 내보내기 대상은 덮어쓰지 않는다', () async {
    await service.write(zip);
    final data = await zip.readAsBytes();
    expect((await service.preview(zip)).photoCount, 0);
    await expectLater(service.write(zip), throwsA(isA<FileSystemException>()));
    expect(await zip.readAsBytes(), data);
    expect(await service.restore(zip), 1);
    expect(await db.query('photo'), isEmpty);
  });

  test('확정 사진이 손상되면 불완전한 ZIP을 남기지 않고 기존 파일을 보존한다', () async {
    await addPhoto(day, 'good', 0, firstImage);
    await addPhoto(
      day,
      'broken',
      1,
      Uint8List.fromList([255, 216, 1, 2, 255, 217]),
    );
    final before = await snapshot();
    await expectLater(
      service.write(zip),
      throwsA(
        isA<UnreadableBackupPhoto>()
            .having((error) => error.tripId, 'tripId', day)
            .having((error) => error.day, 'day', 1)
            .having((error) => error.number, 'number', 2),
      ),
    );
    expect(await zip.exists(), isFalse);
    expect(await snapshot(), before);
  });

  test('경로·중복·링크·암호화·압축 방식·개수·크기 오류를 미리보기와 복원 모두 거절한다', () async {
    final before = await snapshot();
    final body = ('backup.json', utf8.encode(jsonEncode(await manifest())));
    final valid = _zip([body]);
    final wrongLocal = Uint8List.fromList(valid)..[30] = 0x2f;
    final tooMany = Uint8List.fromList(valid);
    final footer = ByteData.sublistView(tooMany, tooMany.length - 22);
    footer.setUint16(8, 5002, Endian.little);
    footer.setUint16(10, 5002, Endian.little);
    final tooLarge = Uint8List.fromList(valid);
    final data = ByteData.sublistView(tooLarge);
    final central = data.getUint32(tooLarge.length - 6, Endian.little);
    final symbolicLink = Uint8List.fromList(valid);
    ByteData.sublistView(
      symbolicLink,
    ).setUint32(central + 38, 0xa1ff0000, Endian.little);
    final encrypted = Uint8List.fromList(valid);
    encrypted[6] |= 1;
    encrypted[central + 8] |= 1;
    data.setUint32(central + 20, 8 * 1024 * 1024 + 1, Endian.little);
    data.setUint32(central + 24, 8 * 1024 * 1024 + 1, Endian.little);
    for (final bytes in [
      _zip([body, body]),
      _zip([('../outside', body.$2)]),
      _zip([body, ('photos/00001.jpg', firstImage)]),
      _zip([body], compress: true),
      valid.sublist(0, valid.length - 1),
      wrongLocal,
      symbolicLink,
      encrypted,
      tooMany,
      tooLarge,
    ]) {
      await zip.writeAsBytes(bytes);
      await expectLater(service.preview(zip), throwsFormatException);
      await expectLater(service.restore(zip), throwsFormatException);
    }
    expect(await snapshot(), before);
    expect(await File('${zip.parent.path}/outside').exists(), isFalse);
  });

  test('정상 미리보기 뒤 사진 데이터가 바뀌면 CRC로 거절하고 생성 중이던 사진만 지운다', () async {
    await seed();
    await service.write(zip);
    final before = await snapshot();
    expect((await service.preview(zip)).photoCount, 3);
    final bytes = await zip.readAsBytes();
    final directory = ByteData.sublistView(
      bytes,
    ).getUint32(bytes.length - 6, Endian.little);
    bytes[directory - 7] ^= 1;
    await zip.writeAsBytes(bytes);
    await expectLater(service.restore(zip), throwsFormatException);
    expect(await snapshot(), before);
  });

  test('올바른 CRC로 포장했어도 가짜 JPEG, 원본 경로, 중복 표지를 허용하지 않는다', () async {
    await seed();
    final before = await snapshot();
    for (final bad in [
      'jpeg',
      'path',
      'cover',
      'missing',
      'stale',
      'duplicate',
    ]) {
      final json = await manifest();
      final photos = json['travels'][0]['trips'][0]['photos'] as List;
      if (bad == 'stale' || bad == 'duplicate') {
        json['travels'][0]['trips'][0]['photoPlaces'] = [
          {'photo': 0, 'place': bad == 'stale' ? 1 : 0},
          if (bad == 'duplicate') {'photo': 0, 'place': 0},
        ];
      }
      if (bad == 'cover') photos.first['cover'] = true;
      if (bad == 'path') photos.first['file_path'] = '../other.jpg';
      await zip.writeAsBytes(
        _zip([
          ('backup.json', utf8.encode(jsonEncode(json))),
          ('photos/00001.jpg', firstImage),
          ('photos/00002.jpg', secondImage),
          if (bad != 'missing')
            (
              'photos/00003.jpg',
              bad == 'jpeg' ? [255, 216, 7, 255, 217] : firstImage,
            ),
        ]),
      );
      await expectLater(service.preview(zip), throwsFormatException);
      await expectLater(service.restore(zip), throwsFormatException);
      expect(await snapshot(), before);
    }
  });

  test('사진 등록 중 DB 오류가 나면 추가 여행과 사진을 모두 되돌리고 원본과 ZIP은 유지한다', () async {
    await seed();
    await service.write(zip);
    final before = await snapshot();
    final crc = getCrc32(await zip.readAsBytes());
    await db.execute('''
      CREATE TEMP TRIGGER reject_photo BEFORE INSERT ON photo
      WHEN NEW.sort_order = 1 BEGIN SELECT RAISE(ABORT, 'write failed'); END
    ''');
    await expectLater(service.restore(zip), throwsA(isA<DatabaseException>()));
    expect(await snapshot(), before);
    expect(getCrc32(await zip.readAsBytes()), crc);
  });
}
