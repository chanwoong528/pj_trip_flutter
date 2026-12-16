import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart' as kakao;
import 'package:pj_trip/components/ui/map_top_bar.dart';
import 'package:pj_trip/components/ui/pin_route_sketch.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/main.dart';
import 'package:pj_trip/screens/screen_manual_pin.dart';
import 'package:pj_trip/screens/screen_map.dart';
import 'package:pj_trip/screens/screen_search.dart';
import 'package:pj_trip/screens/screen_travel.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';
import 'package:pj_trip/services/service_search.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/map_sdk.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:pj_trip/store/pods_place_view.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _tokyo = PlaceCandidate(
  title: '도쿄',
  address: '일본',
  lat: 35.6895,
  lng: 139.6917,
);

/// 다시 읽기([getTravel])나 만들기를 실패하게 할 수 있는 저장소.
class _FlakyRepository extends TravelRepository {
  _FlakyRepository(super.database);

  bool failsRead = false;
  bool failsCreate = false;

  @override
  Future<int> createTravel({
    required String travelName,
    required PlaceCandidate destination,
    required int dayCount,
    DateTime? startDate,
    String? draftKey,
    TravelCourse? heldCourse,
  }) {
    if (failsCreate) throw StateError('create failed');
    return super.createTravel(
      heldCourse: heldCourse,
      draftKey: draftKey,
      travelName: travelName,
      destination: destination,
      dayCount: dayCount,
      startDate: startDate,
    );
  }

  @override
  Future<ModelTravel?> getTravel(int travelId) {
    if (failsRead) throw StateError('read failed');
    return super.getTravel(travelId);
  }
}

/// 네트워크 없이 바로 "찾지 못함"을 돌려주는 해석기.
class _NotFoundResolver implements PlaceResolver {
  @override
  Future<PlaceResolution> resolve(ResolveRequest request) async {
    return const NotFound();
  }
}

class _ItinerarySearch extends ServiceSearch {
  @override
  Future<List<PlaceCandidate>> searchKakao(
    String query, {
    KakaoSearchOptions options = const KakaoSearchOptions(),
  }) async => [
    PlaceCandidate(
      title: '검색 결과 상호',
      address: '검색 결과 주소',
      lat: 35.16,
      lng: 129.16,
      provider: PlaceProvider.kakao,
      providerPlaceId: '123',
      userQuery: query,
    ),
  ];
}

