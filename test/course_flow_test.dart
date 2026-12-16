import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pj_trip/components/ui/travel_card.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/main.dart';
import 'package:pj_trip/screens/screen_course.dart';
import 'package:pj_trip/screens/screen_map.dart';
import 'package:pj_trip/screens/screen_travel.dart';
import 'package:pj_trip/services/course_reader.dart';
import 'package:pj_trip/services/service_navigation.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

String _busan() {
  final points = [
    ('해운대역', '09:00 ', 35.1636, 129.1589),
    ('청사포 다릿돌전망대', '', 35.1613, 129.192),
    ('해운대해수욕장', '', 35.1587, 129.1604),
    ('미포 정거장', '', 35.1589, 129.1701),
    ('송정 바다 카페', '15:30 ', 35.1786, 129.1985),
    ('광안리 야경', '18:30 ', 35.1531, 129.1186),
  ];
  return [
    '부산 겨울 바다 (부산)',
    '',
    '[2일차 (12. 16.)]',
    for (final (i, p) in points.indexed) ...[
      '${i + 1}. ${p.$2}${p.$1}',
      buildDirectionsUri(name: p.$1, lat: p.$3, lng: p.$4).toString(),
    ],
  ].join('\n');
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pumpAndSettle();
  await t.tap(f.first);
  await t.pumpAndSettle();
}

Future<ProviderContainer> _app(WidgetTester t) async {
  t.view.physicalSize = const Size(375, 667);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.localesTestValue = const [Locale('ko')];
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearLocalesTestValue);
  sqfliteFfiInit();
  final db = await databaseFactoryFfiNoIsolate.openDatabase(
    inMemoryDatabasePath,
    options: AppDatabase.openOptions,
  );
  addTearDown(db.close);
  final c = ProviderContainer(
    overrides: [databaseProvider.overrideWithValue(db)],
  );
  addTearDown(c.dispose);
  await t.pumpWidget(
    UncontrolledProviderScope(container: c, child: const MyApp()),
  );
  await t.pumpAndSettle();
  return c;
}

Future<void> _read(WidgetTester t, String input) async {
  await t.enterText(find.byKey(const ValueKey('course-input')), input);
  await t.pumpAndSettle();
  await _tap(t, find.byKey(const ValueKey('course-read')));
}

