import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/day_plan.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/l10n/gen/app_localizations_ko.dart';
import 'package:pj_trip/screens/screen_day_route.dart';

// 출발지에서 북쪽으로 0, 3, 2, 1칸 떨어진 핀. 2번과 4번을 바꾸면 직선이 된다.
const _positions = [0, 3, 2, 1];
const _names = ['기차역', '전망대', '예약 식당', '산책로'];
const _ids = [41, 17, 93, 56];
const _shorter = [41, 56, 93, 17];
typedef _Write = ({ModelTrip expected, List<int> ids, ModelTrip result});

Future<List<_Write>> _open(
  WidgetTester tester, {
  ModelTrip? example,
  bool secondTimed = false,
  bool missing = false,
  bool outdated = false,
  bool narrow = false,
  WriteRoute? save,
  ValueChanged<PlaceView>? check,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = narrow
      ? const Size(320, 568)
      : const Size(440, 1100);
  addTearDown(tester.view.reset);
  final writes = <_Write>[];
  final trip =
      example ??
      ModelTrip(
        id: 36,
        travelId: 8,
        tripOrder: 3,
        tripName: '',
        journal: '개인 일기',
        places: [
          for (final (i, id) in _ids.indexed)
            ModelPlace(
              id: id,
              tripId: 36,
              placeOrder: i,
              userLabel: _names[i],
              provider: missing && i == 1
                  ? PlaceProvider.unlinked
                  : PlaceProvider.pin,
              pin: missing && i == 1
                  ? null
                  : GeoPoint(37 + _positions[i] * .001, 127),
              pinSource: missing && i == 1 ? null : PinSource.manualPin,
              visitTime: i == 2
                  ? '14:00'
                  : (i == 1 && secondTimed ? '11:00' : null),
              memo: '개인 예약번호',
            ),
        ],
      );
  final travel = ModelTravel(
    id: 8,
    travelName: '봄나들이',
    placeName: '',
    lat: 37,
    lng: 127,
    trips: [
      const ModelTrip(id: 35, travelId: 8, tripOrder: 2, tripName: ''),
      trip,
    ],
  );
  final views = [
    for (final (i, place) in trip.places.indexed)
      PlaceView(place: place, order: i + 1),
  ];
  await tester.pumpWidget(
    MaterialApp(
      theme: narrow ? AppTheme.darkTheme : AppTheme.lightTheme,
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(narrow ? 1.5 : 1)),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDayRoute(
              context,
              travel: travel,
              trip: trip,
              views: outdated ? views.reversed.toList() : views,
              onSave: (expected, result) async {
                writes.add((
                  expected: expected,
                  ids: [for (final p in result.places) p.id],
                  result: result,
                ));
                await save?.call(expected, result);
              },
              onCheck: check ?? (_) => fail('unexpected location check'),
            ),
            child: const Text('열기'),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await _tap(tester, '열기');
  return writes;
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

bool _locked(WidgetTester tester, String label) =>
    tester.widget<FilterChip>(find.widgetWithText(FilterChip, label)).selected;

List<String> _displayed(WidgetTester tester) {
  final ordered = List.of(_names);
  double y(String label) => tester.getCenter(find.text(label)).dy;
  return ordered..sort((a, b) => y(a).compareTo(y(b)));
}

void main() {
  final l = AppLocalizationsKo();

  testWidgets('예약 시각을 지키고 다시 비교한 순서를 저장해도 다음에는 예약이 기본 고정이다', (tester) async {
    const lng = [129.110, 129.120, 129.112, 129.111, 129.123];
    const stays = [10, 10, 15, 90, 60];
    final trip = ModelTrip(
      id: 36,
      travelId: 8,
      tripOrder: 3,
      tripName: '',
      places: [
        for (final (i, x) in lng.indexed)
          ModelPlace(
            id: i + 1,
            tripId: 36,
            placeOrder: i,
            provider: PlaceProvider.pin,
            pin: GeoPoint(35.16, x),
            pinSource: PinSource.manualPin,
            userLabel: '장소 $i',
            visitTime: const {0: '09:00', 2: '10:00', 4: '13:00'}[i],
          ),
      ],
      plan: DayPlan(
        stops: {for (final (i, n) in stays.indexed) i + 1: StopPlan(stay: n)},
      ),
    );
    final writes = await _open(tester, example: trip);
    await _tap(tester, l.timedRelease);
    expect(writes, isEmpty);
    await _tap(tester, l.routeApply);
    expect(writes.single.ids, [1, 3, 4, 2, 5]);
    final saved = writes.single.result.places;
    expect(saved[1].appointment, '10:00');
    expect(saved[1].routeLocked, isNull);
    expect(saved.last.routeLocked, isNull);
  });

  testWidgets('출발지와 시각이 있는 곳을 고정하고, 두 순서를 비교하거나 닫아도 저장하지 않는다', (tester) async {
    final writes = await _open(tester);
    expect(_locked(tester, l.routeLockStart), isTrue);
    expect(_locked(tester, l.routeLockTimes), isTrue);
    expect(_locked(tester, l.routeLockEnd), isFalse);
    expect(find.text(l.routeShorter('222 m')), findsOneWidget);
    expect(_displayed(tester), ['기차역', '산책로', '예약 식당', '전망대']);
    expect(find.text(l.routeFrom(4)), findsOneWidget);
    expect(find.text(l.routeFrom(2)), findsOneWidget);
    expect(find.text('14:00'), findsOneWidget);
    expect(find.textContaining('개인'), findsNothing);
    await _tap(tester, l.routeCurrent);
    expect(_displayed(tester), _names);
    expect(find.text(l.routeFrom(4)), findsNothing);
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNull,
    );
    await _tap(tester, l.routeSuggested);
    await _tap(tester, l.routeLockEnd);
    expect(_locked(tester, l.routeLockEnd), isTrue);
    expect(find.text(l.routeOneSlot), findsOneWidget);
    expect(find.text(l.routeNoChange), findsNothing);
    expect(find.text(l.routeApply), findsNothing);
    expect(_displayed(tester), _names);
    await _tap(tester, l.routeLockStart);
    expect(_locked(tester, l.routeLockStart), isFalse);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('열기'), findsOneWidget);
    expect(writes, isEmpty);
  });

  testWidgets('추천을 적용한 뒤 스낵바에서 변경된 일차를 기준으로 원래 ID 순서를 복구한다', (tester) async {
    final writes = await _open(tester);
    expect(writes, isEmpty);
    await _tap(tester, l.routeApply);
    expect(writes.single.expected.id, 36);
    expect(writes.single.expected.places.map((p) => p.id), _ids);
    expect(writes.single.ids, _shorter);
    expect(find.text(l.routeApplied), findsOneWidget);
    await _tap(tester, l.routeRestore);
    expect(writes, hasLength(2));
    final changed = writes.last.expected;
    expect(changed.places.map((p) => p.id), _shorter);
    expect(changed.places[2].visitTime, '14:00');
    expect(changed.journal, '개인 일기');
    expect(writes.last.ids, _ids);
    expect(find.text(l.routeRestored), findsOneWidget);
  });

  testWidgets('순서 고정을 풀어도 14시 다음에 11시 예약을 추천하지 않는다', (tester) async {
    final writes = await _open(tester, secondTimed: true);
    expect(find.text(l.routeOneSlot), findsOneWidget);
    await _tap(tester, l.routeLockTimes);
    expect(_locked(tester, l.routeLockTimes), isFalse);
    expect(_displayed(tester), ['기차역', '산책로', '전망대', '예약 식당']);
    await _tap(tester, l.routeCurrent);
    expect(_displayed(tester), _names);
    await _tap(tester, l.routeSuggested);
    expect(writes, isEmpty);
    await _tap(tester, l.routeApply);
    expect(find.text(l.timingConflict), findsNothing);
    expect(writes.single.ids, [41, 56, 17, 93]);
    expect(writes.single.result.places.map((p) => p.visitTime).nonNulls, [
      '11:00',
      '14:00',
    ]);
    expect(writes.single.expected.places[1].visitTime, '11:00');
    expect(writes.single.expected.places[2].visitTime, '14:00');
  });

  testWidgets('저장 중 중복 적용을 막고 저장 실패 시 비교 화면과 재시도 버튼을 남긴다', (tester) async {
    final pending = Completer<void>();
    final writes = await _open(tester, save: (_, _) => pending.future);
    await tester.tap(find.text(l.routeApply));
    await tester.tap(find.text(l.routeApply));
    await tester.pump();
    expect(writes, hasLength(1));
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text(l.routeDirect), findsOneWidget);
    pending.completeError(const StaleDayRoute());
    await tester.pumpAndSettle();
    expect(find.text(l.routeStale), findsOneWidget);
    expect(find.text(l.routeApplied), findsNothing);
    expect(find.text(l.routeRestore), findsNothing);
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNotNull,
    );
    expect(_displayed(tester), ['기차역', '산책로', '예약 식당', '전망대']);
  });

  testWidgets('지도에 없는 곳은 거리를 추정하지 않고 원래 장소의 위치 확인으로 연결한다', (tester) async {
    PlaceView? target;
    final writes = await _open(
      tester,
      missing: true,
      check: (view) => target = view,
    );
    expect(find.text(l.routeUnmapped), findsOneWidget);
    expect(find.text(l.routeDirect), findsNothing);
    expect(find.text(l.routeApply), findsNothing);
    expect(_displayed(tester), _names);
    await _tap(tester, l.routeCheck);
    expect(target?.place.id, 17);
    expect(target?.order, 2);
    expect(find.text('열기'), findsOneWidget);
    expect(writes, isEmpty);
  });

  testWidgets('핀과 저장된 장소 순서가 다르면 미리보기를 열지 않는다', (tester) async {
    final writes = await _open(tester, outdated: true);
    expect(find.text(l.routeStale), findsOneWidget);
    expect(find.text(l.routeApply), findsNothing);
    expect(writes, isEmpty);
  });

  testWidgets('중간 한 곳을 원래 번호에 고정하고 순서 변경 없이 고정만 저장·복원한다', (tester) async {
    final writes = await _open(tester);
    await tester.tap(find.byKey(const ValueKey('route-lock-56')));
    await tester.pumpAndSettle();
    expect(_displayed(tester), _names);
    expect(writes, isEmpty);
    await _tap(tester, l.routeLocksSave);
    expect(writes.single.ids, _ids);
    expect(writes.single.result.places.last.routeLocked, isTrue);
    expect(find.text(l.routeLocksDone), findsOneWidget);
    await _tap(tester, l.routeRestore);
    expect(writes.last.expected.places.last.routeLocked, isTrue);
    expect(writes.last.result.places.last.routeLocked, isNull);
    expect(find.text(l.routeLocksUndo), findsOneWidget);
  });

  testWidgets('현재 순서를 보고 고정 설정만 바꾸면 추천 순서가 함께 적용되지 않는다', (tester) async {
    final writes = await _open(tester);
    await _tap(tester, l.routeCurrent);
    await tester.tap(find.byKey(const ValueKey('route-lock-93')));
    await tester.pumpAndSettle();
    expect(_displayed(tester), _names);
    await _tap(tester, l.routeLocksSave);
    expect(writes.single.ids, _ids);
    expect(writes.single.result.places[2].routeLocked, isFalse);
  });

  testWidgets('작은 다크 모드 화면에서도 큰 글자로 추천을 확인하고 적용할 수 있다', (tester) async {
    final writes = await _open(tester, narrow: true);
    expect(tester.takeException(), isNull);
    expect(find.text(l.routeApply).hitTestable(), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('전망대'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('전망대'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _tap(tester, l.routeApply);
    expect(writes.single.ids, _shorter);
  });
}
