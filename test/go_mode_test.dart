import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/remaining_route.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_go.dart';
import 'package:pj_trip/services/trip_location.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const here = GeoPoint(35.17, 129.10);
ModelPlace p(int id, double lng, {bool visited = false, String? time}) =>
    ModelPlace(
      id: id,
      tripId: 1,
      placeOrder: id - 1,
      provider: PlaceProvider.pin,
      pin: GeoPoint(35.17, lng),
      visited: visited,
      visitTime: time,
    );

Future<TravelRepository> screen(
  WidgetTester t,
  Future<GeoPoint> Function() locate, {
  bool unnamed = false,
  bool nameOnly = false,
  bool booked = false,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(345, 710);
  addTearDown(t.view.reset);
  sqfliteFfiInit();
  final db = await databaseFactoryFfiNoIsolate.openDatabase(
    inMemoryDatabasePath,
    options: AppDatabase.openOptions,
  );
  addTearDown(db.close);
  final repo = TravelRepository(db);
  final id = await repo.createFromCourse(
    travelName: '오늘 여행',
    destination: const PlaceCandidate(
      title: '부산',
      address: '',
      lat: 35.17,
      lng: 129.10,
    ),
    course: TravelCourse(
      title: '부산',
      city: '부산',
      days: [
        CourseDay(1, [
          if (unnamed) CourseStop(NewPlace.nameOnly('이동할 장소')),
          if (nameOnly)
            CourseStop(NewPlace.nameOnly('새 장소'))
          else
            CourseStop(
              NewPlace.manualPin(
                lat: 35.17,
                lng: 129.19,
                userLabel: unnamed ? null : '먼 카페',
              ),
              fallbackName: '빈 이름',
              time: booked ? '10:00' : null,
            ),
          CourseStop(
            NewPlace.manualPin(lat: 35.17, lng: 129.101, userLabel: '가까운 역'),
          ),
        ]),
      ],
    ),
  );
  final c = ProviderContainer(
    overrides: [travelRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(c.dispose);
  if (unnamed) {
    await repo.deletePlace(
      (await repo.getTravel(id))!.trips.first.places.first.id,
    );
    final day = (await repo.getTravel(id))!.trips.single;
    final cafe = day.places.first;
    await repo.updateDayTimes(
      travelId: id,
      tripId: day.id,
      expected: {for (final place in day.places) place.id: place.visitTime},
      changes: {cafe.id: '10:45'},
      expectedEstimates: {},
      estimates: {cafe.id},
    );
  }
  final travel = (await repo.getTravel(id))!;
  c.read(currentTravelProvider.notifier).select(travel);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ko'),
        home: ScreenGo(
          travelId: id,
          tripId: travel.trips.single.id,
          points: const {},
          onSelected: (_) {},
          locate: locate,
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return repo;
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  test('현재 위치에서 재계산하는 경우에도 직접 해제한 예약의 자리를 바꿀 수 있다', () {
    final places = [
      p(1, 129.15, time: '14:00').withRouteLock(false),
      p(2, 129.11),
      p(3, 129.16),
    ];
    final day = ModelTrip(
      id: 1,
      travelId: 1,
      tripName: '',
      tripOrder: 1,
      places: places,
    );
    final result = remainingRoute(day, {}, here, departure: 540)!;
    expect(result.changed, isTrue);
    expect(result.day.places.first.id, 2);
    expect(result.day.places[1].visitTime, '14:00');
    expect(result.day.places[1].routeLocked, isFalse);
  });
  testWidgets('첫 예약에 20분 늦어도 예약 원본을 그대로 두고 뒤 일정만 조정한다', (t) async {
    final repo = await screen(t, () async => fail('No GPS'), booked: true);
    Finder key(String name) => find.byKey(ValueKey(name));
    await tap(t, key('go-delay'));
    await tap(t, key('delay-20'));
    expect(find.textContaining('첫 예약보다 20분'), findsOneWidget);
    await tap(t, key('pace-apply'));
    expect(find.textContaining('첫 예약보다 20분'), findsOneWidget);
    await tap(t, key('delay-save'));
    final day = (await repo.getTravels()).single.trips.single;
    expect(day.places.first.visitTime, '10:00');
    expect(day.places.first.timeEstimated, isFalse);
    expect(day.places.last.timeEstimated, isTrue);
    expect(day.places.last.visitTime!.compareTo('10:50'), greaterThan(0));
  });
  testWidgets('일정을 모두 체크한 뒤 여행 모드에서 바로 회상할 수 있다', (t) async {
    await screen(t, () async => fail('No GPS'));
    final open = find.byKey(const ValueKey('go-recap'));
    await tap(t, find.byKey(const ValueKey('go-visit')));
    expect(open, findsNothing);
    await tap(t, find.byKey(const ValueKey('go-visit')));
    expect(open, findsOneWidget);
    await tap(t, open);
    expect(find.byKey(const ValueKey('story-recap')), findsOneWidget);
    expect(find.byKey(const ValueKey('story-next')), findsNothing);
    expect(find.text('전체 2곳 중 2곳 방문 체크'), findsOneWidget);
  });

  testWidgets('20분 지연은 미리보기에서만 바뀌고 확인·되돌리기 전후 원본을 지킨다', (t) async {
    final repo = await screen(
      t,
      () async => fail('지연 조정은 GPS를 요청하지 않는다'),
      unnamed: true,
    );
    final day = (await repo.getTravels()).single.trips.single;
    Finder key(String name) => find.byKey(ValueKey(name));
    await tap(t, key('go-delay'));
    await tap(t, key('delay-20'));
    expect(find.textContaining('11:05'), findsWidgets);
    await tap(t, key('pace-apply'));
    expect(
      (await repo.getTravels()).single.trips.single.sameRoute(day),
      isTrue,
    );
    await tap(t, key('delay-save'));
    final updated = (await repo.getTravels()).single.trips.single;
    expect(updated.places.first.visitTime, '11:05');
    expect(updated.places.every((p) => p.timeEstimated), isTrue);
    expect(updated.plan.legs, isEmpty);
    await tap(t, find.text('되돌리기'));
    expect(
      (await repo.getTravels()).single.trips.single.sameRoute(day),
      isTrue,
    );
  });
  testWidgets('DB 순번에 빈칸이 있어도 화면 번호를 쓰며 예상 시각은 마감으로 안내하지 않는다', (t) async {
    await screen(t, () async => here, unnamed: true);
    expect(find.text('장소 1'), findsOneWidget);
    expect(find.textContaining('≈ 10:45'), findsOneWidget);
    expect(find.text('출발 시각 계산'), findsNothing);
    await tap(t, find.byKey(const ValueKey('go-here')));
    expect(find.textContaining('여유 10분 포함'), findsNothing);
  });
  testWidgets('미연결 장소도 여행 모드에서 좌표 입력 후 같은 행에 길찾기 연결', (t) async {
    final repo = await screen(t, () async => here, nameOnly: true);
    final current = (await repo.getTravels()).first.trips.single.places.first;
    await tap(t, find.byKey(const ValueKey('go-directions')));
    await tap(t, find.byKey(const ValueKey('batch-row-0')));
    await tap(t, find.byKey(const ValueKey('paste-pin')));
    await t.enterText(find.byKey(const ValueKey('pin-input')), '35.17,129.11');
    await tap(t, find.byKey(const ValueKey('pin-confirm')));
    await tap(t, find.byKey(const ValueKey('batch-apply')));
    expect(find.text('카카오맵 길찾기'), findsOneWidget);
    final saved = (await repo.getTravels()).first.trips.single.places.first;
    expect(saved.id, current.id);
    expect(saved.userLabel, '새 장소');
    expect(saved.pin, const GeoPoint(35.17, 129.11));
  });
  test('현재 위치를 포함한 비교에서 완료·예약 장소는 그대로, GPS는 저장 목록에서 제외', () {
    final trip = ModelTrip(
      id: 1,
      tripOrder: 1,
      tripName: '',
      travelId: 1,
      places: [
        p(1, 129.20, visited: true),
        p(2, 129.17),
        p(3, 129.102),
        p(4, 129.19, time: '11:00'),
      ],
    );
    final result = remainingRoute(trip, {}, here)!;
    expect(result.day.places.map((p) => p.id), [1, 3, 2, 4]);
    expect(result.after, lessThan(result.before));
    expect(result.day.places.map((p) => p.pin), isNot(contains(here)));
    expect(result.day.places.last.visitTime, '11:00');
    expect(remainingRoute(trip, {}, const GeoPoint(120, 0)), isNull);
  });
  testWidgets('현재 위치는 눌러야 읽고 추천의 확인과 되돌리기는 방문 상태와 분리한다', (t) async {
    var requests = 0;
    final repo = await screen(t, () async {
      requests++;
      return here;
    });
    final current = find.byKey(const ValueKey('go-destination'));
    String label() => t.widget<Text>(current).data!;
    expect(requests, 0);
    expect(label(), '먼 카페');
    await tap(t, find.byKey(const ValueKey('go-here')));
    expect(requests, 1);
    expect(label(), '먼 카페');
    await tap(t, find.byKey(const ValueKey('go-apply')));
    expect(label(), '가까운 역');
    await tap(t, find.text('이전 동선 복원'));
    expect(label(), '먼 카페');
    await tap(t, find.byKey(const ValueKey('go-visit')));
    expect(label(), '가까운 역');
    await tap(t, find.byKey(const ValueKey('go-visit')));
    expect(find.text('오늘 일정 완료'), findsOneWidget);
    await tap(t, find.byKey(const ValueKey('go-undo-1')));
    expect(label(), '먼 카페');
    final places = (await repo.getTravels()).single.trips.first.places;
    expect(places.map((p) => p.visited), [false, true]);
    expect(places.map((p) => p.pin), isNot(contains(here)));
  });
  testWidgets('GPS를 읽은 뒤 예약 시간이 생기면 이전 동선 제안을 숨긴다', (t) async {
    await screen(t, () async => here);
    await tap(t, find.byKey(const ValueKey('go-here')));
    final apply = find.byKey(const ValueKey('go-apply'));
    expect(apply, findsOneWidget);
    final scope = ProviderScope.containerOf(
      t.element(find.byType(ScreenGo)),
      listen: false,
    );
    final travel = scope.read(currentTravelProvider)!;
    final day = travel.trips.single;
    await scope
        .read(currentTravelProvider.notifier)
        .updateDayTimes(
          travelId: travel.id,
          tripId: day.id,
          expected: {for (final place in day.places) place.id: place.visitTime},
          changes: {day.places.first.id: '10:15'},
        );
    await t.pumpAndSettle();
    expect(apply, findsNothing);
    expect(find.text('먼 카페'), findsOneWidget);
  });
  testWidgets('위치 권한이 없어도 원래 일정과 길찾기는 유지한다', (t) async {
    await screen(t, () async => throw TripLocationError.denied);
    await tap(t, find.byKey(const ValueKey('go-here')));
    expect(find.textContaining('위치 접근을 허용'), findsOneWidget);
    expect(find.byKey(const ValueKey('go-directions')), findsOneWidget);
    expect(find.byKey(const ValueKey('go-apply')), findsNothing);
  });
}
