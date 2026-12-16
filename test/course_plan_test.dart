import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/constant/example_course.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/course_plan.dart';
import 'package:pj_trip/domain/day_plan.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_course_plan.dart';
import 'package:pj_trip/services/course_matcher.dart';
import 'package:pj_trip/services/course_reader.dart';
import 'package:pj_trip/services/service_search.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:pj_trip/store/pods_place_view.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const city = PlaceCandidate(
  title: '부산',
  address: '',
  lat: 35.1798,
  lng: 129.075,
);
final busan = busanExampleCourse('ko');
final names = readPlaceList(
  busan.stops
      .map((s) => [if (s.time != null) s.time!, s.name].join(' '))
      .join('\n'),
);

class _FakeSearch extends ServiceSearch {
  _FakeSearch() : super(kakaoRestApiKey: 'fixture');
  final queries = <String>[];
  Completer<List<PlaceCandidate>>? waiting;
  @override
  Future<List<PlaceCandidate>> searchKakao(
    String query, {
    KakaoSearchOptions options = const KakaoSearchOptions(),
  }) async {
    queries.add(query);
    expect(options.centerLat, city.lat);
    expect(options.radiusMeters, 20000);
    if (waiting != null) return waiting!.future;
    if (query == '없음') return [];
    return [
      for (var i = 0; i < (query == '카페' ? 2 : 1); i++)
        PlaceCandidate(
          title: query,
          address: '주소 $i',
          lat: 35.17,
          lng: 129.09 + i * .001,
          provider: PlaceProvider.kakao,
          providerPlaceId: '${queries.length}$i',
        ),
    ];
  }
}

