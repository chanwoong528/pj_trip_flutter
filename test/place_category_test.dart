import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/components/ui/bot_sheet_place_detail.dart';
import 'package:pj_trip/components/ui/list/list_places.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_category.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _busan = PlaceCandidate(
  title: '부산',
  address: '대한민국',
  lat: 35.1796,
  lng: 129.0756,
);

/// 카카오 키워드 검색 응답 한 건(분류 포함).
Map<String, dynamic> _kakaoJson({
  required String id,
  required String name,
  required String groupCode,
  required String categoryName,
}) => {
  'id': id,
  'place_name': name,
  'address_name': '부산 해운대구',
  'road_address_name': '',
  'x': '129.16',
  'y': '35.16',
  'category_group_code': groupCode,
  'category_name': categoryName,
};

const _trips = [
  ModelTrip(id: 10, travelId: 1, tripName: 'Day 1', tripOrder: 1),
];

PlaceView _kakaoView({
  required int id,
  required String title,
  PlaceCategory? liveCategory,
  PlaceCategory? userCategory,
  String? visitTime,
}) {
  return PlaceView(
    place: ModelPlace(
      id: id,
      tripId: 10,
      placeOrder: id,
      provider: PlaceProvider.kakao,
      providerPlaceId: 'k-$id',
      userQuery: title,
      visitTime: visitTime,
      userCategory: userCategory,
    ),
    order: id,
    resolution: Resolved(
      ResolvedPlace(
        title: title,
        category: liveCategory,
        fetchedAt: DateTime(2026),
      ),
    ),
  );
}

