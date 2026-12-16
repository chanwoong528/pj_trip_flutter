import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/planning_store.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/day_plan.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_travel.dart';
import 'package:pj_trip/screens/screen_wishlist.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:pj_trip/store/map_sdk.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const city = PlaceCandidate(
  title: '부산',
  address: '도시 주소 제외',
  lat: 35.16,
  lng: 129.11,
);
const result = PlaceCandidate(
  title: 'API 상호',
  address: 'API 주소',
  userQuery: '내 검색어',
  lat: 35.154348,
  lng: 129.145643,
  provider: PlaceProvider.kakao,
  providerPlaceId: '181',
);
final cafe = CourseStop(
  NewPlace.fromCandidate(result, userLabel: '바다 카페'),
  time: '11:00',
  plan: const StopPlan(stay: 30, closed: 1),
);
final museum = CourseStop(
  NewPlace.manualPin(lat: 35.13, lng: 129.08, userLabel: '미술관'),
);
final course = TravelCourse(
  title: '여행',
  city: '부산',
  days: [
    CourseDay(1, [
      cafe,
    ], timing: DayPlan(first: 450, end: 820, reserve: 30, buffer: 15)),
    CourseDay(2, [museum]),
  ],
);

void main() {
  late Database db;
  late PlanningStore store;
  late TravelRepository repo;
  late int tripId;
  setUp(() async {
    sqfliteFfiInit();
    db = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: AppDatabase.openOptions,
    );
    addTearDown(db.close);
    repo = TravelRepository(db);
    store = PlanningStore(db);
    tripId = await repo.createTravel(
      travelName: '주말',
      destination: city,
      dayCount: 2,
    );
  });

  test('잠시 뺀 목록은 여행과 함께 후보로 저장하고 기록을 못 쓰면 초안과 함께 원복한다', () async {
    final draft = TripDraft(
      key: PlanningStore.newKey(),
      name: '새 여행',
      days: 2,
      course: course,
      held: true,
    );
    await store.write(draft);
    Future<int> create() => repo.createTravel(
      travelName: draft.name,
      destination: city,
      dayCount: 2,
      heldCourse: course,
      draftKey: draft.key,
    );
    await db.execute(
      '''CREATE TEMP TRIGGER fail_carry BEFORE INSERT ON planning_draft
       WHEN NEW.travelId IS NOT NULL BEGIN SELECT RAISE(ABORT,'failed'); END''',
    );
    await expectLater(create(), throwsA(isA<DatabaseException>()));
    expect(await repo.getTravels(), hasLength(1));
    expect((await store.drafts()).single.held, isTrue);
    await db.execute('DROP TRIGGER fail_carry');
    final id = await create();
    expect(await store.drafts(), isEmpty);
    final items = (await store.wishlist(id)).stops;
    expect(items.map((s) => s.name), ['바다 카페', '미술관']);
    expect(items.first.plan.closed, 1);
    expect(items.first.time, '11:00');
    expect((await repo.getTravel(id))!.trips.expand((t) => t.places), isEmpty);
    expect((await db.rawQuery('PRAGMA foreign_keys')).single.values.single, 1);
    expect((await db.rawQuery('PRAGMA foreign_key_check')), isEmpty);
  });
  test('시각이 달라도 이미 있는 장소를 감지하며 같은 지점 다른 약속은 후보로 남긴다', () async {
    expect(PlanningStore.samePlace(cafe, cafe.withTime(null)), isTrue);
    expect(PlanningStore.sameCandidate(cafe, cafe.withTime(null)), isFalse);
    expect(
      PlanningStore.samePlace(cafe, CourseStop(NewPlace.nameOnly('바다 카페'))),
      isTrue,
    );
    expect(PlanningStore.samePlace(cafe, museum), isFalse);
  });
  test('손상된 한 항목만 남겨두고 다른 후보를 조회·추가·편집할 수 있다', () async {
    await store.add(tripId, [cafe]);
    final row = (await db.query('planning_draft')).single;
    final items = jsonDecode(row['content'] as String) as List;
    items.add({'time': '다른 형식'});
    await db.update('planning_draft', {'content': jsonEncode(items)});
    final initial = await store.wishlist(tripId);
    expect(initial.stops.single.name, '바다 카페');
    expect(initial.unreadableCount, 1);
    final updated = await store.add(tripId, [museum]);
    expect(updated.stops.length, 2);
    expect((await store.wishlist(tripId)).unreadableCount, 1);
    final cleaned = await store.replace(
      tripId,
      updated,
      updated.stops,
      removeUnreadable: true,
    );
    expect(cleaned.unreadableCount, 0);
    expect(cleaned.stops.length, 2);
    await db.insert('planning_draft', {
      'name': 'new-bad',
      'content': '{',
      'revision': 4,
    });
    expect(
      (await store.drafts(includeUnreadable: true)).single.unreadable,
      isTrue,
    );
    expect(await store.drafts(), isEmpty);
  });
  test('후보는 기기에만 남고 검색 응답과 중복은 버린다. 다른 편집의 결과는 보호한다', () async {
    final old = await store.add(tripId, [cafe, cafe, museum]);
    expect(old.stops, hasLength(2));
    final refreshed = await PlanningStore(db).wishlist(tripId);
    expect(refreshed.stops.first.name, '바다 카페');
    expect(refreshed.stops.first.place.userQuery, '내 검색어');
    expect(refreshed.stops.first.place.providerPlaceId, '181');
    expect(refreshed.stops.first.plan.closed, 1);
    expect(refreshed.stops.last.place.pin, museum.place.pin);
    final data = (await db.query('planning_draft')).single['content'] as String;
    for (final value in ['API', '35.154348', '129.145643']) {
      expect(data, isNot(contains(value)));
    }
    expect((await repo.exportBackup()).toString(), isNot(contains('내 검색어')));
    await store.add(tripId, [CourseStop(NewPlace.nameOnly('산책'))]);
    await expectLater(
      store.replace(tripId, old, []),
      throwsA(isA<StaleDraft>()),
    );
    expect((await store.wishlist(tripId)).stops, hasLength(3));
    await repo.deleteTravel(tripId);
    expect((await store.wishlist(tripId)).stops, isEmpty);
  });
  test('새 여행 초안을 다시 열고 완료한 초안만 여행과 함께 처리한다', () async {
    final key = PlanningStore.newKey();
    await store.write(
      TripDraft(
        key: key,
        name: '다음 여행',
        days: 2,
        date: DateTime(2027, 1, 15),
        destination: city,
        course: course,
      ),
    );
    await store.write(
      const TripDraft(key: 'new-another', name: '다른 여행', days: 1),
    );
    final draft = (await PlanningStore(
      db,
    ).drafts()).firstWhere((d) => d.key == key);
    expect(draft.date, DateTime(2027, 1, 15));
    expect(draft.course!.stops.first.time, '11:00');
    expect(draft.course!.days.first.schedule.deadline, 790);
    expect(draft.course!.days.first.schedule.first, 450);
    expect(draft.destination!.address, isEmpty);
    expect(draft.course!.stops.last.place.pin, museum.place.pin);
    await repo.createFromCourse(
      travelName: draft.name,
      destination: draft.destination!,
      course: draft.course!,
      draftKey: key,
    );
    expect((await store.drafts()).single.name, '다른 여행');
  });
  test('둘째 날의 편집이 발견되면 첫날에 넣던 후보도 함께 되돌린다', () async {
    final before = (await repo.getTravel(tripId))!;
    await repo.addPlace(before.trips.last.id, NewPlace.nameOnly('추가된 곳'));
    await expectLater(
      repo.appendPlannedDays(before, before.trips.first.id, course),
      throwsA(isA<StaleDayRoute>()),
    );
    final after = (await repo.getTravel(tripId))!;
    expect(after.trips.first.places, isEmpty);
    await repo.appendPlannedDays(after, before.trips.first.id, course);
    final saved = (await repo.getTravel(tripId))!;
    expect(saved.trips.first.places.single.appointment, '11:00');
    expect(saved.trips.first.plan.stops.values.single, cafe.plan);
    expect(saved.trips.last.places.map((p) => p.userLabel), ['추가된 곳', '미술관']);
  });

  Future<void> mount(
    WidgetTester t,
    Widget body, {
    String language = 'ko',
    Size size = const Size(355, 739),
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          planningStoreProvider.overrideWithValue(store),
        ],
        child: MaterialApp(
          locale: Locale(language),
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: body,
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, String key) async {
    final f = find.byKey(ValueKey(key));
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Widget offlineStart() => ProviderScope(
    overrides: [
      mapRetryProvider(true).overrideWith(
        (_) => () async {
          throw StateError('offline');
        },
      ),
    ],
    child: const ScreenTravelHook(),
  );

  for (final language in ['ko', 'en']) {
    testWidgets('지도 없이 작은 화면과 큰 글씨에서도 장소 목록으로 시작한다 ($language)', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await store.write(
        const TripDraft(
          key: 'new-existing',
          name: 'My summer vacation',
          days: 2,
        ),
      );
      await mount(
        t,
        offlineStart(),
        language: language,
        size: const Size(320, 568),
      );
      final start = find.byKey(const ValueKey('start-with-places'));
      await t.ensureVisible(start);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(start.hitTestable(), findsOneWidget);
      await tap(t, 'start-with-places');
      expect(find.byKey(const ValueKey('course-input')), findsOneWidget);
    });
  }

  testWidgets('지도 없이 장소부터 정하고 도시를 고르면 같은 목록으로 이어진다', (t) async {
    await mount(t, offlineStart());
    expect(await store.drafts(), isEmpty);
    await tap(t, 'start-with-places');
    await t.enterText(find.byKey(const ValueKey('course-input')), '서울역\n강변 산책');
    await tap(t, 'course-read');
    await tap(t, 'course-accept');
    expect((await store.drafts()).single.course!.stops, hasLength(2));
    await tap(t, 'select-local-SEL');
    final draft = (await store.drafts()).single;
    expect(draft.destination!.title, '서울');
    expect(draft.course!.stops.last.name, '강변 산책');
    expect(find.byType(TravelCreateForm), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('작성 화면을 나가고 다시 들어와도 여행명과 도시를 복구한다', (t) async {
    await mount(t, const ScreenTravelHook(presetDestination: city));
    expect(await store.drafts(), isEmpty);
    await t.enterText(find.byType(TextField).last, '기차 여행');
    await t.pumpAndSettle();
    final key = (await store.drafts()).single.key;
    await t.pumpWidget(const SizedBox.shrink());
    await mount(t, const ScreenTravelHook());
    await tap(t, 'drafts-open');
    await tap(t, key);
    expect(find.byType(TravelCreateForm), findsOneWidget);
    expect(
      t
          .widget<TravelCreateForm>(find.byType(TravelCreateForm))
          .nameController
          .text,
      '기차 여행',
    );
    expect((await store.drafts()).single.name, '기차 여행');
    expect(t.takeException(), isNull);
  });
  testWidgets('후보 이름과 시간을 추가하고 선택하여 저장하기 전까지는 여행이 바뀌지 않는다', (t) async {
    final travel = (await repo.getTravel(tripId))!;
    await mount(
      t,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            key: const ValueKey('open'),
            onPressed: () => openWishlist(
              context,
              travel: travel,
              firstDayId: travel.trips.last.id,
              store: store,
              add: repo.appendPlannedDays,
            ),
            child: const Text('열기'),
          ),
        ),
      ),
    );
    await tap(t, 'open');
    await t.enterText(find.byKey(const ValueKey('wish-name')), '10:00 시장');
    await tap(t, 'wish-plus');
    await t.enterText(find.byKey(const ValueKey('wish-name')), '정원\n10:00 시장');
    await tap(t, 'wish-plus');
    expect((await store.wishlist(tripId)).stops, hasLength(2));
    await tap(t, 'wish-edit-1');
    await t.enterText(find.byKey(const ValueKey('stop-stay')), '90');
    await tap(t, 'closed-0');
    await tap(t, 'hours-apply');
    await tap(t, 'wish-append');
    expect((await repo.getTravel(tripId))!.trips.last.places, isEmpty);
    await tap(t, 'wish-confirm');
    final updated = (await repo.getTravel(tripId))!;
    expect(updated.trips.first.places, isEmpty);
    expect(updated.trips.last.places.map((p) => p.userLabel), ['시장', '정원']);
    expect(updated.trips.last.places.first.visitTime, '10:00');
    final plan = updated.trips.last.plan.stop(
      updated.trips.last.places.last.id,
    );
    expect(plan.stay, 90);
    expect(plan.isClosed(1), isTrue);
    expect((await store.wishlist(tripId)).stops, hasLength(2));
    expect(t.takeException(), isNull);
  });
}
