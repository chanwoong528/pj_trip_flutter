import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_day_timing.dart';

typedef _Write = ({
  int travelId,
  int tripId,
  Map<int, String?> expected,
  Map<int, String?> changes,
  Map<int, bool> expectedLocks,
  Map<int, bool> lockChanges,
});

// 장소를 재정렬한 경우처럼 ID 순서와 화면 순서를 다르게 둔다.
const _ids = [81, 42, 73, 5];
const _names = ['부산역', '식당', '예약 공연', '바닷길'];
const _times = ['09:00', '11:00', '14:00', '17:00'];

Finder _key(String value) => find.byKey(ValueKey(value));

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<List<_Write>> _open(
  WidgetTester tester, {
  List<String?> times = _times,
  Set<int> locked = const {},
  bool chooseDay = false,
  bool stale = false,
  int? startId,
  String? proposedTime,
}) async {
  final writes = <_Write>[];
  final travel = ModelTravel(
    id: 7,
    travelName: '부산 여행',
    placeName: '부산',
    lat: 35.18,
    lng: 129.08,
    trips: [
      const ModelTrip(
        id: 71,
        travelId: 7,
        tripName: '',
        tripOrder: 1,
        places: [
          ModelPlace(
            id: 99,
            tripId: 71,
            placeOrder: 0,
            provider: PlaceProvider.unlinked,
            userLabel: '다른 날',
          ),
        ],
      ),
      const ModelTrip(id: 72, travelId: 7, tripName: '', tripOrder: 2),
      ModelTrip(
        id: 73,
        travelId: 7,
        tripName: '',
        tripOrder: 3,
        places: [
          for (final (index, id) in _ids.indexed)
            ModelPlace(
              id: id,
              tripId: 73,
              placeOrder: index,
              provider: PlaceProvider.unlinked,
              userLabel: _names[index],
              visitTime: times[index],
              timeLocked: locked.contains(id),
              memo: '개인 예약번호',
            ),
        ],
      ),
    ],
  );
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDayTiming(
              context,
              travel: travel,
              tripId: chooseDay ? null : 73,
              startId: startId,
              proposedTime: proposedTime,
              labelOverrides: const {42: '점심 모임'},
              onSave:
                  ({
                    required travelId,
                    required tripId,
                    required expected,
                    required changes,
                    required expectedLocks,
                    required lockChanges,
                    required expectedEstimates,
                    required estimates,
                  }) async {
                    writes.add((
                      travelId: travelId,
                      tripId: tripId,
                      expected: Map.of(expected),
                      changes: Map.of(changes),
                      expectedLocks: Map.of(expectedLocks),
                      lockChanges: Map.of(lockChanges),
                    ));
                    if (stale) throw const StaleDayTimes();
                  },
            ),
            child: const Text('시간표 열기'),
          ),
        ),
      ),
    ),
  );
  await _tap(tester, find.text('시간표 열기'));
  return writes;
}

