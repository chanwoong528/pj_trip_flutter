import 'dart:convert';
import 'dart:ui';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/course_reader.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:pj_trip/services/service_navigation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../tool/create_demo_backup.dart' show createDemoBackup;

const _busan = PlaceCandidate(
  title: '부산',
  address: '',
  lat: 35.1798,
  lng: 129.0750,
);
const _paris = PlaceCandidate(title: 'Paris', address: '', lat: 48.8, lng: 2.3);
const _received = '''주말 바다 (부산)
일정 수정 2026. 12. 12. 9:07

[2일차 (12. 14.)]
1. 09:30 해운대 https://place.map.kakao.com/1234
   비공개 예약 번호 77
   2. 내 메모
2. 바다
https://map.kakao.com/link/to/98765
3. 시장

[4일차 (12. 16.)]
1. 13:30 점심

트립 스케줄러 https://example.com/app''';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Database db;
  late TravelRepository repo;
  setUpAll(() async => initializeDateFormatting('ko'));
  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: AppDatabase.openOptions,
    );
    addTearDown(db.close);
    repo = TravelRepository(db);
  });

  test('앱에서 만든 여섯 여행의 한·영 미리보기와 장소별 두 링크 형식이 왕복된다', () async {
    final zip = ZipDecoder().decodeBytes(
      createDemoBackup(DateTime(2026, 12, 16)),
    );
    await repo.importBackup(
      jsonDecode(utf8.decode(zip.findFile('backup.json')!.content)),
    );
    final original = await repo.getTravels();
    expect(original.length, 6);
    var checked = 0;
    for (final code in ['ko', 'en']) {
      final l = await AppLocalizations.delegate.load(Locale(code));
      for (final travel in original) {
        for (final directions in [false, true]) {
          final post = buildItineraryText(
            travel: travel,
            dayLabel: l.dayLabel,
            placeLabel: l.placeLabel,
            localeName: l.localeName,
            modifiedAtLabel: l.shareModifiedAt,
            includeMemo: true,
            useDirections: directions,
          );
          final parsed = readSharedCourse(post);
          expect(parsed.city, travel.placeName);
          expect(parsed.title, travel.travelName);
          expect(parsed.days.length, travel.trips.length);
          for (final (i, day) in parsed.days.indexed) {
            final input = travel.trips[i];
            expect(day.number, input.tripOrder);
            expect(day.stops.length, input.places.length);
            for (final (j, stop) in day.stops.indexed) {
              final p = input.places[j];
              expect(stop.name, p.userGivenName);
              expect(stop.time, p.visitTime);
              expect(stop.place.pin, p.pin);
              expect(stop.place.pinSource, PinSource.sharedPin);
              checked++;
            }
          }
        }
      }
    }
    expect(checked, 58 * 4);
  });

  test('공유받은 일정은 독립된 사본이며 일차 간격을 보존하고 메모와 날짜는 빼고 저장한다', () async {
    final draft = readSharedCourse(_received.replaceAll('\n', '\r\n'));
    expect(draft.stops.map((p) => p.name), ['해운대', '바다', '시장', '점심']);
    expect(draft.stops.map((p) => p.place.providerPlaceId), [
      '1234',
      '98765',
      null,
      null,
    ]);
    final id = await repo.createFromCourse(
      travelName: '내 바다',
      destination: _busan,
      course: draft,
    );
    final saved = (await repo.getTravel(id))!;
    expect(saved.startDate, isNull);
    expect(saved.trips.length, 3);
    expect(saved.trips[1].places, isEmpty);
    expect(saved.trips.first.places.first.visitTime, '09:30');
    expect(saved.trips.last.places.single.visitTime, '13:30');
    expect(
      saved.trips
          .expand((d) => d.places)
          .every((p) => p.memo.isEmpty && !p.visited && !p.timeLocked),
      true,
    );
    final one = await repo.createFromCourse(
      travelName: '하나',
      destination: _busan,
      course: draft.withDays([draft.days.last]),
    );
    expect((await repo.getTravel(one))!.trips.single.tripOrder, 1);
    expect((await repo.getTravel(id))!.trips.length, 3);
  });

  test('구글 장소 ID와 핀은 구분하고 출처가 다르면 이름으로만 남긴다', () {
    final list = readSharedCourse(
      '''London

[Day 2 (5/9)]
1. One https://www.google.com/maps/search/?api=1&query=One&query_place_id=ChIJ_test-33
2. Bus
https://www.google.com/maps/dir/?api=1&destination=Bus&destination_place_id=ABC-xyz
3. Park https://www.google.com/maps/search/?api=1&query=51.51%2C-0.12
4. One https://www.google.com.evil.example/maps/search/?api=1&query=One&query_place_id=123''',
    );
    final stops = list.stops.toList();
    expect(stops[0].place.providerPlaceId, 'ChIJ_test-33');
    expect(stops[1].place.providerPlaceId, 'ABC-xyz');
    expect(stops[2].place.pin?.lat, 51.51);
    expect(stops[3].place.provider, PlaceProvider.unlinked);
    expect(list.compatibleWith(true), false);
    expect(list.compatibleWith(false), true);
  });

  test('쉼표나 기호가 있는 한글 이름의 카카오 핀은 길찾기와 장소 보기 모두 보존한다', () {
    for (final name in ['카페, 본점', 'A/B + 1, 2층', '강남역 8번 출구 & 산책길 🏝️']) {
      for (final make in [buildDirectionsUri, buildPinViewUri]) {
        final url = make(name: name, lat: 35.1, lng: 129.2);
        final stop = readSharedCourse('부산\n[1일차]\n1. $name\n$url').stops.single;
        expect(stop.name, name);
        expect(stop.place.pin?.lat, 35.1);
        expect(stop.place.pin?.lng, 129.2);
      }
    }
  });
  test('잘못된 링크·다른 지점·추가 매개변수는 이름만 저장', () {
    for (final url in [
      'https://place.map.kakao.com/123?next=123',
      'https://map.kakao.com/link/to/NaN,91.0,90.0',
      'http://place.map.kakao.com/12',
      'https://place.map.kakao.com@evil.example/12',
      'https://map.kakao.com/link/to/Another,35.11,129.0',
      'https://www.google.com/maps/search/?api=1&query=One&query_place_id=A%2FB',
      'https://map.kakao.com/link/to/%FF',
      'https://map.kakao.com/link/to/15:00',
    ]) {
      final entry = readSharedCourse('A\n[1일차]\n1. One $url').stops.single;
      expect(entry.name, 'One');
      expect(entry.linked, false, reason: url);
    }
  });

  test('날짜·시각 형식의 경계와 원문 보존', () {
    final places = readPlaceList(
      '• 12:00 점심\n14:00 카페 2호점\n24시 국밥\n24:00 역\n1. 전망대',
    ).stops.toList();
    expect(places.map((p) => p.name), [
      '점심',
      '카페 2호점',
      '24시 국밥',
      '24:00 역',
      '전망대',
    ]);
    expect(places.map((p) => p.time), ['12:00', '14:00', null, null, null]);
    expect(places.every((p) => !p.linked), true);
    expect(() => readPlaceList(_received), throwsA(CourseInputError.namesOnly));
    for (final raw in [
      '',
      '카페\n[1일차]',
      'A\n[1일차]\n2. B',
      'A\n[1일차]\n[2일차]\n1. B',
      'A\n[1일차]\n1. B\n[1일차]\n1. C',
      'A\n[31일차]\n1. B',
      'A\n[1일차]\n1. B\n누락된 글',
    ]) {
      expect(
        () => readSharedCourse(raw),
        throwsA(anyOf(CourseInputError.format, isA<CourseLineError>())),
      );
    }
    expect(() => readPlaceList('무' * 181), throwsA(CourseInputError.tooLong));
    expect(
      () => readPlaceList('이름\n' * 201),
      throwsA(CourseInputError.tooMany),
    );
  });

  test('메신저에서 복사한 지도 글과 단축 링크는 원문과 주소를 저장하지 않는다', () {
    final draft = readPlaceList('''[카카오맵] 9:30 해운대역
부산 해운대구 도로명 123
https://place.map.kakao.com/123

• 11:00 바다 https://kko.kakao.com/private
[Google Maps]
Beach
https://maps.app.goo.gl/private
4. Cafe https://www.google.com/maps/search/?api=1&query=Cafe&query_place_id=ChIJ_123
산책''');
    expect(draft.stops.map((p) => p.name), [
      '해운대역',
      '바다',
      'Beach',
      'Cafe',
      '산책',
    ]);
    expect(draft.stops.map((p) => p.time), [
      '09:30',
      '11:00',
      null,
      null,
      null,
    ]);
    expect(draft.stops.map((p) => p.place.providerPlaceId), [
      '123',
      null,
      null,
      'ChIJ_123',
      null,
    ]);
    expect(draft.stops.every((p) => p.place.userQuery == null), isTrue);
    for (final s in [
      'https://maps.app.goo.gl/x',
      '역 https://place.map.kakao.com.evil.test/8',
      '숙소 https://evil.com/one',
      '[민수] [오후 1:25] 비공개 메시지',
      '해변 https://kko.kakao.com/share 카톡',
      '[카카오맵]\nhttps://map.kakao.com/link/to/9',
    ]) {
      expect(() => readPlaceList(s), throwsA(isA<CourseLineError>()));
    }
    expect(pastedMapPosition('35.1587, 129.1604', '호텔')!.pin!.lat, 35.1587);
    expect(pastedMapPosition('125.2, 129', '호텔'), isNull);
    expect(
      pastedMapPosition(
        'https://map.kakao.com/link/to/9',
        '호텔',
      )!.providerPlaceId,
      '9',
    );
    expect(pastedMapPosition('https://kko.kakao.com/short', '호텔'), isNull);
  });

  test('지도 태그 뒤의 다른 장소를 주소라고 보고 누락하거나 엉뚱한 링크를 달지 않는다', () {
    for (final value in ['카페', '10:00 기차', '커피 2호점']) {
      expect(
        () =>
            readPlaceList('[카카오맵] 역\n$value\nhttps://place.map.kakao.com/123'),
        throwsA(isA<CourseLineError>().having((e) => e.line, 'line', 2)),
      );
    }
    expect(
      readPlaceList(
        '[카카오맵] 역\n부산 해운대구 해운대로 620\nhttps://place.map.kakao.com/123',
      ).stops.single.place.providerPlaceId,
      '123',
    );
  });

  test('메신저에서 더 쓴 말이 있으면 원문과 같은 줄 번호를 표시한다', () {
    for (final text in [
      _received,
      'Busan\n\n[Day 1]\n1. Beach\nTrip Scheduler · copy to import',
    ]) {
      final raw = '\n\n$text\n내일 봐';
      expect(
        () => readSharedCourse(raw.replaceAll('\n', '\r\n')),
        throwsA(
          isA<CourseLineError>().having(
            (e) => e.line,
            'line',
            raw.split('\n').length,
          ),
        ),
      );
    }
    expect(
      () => readSharedCourse('Trip\n[Day 1]\n1. “  ”'),
      throwsA(CourseInputError.format),
    );
  });

  test('시간처럼 보이는 장소 이름·따옴표·줄바꿈 메모·공유 핀을 재공유하고 백업 복원', () async {
    final id = await repo.createFromCourse(
      travelName: '부산',
      destination: _busan,
      course: readSharedCourse(
        '부산\n[1일차]\n1. “14:00 카페” https://map.kakao.com/link/to/123\n2. ““Blue””\n3. 바다 https://map.kakao.com/link/to/%EB%B0%94%EB%8B%A4,35.1,129.0',
      ),
    );
    final original = (await repo.getTravel(id))!;
    final one = original.trips.first.places.first;
    await repo.updatePlaceDetail(
      one.id,
      memo: '개인 메모\r\n4. 다음 집\n[3일차]',
      visitTime: null,
      userLabel: one.userLabel,
    );
    await repo.importBackup(await repo.exportBackup());
    final copy = (await repo.getTravels()).singleWhere((t) => t.id != id);
    expect(copy.trips.first.places.last.pinSource, PinSource.sharedPin);
    final l = await AppLocalizations.delegate.load(const Locale('ko'));
    final written = buildItineraryText(
      travel: copy,
      dayLabel: l.dayLabel,
      placeLabel: l.placeLabel,
      localeName: l.localeName,
      useDirections: true,
      includeMemo: true,
    );
    final stops = readSharedCourse(written).stops;
    expect(stops.map((s) => s.name), ['14:00 카페', '“Blue”', '바다']);
    expect(stops.first.time, isNull);
    expect(stops.first.place.providerPlaceId, '123');
    expect(stops.last.place.pin, original.trips.first.places.last.pin);
  });

  test('여행을 복제할 때 표시용 장소 번호나 검색어를 사용자가 지은 이름으로 저장하지 않는다', () async {
    final id = await repo.createTravel(
      travelName: '부산',
      destination: _busan,
      dayCount: 1,
    );
    final day = (await repo.getTravel(id))!.trips.single.id;
    await repo.addPlaceReturningId(
      day,
      NewPlace.manualPin(lat: 35.15, lng: 129.0),
    );
    await repo.addPlaceReturningId(
      day,
      NewPlace.fromCandidate(
        const PlaceCandidate(
          title: 'API 응답',
          address: '주소',
          lat: 35.15,
          lng: 129.0,
          userQuery: '내 검색어',
          provider: PlaceProvider.kakao,
          providerPlaceId: '123',
        ),
      ),
    );
    final original = (await repo.getTravel(id))!;
    final course = TravelCourse.fromTravel(
      original,
      original.trips,
      (n) => '장소 $n',
    );
    expect(course.stops.map((s) => s.name), ['장소 1', '내 검색어']);
    final copyId = await repo.createFromCourse(
      travelName: '사본',
      destination: _busan,
      course: course,
    );
    final copy = (await repo.getTravel(copyId))!;
    expect(unnamedPlacesOf(copy), hasLength(2));
    expect(copy.trips.single.places.first.userGivenName, isNull);
    expect(copy.trips.single.places.last.userQuery, '내 검색어');
  });

  test('잘못된 지역·다른 여행의 일차·일괄 INSERT 실패는 부분 저장하지 않는다', () async {
    final course = readSharedCourse(_received);
    await expectLater(
      () => repo.createFromCourse(
        travelName: 'X',
        destination: _paris,
        course: course,
      ),
      throwsArgumentError,
    );
    expect(await repo.getTravels(), isEmpty);
    final id = await repo.createTravel(
      travelName: '부산',
      destination: _busan,
      dayCount: 1,
    );
    final day = (await repo.getTravel(id))!.trips.first.id;
    Future<void> append(int travelId) => repo.appendCourseDay(
      travelId: travelId,
      tripId: day,
      day: course.days.first,
    );
    await expectLater(append(id + 1), throwsStateError);
    await db.execute(
      "CREATE TRIGGER stop_insert BEFORE INSERT ON place WHEN NEW.userLabel='바다' BEGIN SELECT RAISE(ABORT,'test'); END",
    );
    await expectLater(append(id), throwsA(isA<DatabaseException>()));
    await expectLater(
      repo.createFromCourse(
        travelName: 'X',
        destination: _busan,
        course: course,
      ),
      throwsA(isA<DatabaseException>()),
    );
    expect((await repo.getTravels()).single.trips.first.places, isEmpty);
    final names = readPlaceList('바닷가\n시장').days.single;
    for (var i = 0; i < 2; i++) {
      await repo.appendCourseDay(travelId: id, tripId: day, day: names);
    }
    expect(
      (await repo.getTravel(id))!.trips.first.places.map((p) => p.placeOrder),
      [0, 1, 2, 3],
    );
  });

  test('내 일정을 복사해도 원본의 개인 기록은 옮기지 않는다', () async {
    final id = await repo.createFromCourse(
      travelName: '부산',
      destination: _busan,
      course: readSharedCourse(_received),
    );
    final day = (await repo.getTravel(id))!.trips.first;
    await repo.setVisited(
      tripId: day.id,
      placeId: day.places.first.id,
      visited: true,
    );
    await repo.saveJournal(tripId: day.id, journal: '개인 일기', mood: 'calm');
    final source = (await repo.getTravel(id))!;
    final course = TravelCourse.fromTravel(source, [
      source.trips.first,
    ], (n) => '$n');
    final copy = await repo.createFromCourse(
      travelName: '또 부산',
      destination: _busan,
      course: course,
    );
    final saved = (await repo.getTravel(copy))!.trips.single;
    expect(saved.journal, isEmpty);
    expect(saved.mood, isNull);
    expect(saved.places.first.visited, false);
    expect(saved.places.first.providerPlaceId, '1234');
    expect((await repo.getTravel(id))!.trips.first.journal, '개인 일기');
  });
}
