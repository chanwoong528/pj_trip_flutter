import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pj_trip/components/ui/schedule_warning.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/schedule_conflicts.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

ModelTrip _day(int order, List<String?> times) => ModelTrip(
  id: order,
  travelId: 7,
  tripName: '',
  tripOrder: order,
  places: [
    for (final (i, time) in times.indexed)
      ModelPlace(
        id: order * 100 + i,
        tripId: order,
        placeOrder: i + 10,
        provider: PlaceProvider.unlinked,
        visitTime: time,
        userLabel: 'private label',
        memo: 'private memo',
      ),
  ],
);

ModelTravel _travel(List<ModelTrip> days) => ModelTravel(
  id: 7,
  travelName: '부산',
  placeName: '부산',
  lat: 35.17,
  lng: 129.07,
  trips: days,
);

Widget _app(ModelTravel travel, {String language = 'ko'}) => MaterialApp(
  locale: Locale(language),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  theme: AppTheme.darkTheme,
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: 260,
        child: SingleChildScrollView(
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: ScheduleWarning(travel: travel),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  test('일차가 다르면 같은 시각과 자정 전후를 서로 비교하지 않는다', () {
    final travel = _travel([
      _day(1, ['00:00', null, '23:59']),
      _day(2, []),
      _day(3, ['00:00', '10:00', '23:59']),
    ]);
    expect(scheduleConflictsOf(travel), isEmpty);
  });

  test('미정과 잘못된 시각은 건너뛰되 선택한 일차와 목록 순번을 유지한다', () {
    final day = _day(4, [null, '12:30', '24:01', null, '09:00']);
    expect(scheduleConflictsOf(_travel([day])), [
      (
        tripOrder: 4,
        firstOrder: 2,
        firstTime: '12:30',
        secondOrder: 5,
        secondTime: '09:00',
      ),
    ]);
  });

  test('중간에 다른 시각이 있어도 중복과 역전을 모두 찾는다', () {
    final travel = _travel([
      _day(1, ['10:00', '11:00', '10:00', '10:00']),
    ]);
    final issues = scheduleConflictsOf(travel);
    expect(issues.map((pair) => (pair.firstOrder, pair.secondOrder)), [
      (1, 3),
      (2, 3),
      (3, 4),
    ]);
  });

  testWidgets('문제가 없으면 미리보기에 여백을 남기지 않는다', (tester) async {
    await tester.pumpWidget(
      _app(
        _travel([
          _day(1, [null, '13:00']),
        ]),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(ScheduleWarning)).height, 0);
  });

  testWidgets('첫 항목을 표시하고 펼치기와 접기를 지원하며 범위 변경 시 다시 접는다', (tester) async {
    final second = _day(2, ['14:20', null, '14:20', '10:00']);
    final travel = _travel([
      _day(1, ['12:00', '11:00']),
      second,
    ]);
    await tester.pumpWidget(_app(travel));
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(
      tester.element(find.byType(ScheduleWarning)),
    );
    final first = l10n.scheduleConflictPair(1, '12:00', 2, '11:00');
    final duplicate = l10n.scheduleConflictPair(1, '14:20', 3, '14:20');
    expect(find.text(first), findsOneWidget);
    expect(find.text(duplicate), findsNothing);
    await tester.tap(find.text(l10n.scheduleMore(2)));
    await tester.pumpAndSettle();
    expect(find.text(duplicate), findsOneWidget);
    expect(find.textContaining(l10n.scheduleSameTime), findsOneWidget);
    expect(find.textContaining(l10n.scheduleCheckOrder), findsNWidgets(2));
    expect(find.textContaining('private'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text(l10n.scheduleLess));
    await tester.pumpAndSettle();
    expect(find.text(duplicate), findsNothing);
    await tester.tap(find.text(l10n.scheduleMore(2)));
    await tester.pumpAndSettle();
    await tester.pumpWidget(_app(_travel([second])));
    await tester.pumpAndSettle();
    expect(find.text(l10n.scheduleMore(1)), findsOneWidget);
    expect(find.textContaining(l10n.dayLabel(2)), findsOneWidget);
    expect(find.text(first), findsNothing);
  });

  testWidgets('영어 화면의 단일 경고에는 더 보기 버튼이 없다', (tester) async {
    final travel = _travel([
      _day(3, ['16:45', '09:15']),
    ]);
    await tester.pumpWidget(_app(travel, language: 'en'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Day 3'), findsOneWidget);
    expect(find.textContaining('16:45'), findsOneWidget);
    expect(find.textContaining('09:15'), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