void main() {
  testWidgets('부산 예시만 확인하는 동안 클립보드와 저장소를 사용하지 않는다', (t) async {
    final c = await _app(t);
    var reads = 0;
    final channel = t.binding.defaultBinaryMessenger;
    channel.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') {
        reads++;
        return {'text': _busan()};
      }
      return null;
    });
    addTearDown(
      () => channel.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await _tap(t, find.byKey(const ValueKey('home-import-course')));
    await _tap(t, find.byKey(const ValueKey('try-busan-course')));
    expect(find.text('직선거리 17.97 km → 13.26 km'), findsOneWidget);
    expect(reads, 0);
    expect(await c.read(travelRepositoryProvider).getTravels(), isEmpty);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await _tap(t, find.text('붙여넣고 확인'));
    expect(reads, 1);
    expect(find.text('부산 겨울 바다'), findsOneWidget);
    expect(await c.read(travelRepositoryProvider).getTravels(), isEmpty);
  });

  testWidgets('추가로 붙은 말이 있는 줄을 표시하고 원문을 그대로 고칠 수 있다', (t) async {
    await _app(t);
    await _tap(t, find.byKey(const ValueKey('home-import-course')));
    await _read(t, '부산\n[1일차]\n1. 해변\n내일 봐!');
    expect(find.textContaining('4번째 줄을 확인'), findsOneWidget);
    final field = t.widget<TextField>(
      find.byKey(const ValueKey('course-input')),
    );
    final value = field.controller!.value;
    expect(value.selection.textInside(value.text), '내일 봐!');
    await _read(t, '부산\n[1일차]\n1. 해변');
    expect(find.text('해변'), findsOneWidget);
  });

  testWidgets('새 여행에서 코스를 재확인할 때 해제한 곳, 일차와 시각 선택을 되살린다', (t) async {
    final c = await _app(t);
    await _tap(t, find.byKey(const ValueKey('home-import-course')));
    await _read(t, '부산\n[1일차]\n1. 역\n[2일차]\n1. 12:00 식당\n2. 바다');
    await _tap(t, find.widgetWithText(ChoiceChip, '2일차'));
    await _tap(t, find.byType(Checkbox).last);
    await _tap(t, find.text('방문 시간 가져오기'));
    await _tap(t, find.byKey(const ValueKey('course-accept')));
    await _tap(t, find.byKey(const ValueKey('review-trip-course')));
    expect(
      t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '2일차')).selected,
      isTrue,
    );
    expect(find.text('12:00'), findsNothing);
    expect(t.widget<Checkbox>(find.byType(Checkbox).last).value, isFalse);
    expect(find.text('원문 수정'), findsOneWidget);
    await _tap(t, find.byType(Checkbox).last);
    await _tap(t, find.widgetWithText(ChoiceChip, '전체 일정'));
    expect(find.text('역'), findsOneWidget);
    await _tap(t, find.byKey(const ValueKey('course-accept')));
    await _tap(t, find.text('내 여행으로 만들기'));
    final saved = (await c.read(travelRepositoryProvider).getTravels()).single;
    expect(saved.trips, hasLength(2));
    expect(saved.trips.last.places.map((p) => p.userLabel), ['식당', '바다']);
    expect(saved.trips.last.places.first.visitTime, isNull);
    expect(t.takeException(), isNull);
  });

  testWidgets('내 티켓에서 만든 사본은 이름이 구별되며 원본 방문 기록에 영향이 없다', (t) async {
    final c = await _app(t);
    await _tap(t, find.byKey(const ValueKey('home-import-course')));
    await _tap(t, find.byKey(const ValueKey('try-busan-course')));
    await _tap(t, find.text('해운대역'));
    expect(find.text('지도에서 보기'), findsOneWidget);
    await _tap(t, find.text('취소'));
    await _tap(t, find.byKey(const ValueKey('course-accept')));
    await _tap(t, find.text('내 여행으로 만들기'));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    final repo = c.read(travelRepositoryProvider);
    final original = (await repo.getTravels()).single;
    final day = original.trips.single;
    await repo.setVisited(
      tripId: day.id,
      placeId: day.places.first.id,
      visited: true,
    );
    c.invalidate(travelListProvider);
    await t.pumpAndSettle();
    final l = AppLocalizations.of(t.element(find.byType(TravelCard)));
    await _tap(
      t,
      find.descendant(
        of: find.byType(TravelCard),
        matching: find.byTooltip(l.more),
      ),
    );
    await _tap(t, find.text(l.courseRevisit));
    await _tap(t, find.byKey(const ValueKey('course-accept')));
    await _tap(t, find.text(l.courseNew));
    final travels = await repo.getTravels();
    expect(travels, hasLength(2));
    expect(
      travels
          .singleWhere((a) => a.id == original.id)
          .trips
          .single
          .places
          .first
          .visited,
      isTrue,
    );
    final copy = travels.singleWhere((a) => a.id != original.id);
    expect(copy.travelName, l.courseCopyTitle(original.travelName));
    expect(copy.trips.single.places.first.visited, isFalse);
    expect(t.takeException(), isNull);
  });

  testWidgets('홈에서 받은 부산 코스를 확인하고 추천 순서로 새 여행을 만들어 다시 공유', (t) async {
    final c = await _app(t);
    await _tap(t, find.byKey(const ValueKey('home-import-course')));
    await _read(t, _busan());
    expect(find.text('직선거리 17.97 km → 13.26 km'), findsOneWidget);
    expect(await c.read(travelRepositoryProvider).getTravels(), isEmpty);
    await _tap(t, find.widgetWithText(ChoiceChip, '추천 순서'));
    await _tap(t, find.byKey(const ValueKey('course-accept')));
    expect(find.byType(ScreenTravelHook), findsOneWidget);
    expect(await c.read(travelRepositoryProvider).getTravels(), isEmpty);
    await _tap(t, find.text('내 여행으로 만들기'));
    expect(find.byType(ScreenMapHook), findsOneWidget);
    final travel = (await c.read(travelRepositoryProvider).getTravels()).single;
    final saved = travel.trips.single.places;
    expect(travel.travelName, '부산 겨울 바다');
    expect(travel.startDate, isNull);
    expect(saved.map((p) => p.userLabel), [
      '해운대역',
      '해운대해수욕장',
      '미포 정거장',
      '청사포 다릿돌전망대',
      '송정 바다 카페',
      '광안리 야경',
    ]);
    expect(saved.map((p) => p.visitTime), [
      '09:00',
      null,
      null,
      null,
      '15:30',
      '18:30',
    ]);
    expect(saved.first.pinSource, PinSource.sharedPin);
    await _tap(t, find.text('일정 공유'));
    final post = t
        .widget<SelectableText>(
          find.byKey(const ValueKey('share-preview-text')),
        )
        .data!;
    expect(
      readSharedCourse(post).stops.map((p) => p.place.pin),
      saved.map((p) => p.pin),
    );
  });

  testWidgets('여행 생성 도중 동선을 짠 뒤 잠시 뺀 목록을 다시 열어 시각과 위치를 복원한다', (t) async {
    final c = await _app(t);
    Future<void> button(String key) => _tap(t, find.byKey(ValueKey(key)));
    await _tap(t, find.text('새 여행 만들기'));
    await _tap(t, find.widgetWithText(ActionChip, '부산'));
    await button('new-trip-list');
    await _read(t, _busan().split('\n').skip(3).join('\n'));
    await button('course-accept');
    await button('arrange-course');
    await button('plan-order');
    await button('batch-apply');
    await button('set-aside-course');
    expect(find.text('빼둔 장소 목록 다시 열기'), findsOneWidget);
    await button('new-trip-list');
    expect(find.text('해운대역'), findsWidgets);
    await button('course-accept');
    await _tap(t, find.text('내 여행으로 만들기'));
    final saved = (await c.read(travelRepositoryProvider).getTravels()).single;
    final places = saved.trips.single.places;
    expect(places, hasLength(6));
    expect(places.every((p) => p.pin != null), isTrue);
    expect(places.map((p) => p.visitTime).nonNulls, [
      '09:00',
      '15:30',
      '18:30',
    ]);
  });

  testWidgets('새 여행에 시간과 이름을 한 번에 담고 지도에서 같은 날을 연다', (t) async {
    final c = await _app(t);
    await _tap(t, find.text('새 여행 만들기'));
    await _tap(t, find.widgetWithText(ActionChip, '부산'));
    await _tap(t, find.text('여행 만들기'));
    await _tap(t, find.byTooltip('일차 추가'));
    await _tap(t, find.widgetWithText(FilledButton, '장소 검색'));
    await _tap(t, find.byKey(const ValueKey('search-add-course')));
    await _read(t, '10:30 해운대역\n미포 정거장\n14:00 카페');
    await _tap(t, find.text('카페'));
    await _tap(t, find.text('시각을 이름에 포함'));
    await _tap(t, find.text('저장'));
    await _tap(t, find.byKey(const ValueKey('course-accept')));
    expect(find.byType(ScreenMapHook), findsOneWidget);
    final saved = (await c.read(travelRepositoryProvider).getTravels()).single;
    expect(saved.trips.first.places, isEmpty);
    final places = saved.trips.last.places;
    expect(places.map((p) => p.userLabel), ['해운대역', '미포 정거장', '14:00 카페']);
    expect(places.map((p) => p.visitTime), ['10:30', null, null]);
    expect(find.byKey(const ValueKey('day-route-missing')), findsOneWidget);
    await _tap(t, find.byKey(const ValueKey('day-route-missing')));
    expect(find.text('위치 확인'), findsWidgets);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(
      t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'DAY 02')).selected,
      isTrue,
    );
  });

  testWidgets('카페 한 곳을 두 약속 사이에 추천하고 확인 후 적용하거나 되돌린다', (t) async {
    final c = await _app(t);
    final text = [
      '부산',
      '',
      '[1일차]',
      '1. 12:00 Lunch ${buildDirectionsUri(name: "Lunch", lat: 35.1, lng: 129.0)}',
      '2. 17:00 Station ${buildDirectionsUri(name: "Station", lat: 35.13, lng: 129.0)}',
      '3. Cafe ${buildDirectionsUri(name: "Cafe", lat: 35.11, lng: 129.0)}',
    ].join('\n');
    await _tap(t, find.byKey(const ValueKey('home-import-course')));
    await _read(t, text);
    await _tap(t, find.byKey(const ValueKey('course-accept')));
    await _tap(t, find.text('내 여행으로 만들기'));
    await _tap(t, find.byKey(const ValueKey('day-route-advice')));
    expect(find.text('마지막 장소 위치 추천'), findsOneWidget);
    expect(find.textContaining('Lunch 다음에 Cafe'), findsOneWidget);
    final repo = c.read(travelRepositoryProvider);
    expect(
      (await repo.getTravels()).single.trips.single.places.last.userLabel,
      'Cafe',
    );
    await _tap(t, find.text('이 사이에 넣기'));
    final places = (await repo.getTravels()).single.trips.single.places;
    expect(places.map((p) => p.userLabel), ['Lunch', 'Cafe', 'Station']);
    expect(places.map((p) => p.visitTime), ['12:00', null, '17:00']);
    expect(find.byKey(const ValueKey('day-route-advice')), findsNothing);
    expect(find.byKey(const ValueKey('share-saved-route')), findsOneWidget);
    final l = AppLocalizations.of(t.element(find.byType(ScreenMapHook)));
    await _tap(t, find.text(l.routeRestore));
    expect(
      (await repo.getTravels()).single.trips.single.places.last.userLabel,
      'Cafe',
    );
    expect(find.byKey(const ValueKey('share-saved-route')), findsNothing);
    await _tap(t, find.byKey(const ValueKey('day-route-advice')));
    await _tap(t, find.text('이 사이에 넣기'));
    await _tap(t, find.byKey(const ValueKey('share-saved-route')));
    final updated = t
        .widget<SelectableText>(
          find.byKey(const ValueKey('share-preview-text')),
        )
        .data!;
    expect(readSharedCourse(updated).stops.map((s) => s.name), [
      'Lunch',
      'Cafe',
      'Station',
    ]);
    expect(updated, contains('https://map.kakao.com/link/to/Cafe,35.11,129.0'));
  });

  testWidgets('작은 화면과 큰 글자에서 일차·장소·시각을 선택한다', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    TravelCourse? captured;
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        theme: AppTheme.darkTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(1.45)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                captured = await pickCourse(context);
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await _tap(t, find.text('open'));
    await _read(
      t,
      'Trip (Busan)\n[Day 1]\n1. Start\n[Day 2]\n1. 12:00 Lunch\n2. Museum',
    );
    await _tap(t, find.widgetWithText(ChoiceChip, 'Day 2'));
    await _tap(t, find.text('Keep visit times'));
    await _tap(t, find.byType(Checkbox).last);
    await _tap(t, find.byKey(const ValueKey('course-accept')));
    expect(captured!.stops.single.name, 'Lunch');
    expect(captured!.stops.single.time, isNull);
    expect(captured!.duration, 1);
    expect(t.takeException(), isNull);
  });
}
