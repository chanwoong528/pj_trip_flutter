import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/course_plan.dart';
import 'package:pj_trip/domain/day_plan.dart';
import 'package:pj_trip/domain/day_route.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/route_schedule.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/domain/trip_pace.dart';
import 'package:pj_trip/domain/visit_time.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const data = <(String, double, String?, int)>[
  ('호텔', 129.110, '09:00', 10),
  ('커피 픽업', 129.120, null, 10),
  ('예약 장소', 129.112, '10:00', 15),
  ('미술관', 129.111, null, 90),
  ('점심', 129.123, '13:00', 60),
];
final points = [for (final d in data) GeoPoint(35.16, d.$2)];
final stops = [
  for (final (i, d) in data.indexed)
    CourseStop(
      NewPlace.manualPin(
        lat: points[i].lat,
        lng: points[i].lng,
        userLabel: d.$1,
      ),
      time: d.$3,
      plan: StopPlan(stay: d.$4),
    ),
];
final schedule = RouteSchedule(
  points: points,
  ids: [0, 1, 2, 3, 4],
  anchors: [for (final d in data) visitMinutes(d.$3)],
  stays: [for (final d in data) d.$4],
);

void main() {
  test('마지막 장소에서 자정을 넘겨 머무는 일정은 적용할 수 없다', () {
    DayPace ending(int stay) => evaluatePace(
      anchors: [1410, null],
      stays: [10, stay],
      legs: const [TravelLeg(TravelMode.walk, 10, DurationSource.entered)],
      first: 1410,
      buffer: 10,
    );
    expect(ending(10).canApply, isTrue);
    final late = ending(15);
    expect(late.stops.last.arrival, 1430);
    expect(late.stay, 25);
    expect(late.finish, 1445);
    expect(late.overflows, isTrue);
    expect(late.canApply, isFalse);
  });
  test('숙소 체크인과 체류는 아침 출발에 적용하지 않는다', () {
    final reference = [
      stops.first
          .withTime(null)
          .withPlan(const StopPlan(open: 900, close: 1200, stay: 40)),
      stops[1].withTime('08:30'),
    ];
    final result = compareCourseOrder(reference, points.take(2).toList(), [
      0,
      1,
      0,
    ], hotel: 0);
    final pace = result.after!;
    expect(pace.stops.first.start, lessThan(500));
    expect(pace.stops[1].margin, 10);
    expect(pace.stops.last.start, 900);
    expect(pace.hasBuffer, isTrue);
  });
  test('직선 최단은 44분 늦는다. 예약 유지와 10분 여유를 만족하는 더 짧은 길을 찾는다', () {
    const locked = {0, 2, 4};
    final shortest = planDayRoute(points, lockedIndices: locked);
    expect(shortest.order, [0, 3, 2, 1, 4]);
    expect(schedule.evaluate(shortest.order).stops[2].margin, -44);
    expect(schedule.compare(locked: locked).route.changed, isFalse);
    final safe = schedule.compare(locked: locked, flexibleTimes: {2, 4});
    expect(safe.route.order, [0, 2, 3, 1, 4]);
    expect(safe.after!.stops[1].arrival, 553);
    expect(safe.after!.hasBuffer, isTrue);
    expect(safe.route.afterMeters, closeTo(1364, 10));
    final proposal = planCourseDays(stops: stops, points: points, days: 1)!;
    expect(proposal.days.single, safe.route.order);
    expect(proposal.conflicts, isEmpty);
  });
  test('휴무, 개점 대기, 예약보다 늦게 여는 곳, 마감과 교통편 여유를 구분한다', () {
    DayPace run(int? weekday, int? booked, {int deadline = 705}) =>
        evaluatePace(
          stays: [10, 45, 0],
          anchors: [540, booked, null],
          legs: List.filled(
            2,
            const TravelLeg(TravelMode.walk, 15, DurationSource.entered),
          ),
          first: 540,
          buffer: 10,
          limits: PaceLimits(
            weekday: weekday,
            deadline: deadline,
            windows: const [
              StopPlan(),
              StopPlan(open: 645, close: 690, closed: 1),
              StopPlan(),
            ],
          ),
        );
    expect(run(1, null).hours[1], HoursIssue.closed);
    expect(run(null, null).uncheckedDays, isTrue);
    expect(run(2, 600).hours[1], HoursIssue.beforeOpening);
    expect(run(2, 650).hours[1], HoursIssue.afterClosing);
    expect(run(2, null).stops[1].start, 645);
    expect(run(2, null).canApply, isTrue);
    expect(run(2, null, deadline: 695).deadlineMargin, -10);
    expect(run(2, null, deadline: 695).canApply, isFalse);
  });
  test('첫 예약에 이미 늦으면 시간을 되감지 않는다', () {
    final pace = evaluatePace(
      anchors: [540, null],
      stays: [10, 0],
      legs: const [TravelLeg(TravelMode.walk, 20, DurationSource.entered)],
      first: 540,
      buffer: 10,
      limits: const PaceLimits(notBefore: 560),
    );
    expect(pace.stops.first.margin, -20);
    expect(pace.stops.last.start, 590);
    expect(pace.canApply, isFalse);
  });
  test('수동 구간은 방향을 지키고 자동 조회한 시간을 저장하거나 대중교통을 도보로 바꾸지 않는다', () {
    final plan = DayPlan(
      legs: {
        (1, 2): (mode: TravelMode.drive, minutes: 13),
        (2, 3): (mode: TravelMode.transit, minutes: null),
      },
    );
    final view = RouteSchedule(
      points: points.take(3).toList(),
      ids: [1, 2, 3],
      anchors: [540, null, 700],
      stays: [10, 0, 0],
      settings: plan,
    );
    expect(view.leg(0, 1)!.minutes, 13);
    expect(view.leg(1, 0)!.source, DurationSource.walkingEstimate);
    expect(view.leg(1, 2), isNull);
    expect(view.evaluate([0, 1, 2]).canApply, isFalse);
    final compare = view.compare(locked: {0});
    expect(compare.route.changed, isFalse);
    expect(compare.after!.missing, 1);
  });
  test('이른 예약이면 첫 출발을 역산하지만 직접 입력한 시작은 바꾸지 않는다', () {
    RouteSchedule schedule(int? begin) => RouteSchedule(
      ids: [1, 2],
      points: points.take(2).toList(),
      anchors: [null, 510],
      stays: [20, 0],
      settings: DayPlan(
        first: begin,
        legs: {(1, 2): (mode: TravelMode.drive, minutes: 25)},
      ),
    );
    final early = schedule(null).evaluate([0, 1]);
    expect(early.stops.first.start, 455);
    expect(early.stops.last.margin, 10);
    expect(early.hasBuffer, isTrue);
    expect(schedule(540).evaluate([0, 1]).late, 1);
  });
  test('첫 지각의 예외는 뒤 예약과 영업 종료에 적용하지 않는다', () {
    DayPace pace(int? later, {int? close}) => evaluatePace(
      anchors: [540, later],
      stays: [10, 0],
      legs: const [TravelLeg(TravelMode.walk, 20, DurationSource.entered)],
      first: 540,
      buffer: 10,
      limits: PaceLimits(
        notBefore: 560,
        allowLateStart: true,
        windows: [
          StopPlan(close: close),
          const StopPlan(),
        ],
      ),
    );
    expect(pace(null).canApply, isTrue);
    expect(pace(null).startDelay, 20);
    expect(pace(582).canApply, isFalse);
    expect(pace(null, close: 550).canApply, isFalse);
  });
  test('예정일을 지정하면 거리가 가까워도 다른 날로 넘어가지 않는다', () {
    final days = planCourseDays(
      stops: stops,
      points: points,
      days: 2,
      fixedDays: {2: 2},
    )!.days;
    expect(days.last, contains(2));
    expect(days.expand((e) => e), unorderedEquals([0, 1, 2, 3, 4]));
  });
  group('기기 보관', () {
    late TravelRepository repo;
    late int id;
    setUp(() async {
      sqfliteFfiInit();
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        inMemoryDatabasePath,
        options: AppDatabase.openOptions,
      );
      addTearDown(db.close);
      repo = TravelRepository(db);
      id = await repo.createFromCourse(
        travelName: '부산',
        destination: const PlaceCandidate(
          title: '부산',
          address: '',
          lat: 35.16,
          lng: 129.11,
        ),
        dayCount: 2,
        course: TravelCourse(
          title: '일정',
          city: '부산',
          days: [CourseDay(1, stops)],
        ),
      );
    });
    test('마감이 있는 날은 단일 장소와 여러 후보를 마지막 목적지 앞에 넣고 예약을 지킨다', () async {
      final initial = (await repo.getTravel(id))!.trips.first;
      final last = initial.places.last;
      await repo.saveSchedule(
        initial,
        initial.copyWith(
          plan: DayPlan(stops: initial.plan.stops, end: 810, reserve: 15),
        ),
      );
      await repo.addPlace(initial.id, NewPlace.nameOnly('약국'));
      final updated = (await repo.getTravel(id))!.trips.first;
      expect(updated.places.last.id, last.id);
      expect(updated.places[4].userLabel, '약국');
      await repo.appendCourseDay(
        travelId: id,
        tripId: initial.id,
        day: CourseDay(1, [
          CourseStop(NewPlace.nameOnly('빵집')),
          CourseStop(NewPlace.nameOnly('서점')),
        ]),
      );
      final day = (await repo.getTravel(id))!.trips.first;
      expect(day.places.map((p) => p.placeOrder), List.generate(8, (i) => i));
      expect(day.places.skip(4).map((p) => p.userLabel), [
        '약국',
        '빵집',
        '서점',
        '점심',
      ]);
      expect(day.places.last.id, last.id);
      expect(day.places.last.appointment, '13:00');
      expect(day.plan.stop(last.id).stay, 60);
      expect(day.plan.deadline, 795);
    });
    test('기기 안에서 복사 시 날짜와 구간 설정을 새 ID로 바꾸고 제외·재연결한 구간은 쓰지 않는다', () async {
      final original = (await repo.getTravel(id))!;
      final d = original.trips.first;
      final a = d.places[0].id, b = d.places[1].id;
      final plan = DayPlan(
        first: 500,
        end: 850,
        reserve: 40,
        buffer: 15,
        stops: d.plan.stops,
        legs: {(a, b): (mode: TravelMode.transit, minutes: 15)},
      );
      await repo.saveSchedule(d, d.copyWith(plan: plan));
      final saved = (await repo.getTravel(id))!;
      final copy = TravelCourse.fromTravel(saved, saved.trips, (i) => '장소 $i');
      final source = copy.days.single;
      expect(source.schedule.legs[(0, 1)]?.minutes, 15);
      final reordered = source.project(
        [1, 0, 4],
        [source.stops[1], source.stops[0], source.stops[4]],
      );
      expect(reordered.schedule.legs[(1, 0)]?.minutes, 15);
      expect(reordered.schedule.deadline, 810);
      final short = source.project(
        [0, 1],
        [source.stops.first, CourseStop(NewPlace.nameOnly('새 장소'))],
      );
      expect(short.schedule.legs, isEmpty);
      expect(short.schedule.deadline, isNull);
      final newId = await repo.createFromCourse(
        travelName: '복사',
        destination: copy.localCity!,
        course: copy,
      );
      final restored = (await repo.getTravel(newId))!.trips.single;
      expect(
        restored
            .plan
            .legs[(restored.places[0].id, restored.places[1].id)]
            ?.minutes,
        15,
      );
      expect(restored.plan.stop(restored.places[0].id).stay, 10);
      expect(restored.plan.first, 500);
      expect(restored.plan.buffer, 15);
      expect(restored.plan.deadline, 810);
      expect(restored.places.first.id, isNot(a));
    });
    test('계산 입력과 시각의 원자적 보존·복원, 위치 재연결과 변경 감시', () async {
      final d = (await repo.getTravel(id))!.trips.first;
      final a = d.places[0].id, b = d.places[1].id;
      expect(d.plan.stop(a).stay, 10);
      final plan = DayPlan(
        first: 500,
        end: 800,
        reserve: 20,
        buffer: 15,
        stops: {
          ...d.plan.stops,
          b: const StopPlan(stay: 25, open: 550, close: 800, closed: 8),
        },
        legs: {(a, b): (mode: TravelMode.transit, minutes: 16)},
      );
      final result = d
          .withVisitTimes({b: '09:26'}, estimates: {b})
          .copyWith(plan: plan);
      await repo.saveSchedule(d, result);
      final saved = (await repo.getTravel(id))!.trips.first;
      expect(saved.sameRoute(result), isTrue);
      await expectLater(repo.saveSchedule(d, d), throwsA(isA<StaleDayTimes>()));
      await repo.saveSchedule(result, d);
      expect((await repo.getTravel(id))!.trips.first.sameRoute(d), isTrue);
      await repo.saveSchedule(d, result);
      final backup =
          jsonDecode(jsonEncode(await repo.exportBackup()))
              as Map<String, dynamic>;
      await repo.importBackup(backup);
      final copy = (await repo.getTravels()).first.trips.first;
      expect(copy.id, isNot(d.id));
      final ca = copy.places[0].id, cb = copy.places[1].id;
      expect(copy.plan.legs[(ca, cb)], plan.legs[(a, b)]);
      expect(copy.plan.stop(cb), plan.stop(b));
      expect(copy.plan.deadline, 780);
      expect(copy.plan.buffer, 15);
      expect(copy.places[1].timeEstimated, isTrue);
      await repo.relinkPlace(a, NewPlace.manualPin(lat: 35.16, lng: 129.13));
      expect((await repo.getTravel(id))!.trips.first.plan.legs, isEmpty);
      await repo.movePlace(b, (await repo.getTravel(id))!.trips.last.id);
      expect((await repo.getTravel(id))!.trips.last.plan.stop(b), plan.stop(b));
    });
    test('잘못된 백업의 시간과 장소 번호가 기존 행을 건드리지 못한다', () async {
      for (final bad in [
        {'end': 30, 'reserve': 90},
        {
          'legs': [
            {'from': 0, 'to': 8, 'mode': 'walk', 'minutes': 1},
          ],
        },
        {
          'legs': [
            {'from': 0, 'to': 1, 'mode': 'drive', 'minutes': -3},
          ],
        },
        {
          'stops': [
            {'index': 1, 'open': 720, 'close': 700},
          ],
        },
        {
          'stops': [
            {'index': 1, 'closed': 128},
          ],
        },
      ]) {
        final b =
            jsonDecode(jsonEncode(await repo.exportBackup()))
                as Map<String, dynamic>;
        b['travels'][0]['trips'][0]['plan'] = bad;
        await expectLater(repo.importBackup(b), throwsFormatException);
        expect(await repo.getTravels(), hasLength(1));
      }
    });
  });
}