Future<void> _screen(
  WidgetTester t,
  TravelCourse input,
  ServiceSearch service,
  ValueChanged<TravelCourse?> onResult, {
  List<ModelTravel> saved = const [],
  int days = 1,
  int first = 1,
  DateTime? date,
}) async {
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        serviceSearchProvider.overrideWithValue(service),
        travelListProvider.overrideWith((ref) async => saved),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => onResult(
                await planCourse(
                  context,
                  course: input,
                  city: city,
                  initialDays: days,
                  firstDayNumber: first,
                  startDate: date,
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<TravelRepository> _repo() async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfiNoIsolate.openDatabase(
    inMemoryDatabasePath,
    options: AppDatabase.openOptions,
  );
  addTearDown(db.close);
  return TravelRepository(db);
}

void main() {
  final monday = DateTime(2026, 12, 14);
  // 월요일은 화요일에만 문을 여는 장소를, 화요일은 월요일 휴무인 곳을,
  // 수요일은 화요일 휴무인 곳을 배정받는다. 세 곳을 돌려야 모두 방문할 수 있다.
  final weekly = [
    for (var i = 0; i < 6; i++)
      CourseStop(
        NewPlace.manualPin(
          lat: 35.16,
          lng: 129.1 + (i ~/ 2) * .01 + i % 2 * .001,
          userLabel: '장소 $i',
        ),
        time: i.isEven ? '09:00' : null,
        plan: StopPlan(closed: i.isEven ? 0 : const [5, 1, 2][i ~/ 2]),
      ),
  ];
  final coords = weekly.map((e) => e.place.pin).toList();
  test('고정 예약을 그대로 두고 세 일차의 정기 휴무를 함께 피한다', () {
    final earlier = planCourseDays(stops: weekly, points: coords, days: 3)!;
    expect(earlier.uncheckedDays, isTrue);
    expect(earlier.adjustedForHours, isFalse);
    expect(earlier.days, [
      [0, 1],
      [2, 3],
      [4, 5],
    ]);
    final changed = planCourseDays(
      stops: weekly,
      points: coords,
      days: 3,
      startDate: monday,
    )!;
    expect(changed.days, [
      [0, 5],
      [2, 1],
      [4, 3],
    ]);
    expect(changed.conflicts, isEmpty);
    expect(changed.adjustedForHours, isTrue);
    final locked = planCourseDays(
      stops: weekly,
      points: coords,
      days: 3,
      startDate: monday,
      fixedDays: {1: 1},
    )!;
    expect(locked.conflicts, [1]);
    expect(locked.days.first, [0, 1]);
    expect(locked.adjustedForHours, isFalse);
  });

  test('월~수 영업 여부 512가지에서 가능한 배치가 있으면 예약을 유지하고 휴무를 모두 피한다', () {
    for (var mask = 0; mask < 512; mask++) {
      final places = [
        for (final (i, stop) in weekly.indexed)
          if (i.isEven)
            stop
          else
            stop.withPlan(StopPlan(closed: (mask >> (3 * (i ~/ 2))) & 7)),
      ];
      bool open(int i, int day) => !places[i * 2 + 1].plan.isClosed(day);
      // 세 자리에 들어갈 수 있는 여섯 순서를 전부 대조한다.
      var possible = false;
      for (var i = 0; i < 3; i++) {
        for (var j = 0; j < 3; j++) {
          if (i != j && open(i, 1) && open(j, 2) && open(3 - i - j, 3)) {
            possible = true;
          }
        }
      }
      final result = planCourseDays(
        stops: places,
        points: coords,
        days: 3,
        startDate: monday,
      )!;
      expect(result.days.map((d) => d.first), [0, 2, 4], reason: 'mask=$mask');
      expect(
        result.days.map((d) => d.last),
        unorderedEquals([1, 3, 5]),
        reason: 'mask=$mask',
      );
      expect(result.conflicts.isEmpty, possible, reason: 'mask=$mask');
    }
  });

  test('휴무일을 피하면 다른 날 영업이 끝나는 경우에는 원래 충돌을 표시한다', () {
    final limited = [...weekly];
    limited[1] = limited[1].withPlan(const StopPlan(closed: 5, close: 571));
    final result = planCourseDays(
      stops: limited,
      points: coords,
      days: 3,
      startDate: monday,
    )!;
    expect(result.adjustedForHours, isFalse);
    expect(result.conflicts, [1]);
    expect(result.days, [
      [0, 1],
      [2, 3],
      [4, 5],
    ]);
  });

  testWidgets('후보를 여행 중간부터 배치하면 실제 일차와 날짜를 표시하고 휴무일을 피한다', (t) async {
    final course = TravelCourse(
      title: '휴무일',
      city: '부산',
      days: [CourseDay(1, weekly)],
    );
    TravelCourse? result;
    await _screen(
      t,
      course,
      ServiceSearch(),
      (v) => result = v,
      days: 3,
      first: 2,
      date: monday,
    );
    await _tap(t, 'plan-order');
    expect(find.textContaining('정기 휴무를 피해'), findsOneWidget);
    final preview = find.byKey(const ValueKey('day-preview-0'));
    await t.scrollUntilVisible(
      preview,
      160,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.descendant(of: preview, matching: find.textContaining('2일차 · ')),
      findsOneWidget,
    );
    await _tap(t, 'batch-apply');
    expect(result!.days.first.number, 1);
    expect(result!.days.first.stops.map((s) => s.name), ['장소 0', '장소 5']);
  });
  testWidgets('예약 충돌은 저장 전에 명시적으로 다시 확인한다', (t) async {
    final places = busan.stops.take(2).toList();
    final course = TravelCourse(
      title: '여행',
      city: '부산',
      days: [
        CourseDay(1, [
          places.first.withTime('09:30'),
          places.last.withTime('09:31'),
        ]),
      ],
    );
    TravelCourse? result;
    await _screen(t, course, ServiceSearch(), (v) => result = v);
    await _tap(t, 'plan-order');
    await _tap(t, 'batch-apply');
    await _tap(t, 'plan-continue');
    expect(result, isNull);
    await _tap(t, 'batch-apply');
    await _tap(t, 'plan-order-only');
    expect(result!.stops.map((s) => s.time), ['09:30', '09:31']);
  });
  test('시간과 첫 장소 보호, 숙소는 매일 왕복, 위치를 모르는 경우 추정하지 않음', () {
    final stops = busan.stops.toList();
    final points = stops.map((s) => s.place.pin).toList();
    final one = planCourseDays(stops: stops, points: points, days: 1)!;
    final singles = planCourseDays(
      stops: stops,
      points: points,
      days: points.length,
    )!;
    expect(singles.days.every((d) => d.length == 1), isTrue);
    expect(singles.meters, 0);
    expect(one.meters, closeTo(13261.62, .1));
    expect(one.days.single.first, 0);
    expect(one.days.single.sublist(4), [4, 5]);
    expect(
      planCourseDays(stops: stops, points: points, days: 2, hotel: 0),
      isNull,
    );
    final split = planCourseDays(
      stops: stops,
      points: points,
      days: 2,
      hotel: 1,
    )!;
    for (final day in split.days) {
      expect(day.first, 1);
      expect(day.last, 1);
    }
    expect(
      split.days.expand((g) => g).where((i) => i != 1),
      unorderedEquals([0, 2, 3, 4, 5]),
    );
    points[3] = null;
    expect(planCourseDays(stops: stops, points: points, days: 2), isNull);
  });
  test('섞인 두 동네를 인접한 두 코스로 나누고 중복 이름도 보존', () {
    final stops = List.generate(6, (i) => CourseStop(NewPlace.nameOnly('카페')));
    final plan = planCourseDays(
      stops: stops,
      points: List.generate(
        6,
        (i) => GeoPoint(35.0, 129.0 + i % 2 * .12 + i * .001),
      ),
      days: 2,
    )!;
    expect(plan.days.first, unorderedEquals([0, 2, 4]));
    expect(plan.days.last, unorderedEquals([1, 3, 5]));
  });
  test('장소 200개를 나눠도 같은 좌표·예약 시각·원래 첫 장소와 모든 일차를 보존한다', () {
    final stops = List.generate(
      maxCourseStops,
      (i) => CourseStop(
        NewPlace.nameOnly('카페 $i'),
        time: i % 11 == 2 ? '13:10' : null,
      ),
    );
    final points = List.generate(
      stops.length,
      (i) => GeoPoint(35.0 + i % 10 * .01, 129.0 + i % 3 * .02),
    );
    for (final n in [2, 7, 30]) {
      final result = planCourseDays(stops: stops, points: points, days: n)!;
      final flat = result.days.expand((d) => d).toList();
      expect(result.days.length, n);
      expect(result.days.every((d) => d.isNotEmpty), isTrue);
      expect(flat, unorderedEquals(List.generate(stops.length, (i) => i)));
      expect(flat.first, 0);
      for (final (i, stop) in stops.indexed) {
        if (stop.appointment != null) expect(flat[i], i);
      }
      expect(result.meters.isFinite, isTrue);
    }
  });

  test('지역 밖, 동명 지점, 다른 공급자 후보를 자동 선택하지 않는다', () async {
    final matcher = CourseMatcher(city, _FakeSearch(), 'ko');
    expect(matcher.suggest('카페', await matcher.find('카페')), isNull);
    expect(matcher.suggest('해운대역', await matcher.find('해운대역')), isNotNull);
    for (final suffix in ['해운대점', ' (본점)', '2호점']) {
      final candidates = [
        ...await matcher.find('카페봄'),
        ...await matcher.find('카페봄$suffix'),
      ];
      expect(matcher.suggest('카페봄', candidates), isNull);
    }
    final wrong = MatchOption(link: NewPlace.manualPin(lat: 37.5, lng: 127));
    expect(matcher.suggest('숙소', [wrong]), isNull);
  });
  testWidgets('이전 여행을 이용해 이름 6곳과 시각 3개에서 지도 링크 6개와 최적화 복원', (t) async {
    final repo = await _repo();
    await repo.createFromCourse(
      travelName: '지난 여행',
      destination: city,
      course: busan,
    );
    final saved = await repo.getTravels();
    TravelCourse? value;
    await _screen(
      t,
      names,
      ServiceSearch(),
      (result) => value = result,
      saved: saved,
    );
    expect(find.text('길찾기 0/6곳'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('review-saved')));
    await t.pumpAndSettle();
    await _tap(t, 'connect-reviewed');
    expect(find.text('길찾기 6/6곳'), findsOneWidget);
    await _tap(t, 'plan-order');
    expect(find.textContaining('17.97 km → 13.26 km'), findsOneWidget);
    await _tap(t, 'batch-apply');
    expect(value!.stops.map((s) => s.time).nonNulls, [
      '09:00',
      '15:30',
      '18:30',
    ]);
    final id = await repo.createFromCourse(
      travelName: '이번 여행',
      destination: city,
      course: value!,
    );
    final preview = buildItineraryPreview(
      travel: (await repo.getTravel(id))!,
      dayLabel: (i) => '$i일차',
      placeLabel: (i) => '장소 $i',
      localeName: 'ko',
      useDirections: true,
    );
    expect(preview.missingLinks, isEmpty);
    expect(
      'https://map.kakao.com/link/to/'.allMatches(preview.text),
      hasLength(6),
    );
  });
  testWidgets('검색은 누를 때 한 번씩, 동명 지점 직접 선택, 응답 좌표는 저장하지 않음', (t) async {
    final service = _FakeSearch();
    TravelCourse? value;
    await _screen(
      t,
      readPlaceList('09:00 해운대역\n카페\n없음\n해운대역'),
      service,
      (v) => value = v,
    );
    expect(service.queries, isEmpty);
    await _tap(t, 'batch-find');
    expect(service.queries, ['해운대역', '카페', '없음']);
    expect(find.text('길찾기 2/4곳'), findsOneWidget);
    await _tap(t, 'batch-row-1');
    await _tap(t, 'match-option-1');
    await _tap(t, 'batch-apply');
    final stops = value!.stops.toList();
    expect(stops.first.time, '09:00');
    expect(stops[1].place.providerPlaceId, '21');
    expect(stops[2].linked, isFalse);
    for (final stop in stops) {
      expect(stop.place.pin, isNull);
      expect(
        stop.place.toLinkColumns().values.toString(),
        isNot(contains('주소')),
      );
    }
  });
  testWidgets('검색 결과가 있어도 직접 지점을 지정하고 뒤로 가기 전에 선택을 보호한다', (t) async {
    TravelCourse? course;
    await _screen(t, readPlaceList('카페'), _FakeSearch(), (v) => course = v);
    await _tap(t, 'batch-find');
    await _tap(t, 'batch-row-0');
    expect(find.byType(BotSheetFrame), findsOneWidget);
    expect(find.byKey(const ValueKey('pick-pin')), findsOneWidget);
    await _tap(t, 'paste-pin');
    final input = find.byKey(const ValueKey('pin-input'));
    await t.enterText(input, '48.8, 2.3');
    await _tap(t, 'pin-confirm');
    expect(input, findsOneWidget);
    await t.enterText(input, '35.17, 129.10');
    await _tap(t, 'pin-confirm');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await t.tap(find.text('계속 편집'));
    await t.pumpAndSettle();
    await _tap(t, 'batch-apply');
    expect(course!.stops.single.place.pin, const GeoPoint(35.17, 129.10));
  });

  testWidgets('중지 후 도착한 응답은 화면과 다음 요청을 바꾸지 않음', (t) async {
    final service = _FakeSearch()..waiting = Completer();
    await _screen(t, names, service, (_) {});
    final button = find.byKey(const ValueKey('batch-find'));
    await t.tap(button);
    await t.pump();
    await t.tap(button);
    await t.pump();
    service.waiting!.complete([]);
    await t.pumpAndSettle();
    expect(service.queries, hasLength(1));
    expect(find.text('길찾기 0/6곳'), findsOneWidget);
  });
  test('일괄 위치 연결은 이름이 바뀌면 전부 롤백한다', () async {
    final repo = await _repo();
    final id = await repo.createFromCourse(
      travelName: 'A',
      destination: city,
      course: names,
    );
    final day = (await repo.getTravel(id))!.trips.single;
    final edits = {
      for (final (i, p) in day.places.indexed)
        p.id: busan.days.first.stops[i].place,
    };
    await repo.updatePlaceLabel(day.places.last.id, '바뀐 장소');
    await expectLater(
      repo.connectMissingPlaces(travelId: id, expected: day, links: edits),
      throwsA(isA<StaleDayRoute>()),
    );
    final changed = (await repo.getTravel(id))!.trips.single;
    expect(changed.places.every((p) => p.pin == null), isTrue);
    await repo.connectMissingPlaces(
      travelId: id,
      expected: changed,
      links: edits,
    );
    final updated = (await repo.getTravel(id))!.trips.single;
    expect(updated.places.last.userLabel, '바뀐 장소');
    expect(updated.places.every((p) => p.pin != null), isTrue);
    expect(updated.places.first.visitTime, '09:00');
  });
}