void main() {
  testWidgets('좁은 시간표에서도 미정과 예약 시각은 같은 열에 놓이고 분 조정 버튼은 44 이상이다', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _open(tester, times: ['09:00', null, '14:00', null], locked: {73});
    final column = tester.getCenter(_key('timing-time-81')).dx;
    for (final id in _ids.skip(1)) {
      expect(
        tester.getCenter(_key('timing-time-$id')).dx,
        closeTo(column, 0.5),
      );
    }
    final shift = find.widgetWithText(FilledButton, '+30분');
    expect(shift.hitTestable(), findsOneWidget);
    expect(tester.getSize(shift).height, greaterThanOrEqualTo(44));
    expect(tester.takeException(), isNull);
  });

  testWidgets('예약 시각 고정만 저장해도 복원할 수 있고 보낼 공지가 생기지 않는다', (tester) async {
    final writes = await _open(tester);
    await _tap(tester, _key('timing-lock-73'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await _tap(tester, find.text('계속 편집'));
    await _tap(tester, find.text('시간 고정 설정 저장'));
    expect(writes.single.changes, isEmpty);
    expect(writes.single.expectedLocks, {
      81: false,
      42: false,
      73: false,
      5: false,
    });
    expect(writes.single.lockChanges, {73: true});
    expect(find.text('시간 고정 설정을 저장했어요'), findsOneWidget);
    expect(find.text('3. 예약 공연 · 14:00 · 시간 고정'), findsOneWidget);
    expect(_key('timing-preview'), findsNothing);
    expect(find.text('변경만 공유'), findsNothing);
    const revert = '저장 전 상태로 복원';
    await _tap(tester, find.text(revert));
    await _tap(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(revert),
      ),
    );
    expect(writes.last.expectedLocks, {
      ...writes.first.expectedLocks,
      73: true,
    });
    expect(writes.last.lockChanges, {73: false});
    expect(writes.last.changes, isEmpty);
    expect(find.text('고정'), findsNothing);
  });

  testWidgets('다시 열어도 고정 시간은 일괄 변경에서 빠지고 초기화는 기존 고정을 복구한다', (tester) async {
    final writes = await _open(tester, locked: {73});
    expect(find.text('고정'), findsOneWidget);
    await _tap(tester, _key('timing-lock-73'));
    expect(find.text('고정'), findsNothing);
    await _tap(tester, find.byTooltip('처음으로 되돌리기'));
    expect(find.text('고정'), findsOneWidget);
    await _tap(tester, find.text('+30분'));
    await _tap(tester, find.text('3곳 시간 저장'));
    expect(writes.single.expectedLocks[73], isTrue);
    expect(writes.single.lockChanges, isEmpty);
    expect(writes.single.changes, {81: '09:30', 42: '11:30', 5: '17:30'});
  });

  testWidgets('고정된 집합 시간은 사용자가 직접 공지 시간으로 재고정해야 변경된다', (tester) async {
    final writes = await _open(
      tester,
      locked: {42},
      startId: 42,
      proposedTime: '11:30',
    );
    expect(find.text('11:00'), findsOneWidget);
    expect(find.text('공지 시간으로 고정 · 11:30'), findsOneWidget);
    expect(find.text('1곳 시간 저장'), findsNothing);
    await _tap(tester, _key('timing-proposal-42'));
    expect(find.text('11:30'), findsOneWidget);
    expect(_key('timing-proposal-42'), findsNothing);
    await _tap(tester, find.byTooltip('한 단계 취소'));
    await _tap(tester, _key('timing-proposal-42'));
    await _tap(tester, find.text('시간과 고정 설정 저장'));
    expect(writes.single.expectedLocks[42], isTrue);
    expect(writes.single.lockChanges, {42: true});
    expect(writes.single.changes, {42: '11:30'});
  });

  testWidgets('빈 시간 채우기에서만 제외하는 동작으로는 저장이 활성화되지 않는다', (tester) async {
    final writes = await _open(tester, times: ['09:00', null, null, '17:00']);
    await _tap(tester, _key('timing-lock-42'));
    expect(find.text('채우기 제외'), findsOneWidget);
    expect(find.text('시간 고정 설정 저장'), findsNothing);
    await _tap(tester, find.text('빈 시간 채우기'));
    await _tap(tester, find.text('적용'));
    await _tap(tester, find.text('1곳 시간 저장'));
    expect(writes.single.changes.keys, [73]);
    expect(writes.single.lockChanges, isEmpty);
  });

  testWidgets('고정만 바꾼 경우 저장 중 충돌하면 편집 화면에서 다시 확인한다', (tester) async {
    final writes = await _open(
      tester,
      locked: {42},
      stale: true,
      times: ['09:00', '11:00', '11:00', '17:00'],
    );
    await _tap(tester, _key('timing-lock-42'));
    await _tap(tester, find.text('시간 고정 설정 저장'));
    expect(writes.single.changes, isEmpty);
    expect(writes.single.expectedLocks[42], isTrue);
    expect(writes.single.lockChanges, {42: false});
    expect(find.textContaining('다른 곳에서 일정이 바뀌었어요'), findsOneWidget);
    expect(find.text('시간 고정 설정을 저장했어요'), findsNothing);
    expect(find.text('시간 고정 설정 저장'), findsOneWidget);
  });

  testWidgets('대상 장소가 사라진 집합 시각을 다른 예약에 적용하지 않는다', (tester) async {
    final writes = await _open(tester, startId: 999, proposedTime: '10:00');
    expect(find.text('10:00'), findsNothing);
    expect(find.text('09:00'), findsOneWidget);
    expect(writes, isEmpty);
  });

  testWidgets('집합 공지로 바꾼 시간 차이만 뒤에 적용하고 예약과 집합 시간은 유지한다', (tester) async {
    final writes = await _open(tester, startId: 42, proposedTime: '11:30');
    await _tap(tester, _key('timing-lock-73'));
    await _tap(tester, find.text('이후 일정도 +30분'));
    expect(find.text('이후 일정도 +30분'), findsNothing);
    await _tap(tester, find.text('시간과 고정 설정 저장'));
    expect(writes.single.changes, {42: '11:30', 5: '17:30'});
  });
  testWidgets('좁은 화면에서 예약을 고정하고 시작점 이후만 조정·취소·저장한 뒤 변경 공지에서 복원한다', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final writes = await _open(tester);
    await _tap(tester, _key('timing-lock-73'));
    expect(find.text('고정'), findsOneWidget);
    expect(_key('timing-clear-73'), findsNothing);
    await _tap(tester, _key('timing-start-42'));
    expect(find.text('2번부터 시간 조정'), findsOneWidget);
    await _tap(tester, find.text('+10분'));
    await _tap(tester, find.text('+30분'));
    expect(find.text('11:40'), findsOneWidget);
    await _tap(tester, find.byTooltip('한 단계 취소'));
    expect(find.text('11:10'), findsOneWidget);
    expect(find.text('17:10'), findsOneWidget);
    expect(writes, isEmpty);

    await _tap(tester, find.text('시간과 고정 설정 저장'));
    final save = writes.single;
    expect(save.travelId, 7);
    expect(save.tripId, 73);
    expect(save.expected.keys, _ids);
    expect(save.expected.values, _times);
    expect(save.changes, {42: '11:10', 5: '17:10'});
    expect(save.lockChanges, {73: true});
    final notice = tester.widget<SelectableText>(_key('timing-preview')).data!;
    expect(notice.split('\n'), [
      '[일정 시간 변경] · 부산 여행 · 3일차',
      '2. 점심 모임  11:00 → 11:10',
      '4. 바닷길  17:00 → 17:10',
    ]);

    const revert = '저장 전 상태로 복원';
    await _tap(tester, find.text(revert));
    expect(find.textContaining('이미 보낸 공지'), findsOneWidget);
    expect(writes, hasLength(1));
    await _tap(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(revert),
      ),
    );
    expect(writes, hasLength(2));
    final restore = writes.last;
    expect(restore.travelId, 7);
    expect(restore.tripId, 73);
    expect(restore.expected.keys, _ids);
    expect(restore.expected, {...save.expected, ...save.changes});
    expect(restore.changes, {42: '11:00', 5: '17:00'});
    expect(restore.expectedLocks, {...save.expectedLocks, ...save.lockChanges});
    expect(restore.lockChanges, {73: false});
    expect(_key('timing-preview'), findsNothing);
    expect(find.text('저장 전 상태로 복원했어요.'), findsOneWidget);
    expect(find.text('11:10'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('빈 시간은 확정 시각마다 간격을 다시 세며 자정을 넘는 채우기와 이동은 일부도 반영하지 않는다', (
    tester,
  ) async {
    final writes = await _open(tester, times: ['22:30', null, '23:30', null]);
    Future<void> checkMidnight() async {
      expect(find.textContaining('날짜가 바뀌어'), findsOneWidget);
      expect(writes, isEmpty);
      await tester.pump(appSnackBarDuration);
      await tester.pumpAndSettle();
    }

    await _tap(tester, find.text('빈 시간 채우기'));
    await _tap(tester, find.text('적용'));
    await checkMidnight();
    expect(find.text('미정'), findsNWidgets(2));
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNull,
    );

    await _tap(tester, find.text('빈 시간 채우기'));
    await _tap(tester, find.text('15분'));
    await _tap(tester, find.text('적용'));
    expect(find.text('22:45'), findsOneWidget);
    expect(find.text('23:45'), findsOneWidget);
    await _tap(tester, find.text('+30분'));
    await checkMidnight();
    await _tap(tester, find.text('2곳 시간 저장'));
    expect(writes.single.expected.values, ['22:30', null, '23:30', null]);
    expect(writes.single.changes, {42: '22:45', 5: '23:45'});
  });

  testWidgets('집합 공지에서 제안한 시각이 겹치면 확인하고, 원본이 바뀌면 저장 완료로 넘어가지 않는다', (
    tester,
  ) async {
    final writes = await _open(
      tester,
      startId: 42,
      proposedTime: '14:00',
      stale: true,
    );
    expect(find.text('2번부터 시간 조정'), findsOneWidget);
    expect(find.text('3일차 · 같은 시각'), findsOneWidget);
    await _tap(tester, find.text('1곳 시간 저장'));
    expect(find.textContaining('이대로 저장할까요?'), findsOneWidget);
    await _tap(tester, find.text('취소'));
    expect(writes, isEmpty);
    await _tap(tester, find.text('1곳 시간 저장'));
    await _tap(tester, find.text('저장'));
    expect(writes.single.changes, {42: '14:00'});
    expect(find.textContaining('다른 곳에서 일정이 바뀌었어요'), findsOneWidget);
    expect(_key('timing-preview'), findsNothing);
    expect(find.text('1곳 시간 저장'), findsOneWidget);
  });

  testWidgets('공유 범위에서 빈 날은 제외하고 시각을 지운 뒤 뒤로 가면 초안을 보호한다', (tester) async {
    final writes = await _open(tester, chooseDay: true);
    expect(find.text('1일차'), findsOneWidget);
    expect(find.text('2일차'), findsNothing);
    await _tap(tester, find.text('3일차'));
    await _tap(tester, _key('timing-clear-42'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await _tap(tester, find.text('계속 편집'));
    expect(writes, isEmpty);
    await _tap(tester, find.text('1곳 시간 저장'));
    expect(writes.single.tripId, 73);
    expect(writes.single.changes, {42: null});
  });
}
