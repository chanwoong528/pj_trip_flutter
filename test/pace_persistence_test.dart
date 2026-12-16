import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/day_timing.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/route_advice.dart';
import 'package:pj_trip/domain/trip_pace.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_day_timing.dart';
import 'package:pj_trip/services/course_reader.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<TravelRepository> repository() async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfiNoIsolate.openDatabase(
    inMemoryDatabasePath,
    options: AppDatabase.openOptions,
  );
  addTearDown(db.close);
  return TravelRepository(db);
}

const city = PlaceCandidate(title: '부산', address: '', lat: 35.17, lng: 129.10);
Future<ModelTravel> create(TravelRepository repo) async {
  final id = await repo.createFromCourse(
    travelName: '약속',
    destination: city,
    dayCount: 2,
    course: readPlaceList('09:00 숙소\n카페\n10:10 기차'),
  );
  return (await repo.getTravel(id))!;
}

void main() {
  testWidgets('체류·이동·휴무와 예상 시각을 검토한 뒤 저장하고 원래 상태로 한 번에 복원한다', (t) async {
    t.view.physicalSize = const Size(350, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final repo = await repository();
    final travel = await create(repo);
    final day = travel.trips.first;
    final middle = day.places[1].id;
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    Future<void> key(String k) => tap(find.byKey(ValueKey(k)));
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDayTiming(
                context,
                travel: travel,
                tripId: day.id,
                onSave: repo.updateDayTimes,
                onSchedule: repo.saveSchedule,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tap(find.text('open'));
    await key('time-by-legs');
    for (final input in {
      'pace-leg-0': '5',
      'pace-leg-1': '5',
      'pace-stay-1': '10',
    }.entries) {
      await key(input.key);
      await t.enterText(find.byKey(const ValueKey('pace-input')), input.value);
      await key('pace-confirm');
    }
    await key('pace-hours-1');
    await key('closed-0');
    await key('hours-apply');
    await key('pace-apply');
    expect(
      (await repo.getTravel(travel.id))!.trips.first.sameRoute(day),
      isTrue,
    );
    await tap(find.text('시간표와 설정 저장'));
    final saved = (await repo.getTravel(travel.id))!.trips.first;
    expect(saved.places[1].visitTime, '09:35');
    expect(saved.places[1].timeEstimated, isTrue);
    expect(saved.plan.stop(middle).stay, 10);
    expect(saved.plan.stop(middle).isClosed(1), isTrue);
    expect(saved.plan.legs[(day.places.first.id, middle)]!.minutes, 5);
    expect(saved.places.last.visitTime, '10:10');
    await tap(find.text('저장 전 상태로 복원'));
    await tap(find.text('저장 전 상태로 복원').last);
    expect(
      (await repo.getTravel(travel.id))!.trips.first.sameRoute(day),
      isTrue,
    );
  });

  test('장소 삭제·이동·드래그 이후 남은 예상 시각만 다시 비운다', () async {
    final repo = await repository();
    for (final action in ['move', 'detail', 'delete', 'reorder']) {
      final id = await repo.createFromCourse(
        travelName: '편집',
        destination: city,
        dayCount: 2,
        course: readPlaceList('09:00 역\n≈ 09:42 카페\n≈ 10:16 시장\n11:00 예약'),
      );
      final trip = (await repo.getTravel(id))!;
      final day = trip.trips.first, next = trip.trips.last;
      final cafe = day.places[1];
      switch (action) {
        case 'move':
          await repo.movePlace(cafe.id, next.id);
        case 'detail':
          await repo.savePlaceEdit(
            cafe.id,
            memo: '메모',
            visitTime: cafe.visitTime,
            userLabel: cafe.userLabel,
            tripId: next.id,
          );
        case 'delete':
          await repo.deletePlace(cafe.id);
        case 'reorder':
          await repo.reorderPlaces([
            day.places.first.id,
            day.places[2].id,
            cafe.id,
            day.places.last.id,
          ]);
      }
      final after = (await repo.getTravel(id))!;
      expect(after.trips.first.places.first.visitTime, '09:00');
      expect(after.trips.first.places.last.visitTime, '11:00');
      expect(
        after.trips.expand((d) => d.places).any((p) => p.timeEstimated),
        isFalse,
      );
      if (action == 'detail' || action == 'move') {
        expect(after.trips.last.places.single.visitTime, isNull);
        if (action == 'detail') {
          expect(after.trips.last.places.single.memo, '메모');
        }
      }
    }
  });
  test('자동 시각만 다시 계산하며 고정·취소·공유·백업·순서 복원에 출처가 남는다', () async {
    final repo = await repository();
    final trip = await create(repo);
    final day = trip.trips.first;
    final cafe = day.places[1].id;
    final draft = DayTiming(day);
    expect(draft.applyPace({cafe: '09:45'}), isTrue);
    expect(draft.estimates, {cafe});
    expect(draft.applyPace({cafe: '09:42'}), isTrue);
    draft.toggleLock(cafe);
    expect(draft.estimates, isEmpty);
    draft.undo();
    expect(draft.estimates, {cafe});
    expect(draft.values[cafe], '09:42');
    await repo.updateDayTimes(
      travelId: trip.id,
      tripId: day.id,
      expected: draft.original,
      changes: draft.changes,
      estimates: draft.estimates,
      expectedEstimates: draft.originalEstimates,
    );
    final refreshed = (await repo.getTravel(trip.id))!;
    final updated = refreshed.trips.first;
    expect(updated.places[1].timeEstimated, isTrue);
    expect(routeLocks(updated.places), {0, 2});
    final text = buildItineraryText(
      travel: refreshed,
      dayLabel: (n) => '$n일차',
      placeLabel: (n) => '$n',
      localeName: 'ko',
    );
    expect(text, contains('≈ 09:42 카페'));
    final course = readSharedCourse(text);
    expect(course.stops.elementAt(1).estimated, isTrue);
    expect(course.stops.elementAt(1).time, '09:42');
    await repo.importBackup(await repo.exportBackup());
    expect(
      (await repo.getTravels())
          .singleWhere((item) => item.id != trip.id)
          .trips
          .first
          .places[1]
          .timeEstimated,
      isTrue,
    );
    final order = updated.reordered([
      updated.places[0],
      updated.places[2],
      updated.places[1],
    ]);
    await repo.applyDayRoute(
      travelId: trip.id,
      expected: updated,
      orderedIds: order.places.map((p) => p.id).toList(),
      estimates: {},
    );
    final moved = (await repo.getTravel(trip.id))!.trips.first;
    expect(moved.places.map((p) => p.visitTime), ['09:00', '10:10', null]);
    await repo.applyDayRoute(
      travelId: trip.id,
      expected: moved,
      orderedIds: updated.places.map((p) => p.id).toList(),
      estimates: {cafe: '09:42'},
    );
    final restored = (await repo.getTravel(trip.id))!.trips.first;
    expect(restored.sameRoute(updated), isTrue);
    final manual = DayTiming(restored);
    manual.setTime(cafe, '09:42');
    expect(manual.hasChanges, isTrue);
    expect(manual.estimates, isEmpty);
    await repo.updateDayTimes(
      travelId: trip.id,
      tripId: day.id,
      expected: manual.original,
      changes: manual.changes,
      estimates: manual.estimates,
      expectedEstimates: manual.originalEstimates,
    );
    await expectLater(
      repo.updateDayTimes(
        travelId: trip.id,
        tripId: day.id,
        expected: manual.original,
        changes: {cafe: '09:43'},
        estimates: {cafe},
        expectedEstimates: {cafe},
      ),
      throwsA(isA<StaleDayTimes>()),
    );
    expect(
      (await repo.getTravel(trip.id))!.trips.first.places[1].appointment,
      '09:42',
    );
  });

  test('다음 날 수정 이후에는 미루기와 되돌리기를 각각 원자적으로 거절한다', () async {
    final repo = await repository();
    final trip = await create(repo);
    final day = trip.trips.first, next = trip.trips.last;
    expect(next.places, isEmpty);
    final move = PaceMove.preview(from: day, next: next, index: 1, times: {})!;
    expect(
      PaceMove.preview(from: day, next: next, index: 0, times: {}),
      isNull,
    );
    expect(
      PaceMove.preview(
        from: day,
        next: next,
        index: 1,
        times: {day.places[0].id: '08:00'},
      ),
      isNull,
    );
    await repo.appendCourseDay(
      travelId: trip.id,
      tripId: next.id,
      day: readPlaceList('09:30 시장').days.first,
    );
    await expectLater(
      repo.applyPaceMove(move, undo: false),
      throwsA(isA<StaleDayRoute>()),
    );
    final now = (await repo.getTravel(trip.id))!;
    expect(now.trips.first.sameRoute(day), isTrue);
    final current = PaceMove.preview(
      from: day,
      next: now.trips.last,
      index: 1,
      times: {},
    )!;
    await repo.applyPaceMove(current, undo: false);
    await repo.setVisited(
      tripId: next.id,
      placeId: move.place.id,
      visited: true,
    );
    await expectLater(
      repo.applyPaceMove(current, undo: true),
      throwsA(isA<StaleDayRoute>()),
    );
    final result = (await repo.getTravel(trip.id))!;
    expect(result.trips.first.places.map((p) => p.visitTime), [
      '09:00',
      '10:10',
    ]);
    expect(result.trips.last.places.last.visited, isTrue);
    expect(result.trips.last.places.first.appointment, '09:30');
  });

  testWidgets('늦는 예약 앞의 카페를 미룰 때 바뀐 구간의 분을 확인하고 한 번에 저장·복원한다', (t) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final repo = await repository();
    final trip = await create(repo);
    final day = trip.trips.first;
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              onPressed: () => showDayTiming(
                ctx,
                travel: trip,
                tripId: day.id,
                onSave: repo.updateDayTimes,
                onMove: repo.applyPaceMove,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    Future<void> tap(String key) async {
      final f = find.byKey(ValueKey(key));
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap('time-by-legs');
    for (final i in [0, 1]) {
      await tap('pace-leg-$i');
      await t.enterText(find.byKey(const ValueKey('pace-input')), '20');
      await tap('pace-confirm');
    }
    await tap('pace-move-1');
    final field = find.byKey(const ValueKey('pace-direct'));
    final button = find.byKey(const ValueKey('pace-move-save'));
    expect(t.widget<TextButton>(button).onPressed, isNull);
    await t.enterText(field, '60');
    await t.pumpAndSettle();
    expect(t.widget<TextButton>(button).onPressed, isNull);
    await t.enterText(field, '15');
    await t.pumpAndSettle();
    expect(find.textContaining('25분 여유'), findsOneWidget);
    expect((await repo.getTravel(trip.id))!.trips.last.places, isEmpty);
    await tap('pace-move-save');
    expect(find.text('2일차로 옮겼어요.'), findsOneWidget);
    final after = (await repo.getTravel(trip.id))!;
    expect(after.trips.last.places.single.userLabel, '카페');
    expect(after.trips.last.places.single.visitTime, isNull);
    expect(after.trips.first.places.last.appointment, '10:10');
    await t.tap(find.text('되돌리기'));
    await t.pumpAndSettle();
    expect((await repo.getTravel(trip.id))!.trips.first.sameRoute(day), isTrue);
  });
}