Widget _app(Widget child) {
  return MaterialApp(
    locale: const Locale('ko'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

Future<List<String>> _columnsOf(Database database, String table) async {
  final rows = await database.rawQuery('PRAGMA table_info($table)');
  return rows.map((row) => row['name'] as String).toList();
}

void main() {
  group('categoryFromKakao', () {
    test('group code를 먼저 본다', () {
      expect(categoryFromKakao('FD6', '음식점 > 한식'), PlaceCategory.food);
      expect(categoryFromKakao('CE7', '음식점 > 카페'), PlaceCategory.drink);
      expect(categoryFromKakao('AT4', ''), PlaceCategory.sight);
      expect(categoryFromKakao('CT1', null), PlaceCategory.sight);
      expect(categoryFromKakao('AD5', null), PlaceCategory.stay);
      expect(categoryFromKakao('MT1', null), PlaceCategory.shop);
      expect(categoryFromKakao('CS2', null), PlaceCategory.shop);
      expect(categoryFromKakao('SW8', null), PlaceCategory.move);
      expect(categoryFromKakao('PK6', null), PlaceCategory.move);
      expect(categoryFromKakao('OL7', null), PlaceCategory.move);
    });

    test('group code가 비면 category_name 낱말을 본다(지시서 예시)', () {
      expect(
        categoryFromKakao('', '여행 > 관광,명소 > 해수욕장'),
        PlaceCategory.sight,
        reason: '해운대해수욕장',
      );
      expect(
        categoryFromKakao('', '음식점 > 한식 > 육류,고기'),
        PlaceCategory.food,
        reason: '해운대암소갈비집',
      );
      expect(
        categoryFromKakao(null, '교통,수송 > 기차,철도 > 기차역 > KTX정차역'),
        PlaceCategory.move,
        reason: '부산역',
      );
      expect(
        categoryFromKakao('', '가정,생활 > 시장 > 수산시장'),
        PlaceCategory.shop,
        reason: '자갈치시장',
      );
      expect(
        categoryFromKakao('', '가정,생활 > 백화점 > 신세계백화점'),
        PlaceCategory.shop,
        reason: '신세계백화점 센텀시티점',
      );
    });

    test('카페는 음식점보다, 문화시설("역사관")은 이동보다 먼저 맞춘다', () {
      expect(categoryFromKakao('', '음식점 > 카페 > 커피전문점'), PlaceCategory.drink);
      expect(categoryFromKakao('', '문화,예술 > 문화시설 > 역사관'), PlaceCategory.sight);
      expect(categoryFromKakao('', '여행 > 공원'), PlaceCategory.sight);
      expect(categoryFromKakao('', '여행 > 숙박 > 호텔'), PlaceCategory.stay);
      expect(categoryFromKakao('', '교통,수송 > 공항'), PlaceCategory.move);
    });

    test('맞는 것이 없거나 비면 기타', () {
      expect(categoryFromKakao(null, null), PlaceCategory.etc);
      expect(categoryFromKakao('', ''), PlaceCategory.etc);
      expect(categoryFromKakao('HP8', '의료,건강 > 병원'), PlaceCategory.etc);
    });

    test('카카오 응답 → 후보의 분류(메모리 전용)', () {
      final candidate = PlaceCandidate.fromKakao(
        _kakaoJson(
          id: '1',
          name: '해운대암소갈비집',
          groupCode: 'FD6',
          categoryName: '음식점 > 한식',
        ),
      );
      expect(candidate.category, PlaceCategory.food);
      expect(candidate.withUserQuery('갈비').category, PlaceCategory.food);
    });
  });

  group('PlaceView 분류 우선순위', () {
    test('사용자 분류 → 실시간 카카오 분류 → 기타, 직접 핀은 핀 아이콘', () {
      final live = _kakaoView(
        id: 1,
        title: 'a',
        liveCategory: PlaceCategory.sight,
      );
      expect(live.displayCategory, PlaceCategory.sight);
      expect(live.isCategoryAutomatic, isTrue);

      final picked = _kakaoView(
        id: 1,
        title: 'a',
        liveCategory: PlaceCategory.sight,
        userCategory: PlaceCategory.food,
      );
      expect(picked.displayCategory, PlaceCategory.food);
      expect(picked.isCategoryAutomatic, isFalse);

      expect(_kakaoView(id: 1, title: 'a').displayCategory, PlaceCategory.etc);

      const pin = PlaceView(
        place: ModelPlace(
          id: 2,
          tripId: 10,
          placeOrder: 0,
          provider: PlaceProvider.pin,
        ),
        order: 1,
        resolution: LocalOnly(),
      );
      expect(pin.displayCategory, PlaceCategory.etc);
      expect(pin.showsPinIcon, isTrue);
    });
  });

  group('ListPlaces 분류 배지·방문 시각', () {
    testWidgets('시각이 있으면 보이고, 없으면 "--:--"를 쓰지 않는다', (tester) async {
      await tester.pumpWidget(
        _app(
          ListPlaces(
            places: [
              _kakaoView(
                id: 1,
                title: '해운대암소갈비집',
                liveCategory: PlaceCategory.food,
                visitTime: '10:30',
              ),
              _kakaoView(
                id: 2,
                title: '해운대해수욕장',
                liveCategory: PlaceCategory.sight,
              ),
            ],
            onTapPlace: (_) {},
            onReorder: (_, _) {},
            onSearchPlace: () {},
            onManualPin: () {},
          ),
        ),
      );

      expect(find.text('10:30'), findsOneWidget);
      expect(find.text('--:--'), findsNothing);
      expect(find.byIcon(Icons.restaurant_rounded), findsOneWidget);
      expect(find.byIcon(Icons.photo_camera_rounded), findsOneWidget);
    });

    testWidgets('행은 "분류, 시각, 제목"으로 읽고, 시각이 없으면 시각을 뺀다', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          ListPlaces(
            places: [
              _kakaoView(
                id: 1,
                title: '해운대암소갈비집',
                liveCategory: PlaceCategory.food,
                visitTime: '10:30',
              ),
              _kakaoView(
                id: 2,
                title: '부산역',
                liveCategory: PlaceCategory.move,
                userCategory: PlaceCategory.stay,
                visitTime: '18:00',
              ),
              _kakaoView(
                id: 3,
                title: '해운대해수욕장',
                liveCategory: PlaceCategory.sight,
              ),
            ],
            onTapPlace: (_) {},
            onReorder: (_, _) {},
            onSearchPlace: () {},
            onManualPin: () {},
          ),
        ),
      );

      expect(
        find.bySemanticsLabel(RegExp(r'^먹거리, 10시 30분, 해운대암소갈비집')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^잘 곳, 18시, 부산역')),
        findsOneWidget,
        reason: '사용자 분류가 실시간 분류보다 먼저다',
      );
      expect(find.bySemanticsLabel(RegExp(r'^볼거리, 해운대해수욕장')), findsOneWidget);
      semantics.dispose();
    });
  });

  group('BotSheetPlaceDetail 분류', () {
    Future<List<PlaceCategory?>> openSheet(
      WidgetTester tester,
      PlaceView view,
    ) async {
      final saved = <PlaceCategory?>[];
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                enableDrag: false,
                builder: (context) => BotSheetPlaceDetail(
                  view: view,
                  trips: _trips,
                  tripLabelOf: (trip) => '${trip.tripOrder}일차',
                  onSubmit: (_) async {},
                  onDelete: () async {},
                  onSaveCategory: (category) async => saved.add(category),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return saved;
    }

    testWidgets('자동 분류를 보여 주고, 고르면 바로 저장하며, "자동으로 두기"로 되돌린다', (tester) async {
      final saved = await openSheet(
        tester,
        _kakaoView(id: 1, title: '해운대해수욕장', liveCategory: PlaceCategory.sight),
      );

      expect(find.text('분류'), findsOneWidget);
      expect(find.text('자동 · 볼거리'), findsOneWidget);

      await tester.tap(find.text('자동 · 볼거리'));
      await tester.pumpAndSettle();
      expect(find.text('분류 고르기'), findsOneWidget);
      expect(find.text('자동으로 두기'), findsOneWidget);
      for (final label in ['먹거리', '마실거리', '볼거리', '잘 곳', '살거리', '이동', '기타']) {
        expect(find.widgetWithText(ChoiceChip, label), findsOneWidget);
      }

      await tester.tap(find.widgetWithText(ChoiceChip, '먹거리'));
      await tester.pumpAndSettle();
      expect(saved, [PlaceCategory.food]);
      expect(find.text('분류 고르기'), findsNothing);
      expect(find.text('먹거리'), findsOneWidget);
      // '저장' 버튼과 따로 저장하므로 저장 버튼은 여전히 꺼져 있다.
      final saveButton = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, '저장'),
      );
      expect(saveButton.onPressed, isNull);

      await tester.tap(find.text('먹거리'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('자동으로 두기'));
      await tester.pumpAndSettle();
      expect(saved, [PlaceCategory.food, null]);
      expect(find.text('자동 · 볼거리'), findsOneWidget);
    });

    testWidgets('분류 줄은 지금 분류와 함께 버튼으로 읽힌다', (tester) async {
      final semantics = tester.ensureSemantics();
      await openSheet(
        tester,
        _kakaoView(id: 1, title: 'a', userCategory: PlaceCategory.shop),
      );
      expect(find.bySemanticsLabel(RegExp(r'^분류: 살거리')), findsOneWidget);
      semantics.dispose();
    });
  });

  group('저장·마이그레이션·백업', () {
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

    Future<int> createBusanTripId() async {
      final travelId = await repository.createTravel(
        travelName: '부산 여행',
        destination: _busan,
        dayCount: 1,
      );
      return (await repository.getTravel(travelId))!.trips.single.id;
    }

    test('카카오 분류는 DB에 저장하지 않고, 사용자 분류만 저장한다', () async {
      final tripId = await createBusanTripId();
      final candidate = PlaceCandidate.fromKakao(
        _kakaoJson(
          id: '777',
          name: '해운대암소갈비집',
          groupCode: 'FD6',
          categoryName: '음식점 > 한식 > 육류,고기',
        ),
      ).withUserQuery('암소갈비');
      expect(candidate.category, PlaceCategory.food);

      final placeId = await repository.addPlaceReturningId(
        tripId,
        NewPlace.fromCandidate(candidate),
      );

      final row = (await database.query('place')).single;
      expect(row['userCategory'], isNull);
      for (final apiValue in ['food', 'FD6', '음식점 > 한식 > 육류,고기']) {
        expect(row.values, isNot(contains(apiValue)));
      }

      await repository.updatePlaceCategory(placeId, PlaceCategory.sight);
      expect((await database.query('place')).single['userCategory'], 'sight');
      final place =
          (await repository.getTravels()).single.trips.single.places.single;
      expect(place.userCategory, PlaceCategory.sight);

      await repository.updatePlaceCategory(placeId, null);
      expect((await database.query('place')).single['userCategory'], isNull);
    });

    test('분류 저장은 메모·시각·이름을 건드리지 않고, 상세 저장도 분류를 지우지 않는다', () async {
      final tripId = await createBusanTripId();
      final placeId = await repository.addPlaceReturningId(
        tripId,
        NewPlace.manualPin(lat: 35.16, lng: 129.16, userLabel: '숙소'),
      );
      await repository.updatePlaceCategory(placeId, PlaceCategory.stay);
      await repository.savePlaceEdit(
        placeId,
        memo: '체크인 3시',
        visitTime: '15:00',
        userLabel: '숙소',
        tripId: tripId,
      );

      final place =
          (await repository.getTravels()).single.trips.single.places.single;
      expect(place.userCategory, PlaceCategory.stay);
      expect(place.memo, '체크인 3시');
      expect(place.visitTime, '15:00');
    });

    test('v5 DB를 v6로 올리면 userCategory 열이 생기고 기존 장소는 자동(null)이다', () async {
      final path = 'v5_${DateTime.now().microsecondsSinceEpoch}.db';
      await databaseFactoryFfi.deleteDatabase(path);
      final legacy = await AppDatabase.openWith(databaseFactoryFfi, path);
      final legacyRepository = TravelRepository(legacy);
      final travelId = await legacyRepository.createTravel(
        travelName: '부산 여행',
        destination: _busan,
        dayCount: 1,
      );
      final tripId = (await legacyRepository.getTravel(
        travelId,
      ))!.trips.single.id;
      await legacyRepository.addPlace(
        tripId,
        NewPlace.manualPin(lat: 35.16, lng: 129.16, userLabel: '숙소'),
      );
      // v5 상태를 흉내 낸다: 분류 열이 없고 버전 5.
      await legacy.execute('ALTER TABLE place DROP COLUMN userCategory');
      await legacy.setVersion(5);
      expect(
        await _columnsOf(legacy, 'place'),
        isNot(contains('userCategory')),
      );
      await legacy.close();

      final migrated = await AppDatabase.openWith(databaseFactoryFfi, path);
      addTearDown(() async {
        await migrated.close();
        await databaseFactoryFfi.deleteDatabase(path);
      });

      expect(AppDatabase.schemaVersion, 6);
      expect(await migrated.getVersion(), 6);
      expect(await _columnsOf(migrated, 'place'), contains('userCategory'));
      final place = (await TravelRepository(
        migrated,
      ).getTravels()).single.trips.single.places.single;
      expect(place.userLabel, '숙소');
      expect(place.userCategory, isNull);
    });

    test('백업 왕복: 사용자 분류를 내보내고 가져오며, 필드가 없는 예전 백업은 null', () async {
      final tripId = await createBusanTripId();
      final pickedId = await repository.addPlaceReturningId(
        tripId,
        NewPlace.manualPin(lat: 35.16, lng: 129.16, userLabel: '숙소'),
      );
      await repository.addPlace(
        tripId,
        NewPlace.manualPin(lat: 35.10, lng: 129.03, userLabel: '시장'),
      );
      await repository.updatePlaceCategory(pickedId, PlaceCategory.stay);

      final backup = await repository.exportBackup();
      final places =
          ((backup['travels'] as List).single['trips'] as List).single['places']
              as List;
      expect(places[0]['userCategory'], 'stay');
      expect(places[1]['userCategory'], isNull);

      await repository.importBackup(
        jsonDecode(jsonEncode(backup)) as Map<String, dynamic>,
      );
      final imported =
          (await repository.getTravels()).first.trips.single.places;
      expect(imported.map((place) => place.userCategory), [
        PlaceCategory.stay,
        null,
      ]);

      // 이 필드가 생기기 전 백업(userCategory 키 없음)과 모르는 값은 자동(null)으로 읽는다.
      final legacyBackup =
          jsonDecode(jsonEncode(backup)) as Map<String, dynamic>;
      final legacyPlaces =
          ((legacyBackup['travels'] as List).single['trips'] as List)
                  .single['places']
              as List;
      (legacyPlaces[0] as Map<String, dynamic>).remove('userCategory');
      (legacyPlaces[1] as Map<String, dynamic>)['userCategory'] = 'unknown';
      await repository.importBackup(legacyBackup);
      final legacyImported =
          (await repository.getTravels()).first.trips.single.places;
      expect(legacyImported.map((place) => place.userCategory), [null, null]);
    });
  });
}