void main() {
  testWidgets('홈에서 여행을 만들고 일차를 추가해 장소를 담은 다음 바로 일정을 확인하고 공유한다', (tester) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.localesTestValue = const [Locale('ko')];
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    sqfliteFfiInit();
    final database = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: AppDatabase.openOptions,
    );
    addTearDown(database.close);
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database),
        serviceSearchProvider.overrideWithValue(_ItinerarySearch()),
        placeResolverProvider.overrideWithValue(_NotFoundResolver()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();

    Future<void> tap(Finder target) async {
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap(find.text('새 여행 만들기'));
    await tap(find.widgetWithText(ActionChip, '부산'));
    await tap(find.text('여행 만들기'));
    await tap(find.byTooltip('일차 추가'));
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'DAY 02'))
          .selected,
      isTrue,
    );
    await tap(find.widgetWithText(FilledButton, '장소 검색'));
    await tester.enterText(find.byType(TextField), '해운대');
    await tester.pump();
    await tap(find.byTooltip('장소 검색'));
    await tap(find.text('2일차에 담기'));
    await tester.enterText(find.byType(TextField), '숙소 로비 집합');
    await tester.pump();
    await tap(find.text('2일차에 이름만 담기'));
    await tap(find.text('일정 보기'));
    expect(find.text('해운대'), findsOneWidget);
    expect(find.text('숙소 로비 집합'), findsOneWidget);
    expect(find.text('이름만 저장'), findsOneWidget);
    expect(find.byType(ScreenSearchHook), findsNothing);
    await tap(find.text('일정 공유'));
    final preview = tester
        .widget<SelectableText>(
          find.byKey(const ValueKey('share-preview-text')),
        )
        .data!;
    expect(preview.split('\n'), [
      '부산',
      startsWith('일정 수정 '),
      '',
      '[2일차]',
      '1. 해운대 https://map.kakao.com/link/to/123',
      '2. 숙소 로비 집합',
    ]);
    final saved = await container.read(travelRepositoryProvider).getTravels();
    expect(saved.single.trips.last.places.first.userQuery, '해운대');
    expect(saved.single.trips.last.places.last.userLabel, '숙소 로비 집합');
    expect(saved.single.trips.first.places, isEmpty);

    // 미리보기와 지도를 닫은 뒤 여행이 하나여도 저장한 장소로 해당 일차를 찾는다.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(find.byTooltip('내 여행 찾기'));
    await tester.enterText(find.byType(TextField), '부산 숙소');
    await tester.pumpAndSettle();
    await tap(find.text('2일차 · 숙소 로비 집합'));
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'DAY 02'))
          .selected,
      isTrue,
    );
    expect(find.text('숙소 로비 집합').hitTestable(), findsOneWidget);
  });

  testWidgets('직접 핀 지도에 오류가 나면 입력한 이름을 위치 없이 담을 수 있다', (tester) async {
    NewPlace? place;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  place = await Navigator.push<NewPlace>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ScreenManualPinHook(
                        travel: ModelTravel(
                          id: 1,
                          travelName: '제주',
                          placeName: '제주',
                          lat: 33.5,
                          lng: 126.5,
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('지도 열기'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('지도 열기'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  숙소 마당  ');
    final map = tester.widget<kakao.KakaoMap>(find.byType(kakao.KakaoMap));
    map.onMapError!(StateError('view unavailable'));
    await tester.pumpAndSettle();
    expect(find.text('지도를 탭해서 위치를 고르세요.'), findsNothing);
    await tester.tap(find.text('이름만 담기'));
    await tester.pumpAndSettle();
    expect(place?.provider, PlaceProvider.unlinked);
    expect(place?.userLabel, '숙소 마당');
    expect(place?.pin, isNull);
  });

  testWidgets('직접 핀 입력은 작은 화면에서 키보드가 떠도 저장할 수 있다', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 292);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          locale: Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ScreenManualPinHook(
            travel: ModelTravel(
              id: 1,
              travelName: '제주',
              placeName: '제주',
              lat: 33.5,
              lng: 126.5,
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), '숙소 앞');
    await tester.ensureVisible(find.text('저장'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('저장').hitTestable(), findsOneWidget);
    expect(tester.getBottomLeft(find.text('저장')).dy, lessThan(276));
  });

  group('여행 만들기 → 열기', () {
    late Database database;
    late _FlakyRepository repository;
    late ProviderContainer container;

    setUpAll(sqfliteFfiInit);

    setUp(() async {
      database = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: AppDatabase.openOptions,
      );
      repository = _FlakyRepository(database);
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

    Future<CreateTravelOutcome> createOrReopen(int? savedTravelId) {
      return createOrReopenTravel(
        savedTravelId: savedTravelId,
        create: () => repository.createTravel(
          travelName: '도쿄 여행',
          destination: _tokyo,
          dayCount: 1,
        ),
        open: container.read(currentTravelProvider.notifier).selectById,
      );
    }

    test('열기만 실패하면 다시 눌러도 여행이 늘지 않고 같은 여행을 연다', () async {
      repository.failsRead = true;
      final first = await createOrReopen(null);

      expect(first, isA<TravelSavedButNotOpened>());
      final savedId = (first as TravelSavedButNotOpened).travelId;
      expect(await repository.getTravels(), hasLength(1));

      repository.failsRead = false;
      final second = await createOrReopen(savedId);

      expect(second, isA<TravelOpened>());
      expect((second as TravelOpened).travelId, savedId);
      expect(await repository.getTravels(), hasLength(1));
      expect(container.read(currentTravelProvider)?.id, savedId);
    });

    test('열기가 계속 실패해도 다시 누를 때마다 여행을 새로 만들지 않는다', () async {
      repository.failsRead = true;
      final first = await createOrReopen(null) as TravelSavedButNotOpened;
      final second = await createOrReopen(first.travelId);

      expect(second, isA<TravelSavedButNotOpened>());
      expect(await repository.getTravels(), hasLength(1));
    });

    test('만들기 자체가 실패하면 일반 실패이고 아무것도 저장되지 않는다', () async {
      repository.failsCreate = true;
      final outcome = await createOrReopen(null);

      expect(outcome, isA<TravelCreateFailed>());
      expect(await repository.getTravels(), isEmpty);
    });
  });

  group('지도 화면 접힌 패널의 빈 일차 안내', () {
    const emptyDay1 = ModelTrip(
      id: 10,
      travelId: 1,
      tripName: 'Day 1',
      tripOrder: 1,
    );
    const emptyDay2 = ModelTrip(
      id: 12,
      travelId: 1,
      tripName: 'Day 2',
      tripOrder: 2,
    );
    const filledDay1 = ModelTrip(
      id: 11,
      travelId: 1,
      tripName: 'Day 1',
      tripOrder: 1,
      places: [
        ModelPlace(
          id: 100,
          tripId: 11,
          placeOrder: 1,
          provider: PlaceProvider.kakao,
          providerPlaceId: 'k-tower',
          userLabel: '남산 타워',
        ),
      ],
    );

    ModelTravel travelOf(List<ModelTrip> trips) {
      return ModelTravel(
        id: 1,
        travelName: '서울 여행',
        placeName: '서울',
        lat: 37.5665,
        lng: 126.9780,
        trips: trips,
      );
    }

    Future<void> pumpMap(
      WidgetTester tester,
      ModelTravel travel, {
      bool withPhoto = false,
      InitializeMap? retryKakao,
    }) async {
      final container = ProviderContainer(
        overrides: [
          mapRetryProvider(true).overrideWith((_) => retryKakao),
          serviceSearchProvider.overrideWithValue(ServiceSearch()),
          placeResolverProvider.overrideWithValue(_NotFoundResolver()),
          for (final trip in travel.trips) ...[
            dayPhotosProvider(trip.id).overrideWith(
              (ref) async => [
                if (withPhoto)
                  ModelPhoto(
                    id: 'photo',
                    tripId: trip.id,
                    filePath: 'photos/photo.jpg',
                    sortOrder: 0,
                    createdAt: '2026-01-01',
                  ),
              ],
            ),
            dayPhotoDraftsProvider(
              trip.id,
            ).overrideWith((ref) async => const []),
            dayUnsavedPhotosProvider(
              trip.id,
            ).overrideWith((ref) async => const []),
          ],
        ],
      );
      addTearDown(container.dispose);
      container.read(currentTravelProvider.notifier).select(travel);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('ko'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const ScreenMapHook(),
          ),
        ),
      );
      await tester.pump();
    }

    final hint = find.text('첫 장소를 담아 보세요');
    final searchButton = find.widgetWithText(FilledButton, '장소 검색');

    const timedDay = ModelTrip(
      id: 11,
      travelId: 1,
      tripName: 'Day 1',
      tripOrder: 1,
      places: [
        ModelPlace(
          id: 101,
          tripId: 11,
          placeOrder: 0,
          provider: PlaceProvider.unlinked,
          userLabel: '점심 예약',
          visitTime: '12:00',
        ),
        ModelPlace(
          id: 102,
          tripId: 11,
          placeOrder: 1,
          provider: PlaceProvider.unlinked,
          userLabel: '해변',
        ),
        ModelPlace(
          id: 103,
          tripId: 11,
          placeOrder: 2,
          provider: PlaceProvider.unlinked,
          userLabel: '강릉역',
          visitTime: '17:00',
          timeLocked: true,
        ),
      ],
    );
    final picker = find.byKey(const ValueKey('day-stop-picker'));
    final next = find.byKey(const ValueKey('day-stop-next'));

    testWidgets('다음 약속의 출발 시각과 부족한 시간을 확인해도 일정은 그대로다', (tester) async {
      await pumpMap(tester, travelOf(const [timedDay]));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('day-next-departure')));
      await tester.pumpAndSettle();
      expect(find.textContaining('중간에 들르는 1곳'), findsOneWidget);
      expect(find.byKey(const ValueKey('leave-directions')), findsNothing);
      final field = find.byKey(const ValueKey('leave-minutes'));
      await tester.enterText(field, '35');
      await tester.pumpAndSettle();
      expect(find.text('16:15까지 출발'), findsOneWidget);
      expect(find.textContaining('4시간 15분'), findsOneWidget);
      await tester.enterText(field, '295');
      await tester.pumpAndSettle();
      expect(find.textContaining('5분 먼저'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, '0분'));
      await tester.pumpAndSettle();
      expect(find.text('12:05까지 출발'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      final state = ProviderScope.containerOf(
        tester.element(picker),
        listen: false,
      ).read(currentTravelProvider)!;
      expect(state.trips.first, same(timedDay));
    });

    testWidgets('지도에서 다음 약속을 골라 공지를 열고 일차를 바꿔도 방문 기록과 시각은 유지된다', (
      tester,
    ) async {
      await pumpMap(tester, travelOf(const [timedDay, emptyDay2]));
      await tester.pumpAndSettle();
      expect(find.text('사이에 미정 1곳'), findsOneWidget);
      expect(find.text('17:00'), findsOneWidget);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(next, findsNothing);
      expect(
        find.descendant(of: picker, matching: find.text('강릉역')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('day-stop-meeting')));
      await tester.pumpAndSettle();
      final notice = tester
          .widget<SelectableText>(find.byKey(const ValueKey('meeting-preview')))
          .data!;
      expect(notice, contains('17:00'));
      expect(notice, contains('3. 강릉역'));
      expect(notice, isNot(contains('https://')));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('DAY 02'));
      await tester.pumpAndSettle();
      expect(picker, findsNothing);
      await tester.tap(find.textContaining('DAY 01'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: picker, matching: find.text('강릉역')),
        findsOneWidget,
      );
      await tester.tap(picker);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('pick-stop-102')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: picker, matching: find.text('해변')),
        findsOneWidget,
      );
      expect(find.text('위치 연결'), findsOneWidget);
      expect(find.text('17:00'), findsOneWidget);
      final state = ProviderScope.containerOf(
        tester.element(picker),
        listen: false,
      ).read(currentTravelProvider)!;
      expect(state.trips.first, same(timedDay));
      await tester.tap(find.byKey(const ValueKey('day-stop-directions')));
      await tester.pumpAndSettle();
      expect(find.byType(ScreenSearchHook), findsOneWidget);
    });

    testWidgets('작은 화면과 큰 글씨에서도 다음 약속과 전체 목록이 겹치지 않는다', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpMap(tester, travelOf(const [timedDay]), withPhoto: true);
      await tester.pumpAndSettle();
      expect(next.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('서울 여행'));
      await tester.pumpAndSettle();
      expect(next, findsNothing);
      expect(find.text('점심 예약').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('지도 연결 실패 시 사용자 핀만 그리며 번호를 눌러 길찾기 대상을 바꾼다', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final pinned = filledDay1.copyWith(
        places: const [
          ModelPlace(
            id: 41,
            tripId: 11,
            placeOrder: 0,
            provider: PlaceProvider.pin,
            pin: GeoPoint(37.5, 126.9),
            userLabel: '서쪽',
          ),
          ModelPlace(
            id: 42,
            tripId: 11,
            placeOrder: 1,
            provider: PlaceProvider.pin,
            pin: GeoPoint(37.5, 127.1),
            userLabel: '동쪽',
          ),
        ],
      );
      await pumpMap(
        tester,
        travelOf([
          pinned,
          emptyDay2.copyWith(
            places: [...filledDay1.places, pinned.places.last],
          ),
        ]),
        retryKakao: () async {},
      );
      await tester.pumpAndSettle();
      final diagram = find.byKey(const ValueKey('offline-pin-route'));
      expect(diagram, findsOneWidget);
      final area = tester.getRect(diagram);
      await tester.tapAt(Offset(area.right - 20, area.center.dy));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: picker, matching: find.text('동쪽')),
        findsOneWidget,
      );
      await tester.tap(find.textContaining('DAY 02'));
      await tester.pumpAndSettle();
      expect(diagram, findsNothing);
      expect(find.text('지도를 열 수 없어요.'), findsOneWidget);
      expect(find.text('길찾기'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('겹친 핀과 경도 180도를 가로지르는 직선 약도를 영역 안에서 그린다', () {
      const area = Size(260, 120);
      final same = pinSketchLocations(const [
        GeoPoint(0, 0),
        GeoPoint(0, 0),
      ], area);
      expect(same, [area.center(Offset.zero), area.center(Offset.zero)]);
      final nearDateLine = pinSketchLocations(const [
        GeoPoint(45, 179.9),
        GeoPoint(45, -179.9),
        GeoPoint(45, -179.7),
      ], area);
      expect(nearDateLine.first.dx, lessThan(nearDateLine[1].dx));
      expect(nearDateLine[1].dx, closeTo(130, 0.01));
      expect(nearDateLine.last.dx, greaterThan(nearDateLine[1].dx));
      for (final p in nearDateLine) {
        expect((Offset.zero & area).contains(p), isTrue);
      }
    });

    testWidgets('지도가 뜨지 않아도 일정을 열 수 있고 지도만 다시 시도한다', (tester) async {
      final setup = Completer<void>();
      var attempts = 0;
      await pumpMap(
        tester,
        travelOf(const [emptyDay1]),
        retryKakao: () {
          attempts++;
          return setup.future;
        },
      );
      final error = find.text('지도를 열 수 없어요.');
      final retry = find.text('다시 시도');
      expect(error, findsOneWidget);
      expect(searchButton.hitTestable(), findsOneWidget);
      expect(find.byType(kakao.KakaoMap), findsNothing);
      await tester.tap(retry);
      await tester.tap(retry);
      await tester.pump();
      expect(attempts, 1);
      setup.complete();
      await tester.pumpAndSettle();
      expect(error, findsNothing);
      final map = tester.widget<kakao.KakaoMap>(find.byType(kakao.KakaoMap));
      map.onMapError!(StateError('view unavailable'));
      await tester.pumpAndSettle();
      expect(error, findsOneWidget);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(find.byType(kakao.KakaoMap), findsOneWidget);
      expect(attempts, 1, reason: '초기화한 SDK는 다시 초기화하지 않는다');
      expect(hint, findsOneWidget);
    });

    testWidgets('큰 글씨의 가로 화면에서 제목을 눌러도 사진과 첫 장소를 모두 볼 수 있다', (tester) async {
      tester.view.physicalSize = const Size(568, 320);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(
        left: 47,
        right: 47,
        bottom: 21,
      );
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpMap(tester, travelOf(const [filledDay1]), withPhoto: true);
      final bar = tester.getRect(find.byType(MapTopBar));
      expect(bar.left, greaterThanOrEqualTo(47));
      expect(bar.right, lessThanOrEqualTo(568 - 47));
      await tester.tap(find.text('서울 여행'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('사진 1 ›').hitTestable(), findsOneWidget);
      expect(find.text('남산 타워').hitTestable(), findsOneWidget);
    });

    testWidgets('진행 중인 긴 여행을 열면 오늘 일차가 선택되고 화면에 보인다', (tester) async {
      final now = DateTime.now();
      final travel = ModelTravel(
        id: 1,
        travelName: '서울 여행',
        placeName: '서울',
        lat: 37.5665,
        lng: 126.9780,
        startDate: DateTime(now.year, now.month, now.day - 20),
        trips: [
          for (var i = 1; i <= 30; i++)
            ModelTrip(id: i, travelId: 1, tripName: 'Day $i', tripOrder: i),
        ],
      );
      await pumpMap(tester, travel);
      await tester.pumpAndSettle();
      final chip = find.ancestor(
        of: find.textContaining('DAY 21'),
        matching: find.byType(ChoiceChip),
      );
      expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
      expect(chip.hitTestable(), findsOneWidget);
    });

    testWidgets('빈 일차로 들어오면 접힌 패널에 안내와 [장소 검색]이 바로 보이고, 누르면 검색 화면', (
      tester,
    ) async {
      await pumpMap(tester, travelOf(const [emptyDay1]));

      expect(hint, findsOneWidget);
      expect(searchButton, findsOneWidget);

      await tester.tap(searchButton);
      await tester.pumpAndSettle();

      expect(find.byType(ScreenSearchHook), findsOneWidget);
    });

    testWidgets('장소가 있는 일차는 지금처럼 접힌 채 안내가 없고, 빈 일차로 바꾸면 안내가 보인다', (
      tester,
    ) async {
      await pumpMap(tester, travelOf(const [filledDay1, emptyDay2]));

      expect(hint, findsNothing);
      expect(searchButton, findsNothing);

      await tester.tap(find.textContaining('DAY 02'));
      await tester.pumpAndSettle();

      expect(hint, findsOneWidget);
      expect(searchButton, findsOneWidget);
    });
  });
}
