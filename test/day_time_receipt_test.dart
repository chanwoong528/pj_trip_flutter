import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/components/ui/day_time_receipt.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/trip_label.dart';

const _trip = ModelTrip(
  id: 4,
  travelId: 5,
  tripName: '공유 제외',
  tripOrder: 2,
  places: [
    ModelPlace(
      id: 1,
      tripId: 4,
      placeOrder: 0,
      provider: PlaceProvider.unlinked,
      userLabel: '변경 없음',
      visitTime: '09:00',
    ),
    ModelPlace(
      id: 2,
      tripId: 4,
      placeOrder: 1,
      provider: PlaceProvider.google,
      userLabel: '원래 이름',
      userQuery: '개인 검색어',
      memo: '예약번호 1234',
      providerPlaceId: 'api-place-id',
      visitTime: '10:10',
    ),
    ModelPlace(
      id: 3,
      tripId: 4,
      placeOrder: 2,
      provider: PlaceProvider.pin,
      userQuery: '광장',
      pin: GeoPoint(35.123, 129.456),
    ),
    ModelPlace(
      id: 4,
      tripId: 4,
      placeOrder: 3,
      provider: PlaceProvider.unlinked,
      visitTime: '14:00',
    ),
  ],
);

Future<void> _open(
  WidgetTester tester, {
  bool narrow = false,
  Map<int, bool> lockChanges = const {},
  Future<void> Function()? onRevert,
  VoidCallback? onDone,
}) async {
  tester.view.physicalSize = narrow
      ? const Size(300, 460)
      : const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(narrow ? 'en' : 'ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: narrow ? AppTheme.darkTheme : AppTheme.lightTheme,
      home: Scaffold(
        appBar: AppBar(),
        body: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(narrow ? 1.6 : 1)),
          child: DayTimeReceipt(
            travel: ModelTravel(
              id: 5,
              travelName: narrow ? '' : '부산 여행',
              placeName: '부산광역시',
              lat: 35,
              lng: 129,
              startDate: narrow ? null : DateTime(2026, 12, 31),
              trips: const [_trip],
            ),
            trip: _trip,
            lockChanges: lockChanges,
            changes: const {
              4: null,
              3: '12:30',
              2: '10:40',
              1: '09:00',
              88: '19:00',
            },
            labelOverrides: const {2: '  역 앞  ', 3: '  ', 88: '다른 날'},
            onRevert: onRevert ?? () async {},
            onDone: onDone ?? () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String label) async {
  final button = find.text(label);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

String _preview(WidgetTester tester) => tester
    .widget<SelectableText>(find.byKey(const ValueKey('timing-preview')))
    .data!;

void main() {
  const channel = MethodChannel('dev.fluttercommunity.plus/share');
  testWidgets('변경된 장소만 원래 번호로 공지하고 미리보기, 복사, 공유가 일치한다', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    MethodCall? shared;
    String? copied;
    messenger.setMockMethodCallHandler(channel, (call) async {
      shared = call;
      return '';
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = call.arguments['text'];
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    await _open(tester, lockChanges: {1: true});
    expect(find.text('1. 변경 없음 · 09:00 · 시간 고정'), findsOneWidget);
    expect(find.text('시간표를 저장했어요'), findsOneWidget);
    final day = formatTripLabel(
      dayLabel: '2일차',
      date: DateTime(2027),
      localeName: 'ko',
    );
    final preview = _preview(tester);
    expect(preview.split('\n'), [
      '[일정 시간 변경] · 부산 여행 · $day',
      '2. 역 앞  10:10 → 10:40',
      '3. 광장  미정 → 12:30',
      '장소 4  14:00 → 미정',
    ]);
    expect(shared, isNull);
    await _tap(tester, '복사');
    expect(copied, preview);
    expect(find.text('복사됨'), findsOneWidget);
    await _tap(tester, '변경만 공유');
    expect(shared?.method, 'share');
    expect(shared?.arguments['subject'], '일정 시간 변경');
    expect(shared?.arguments['text'], preview);
    expect(shared?.arguments['originWidth'], greaterThan(0));
    expect(shared?.arguments['originHeight'], greaterThan(0));
    expect(_preview(tester), preview);
  });

  testWidgets('작은 화면에서 고정 설정과 시간 변경을 별도로 표시하고 고정만 바뀐 장소를 공유에서 뺀다', (
    tester,
  ) async {
    await _open(tester, narrow: true, lockChanges: {1: true, 2: false});
    expect(find.textContaining('09:00 · Lock time'), findsOneWidget);
    expect(find.textContaining('10:40 · Unlock time'), findsOneWidget);
    expect(_preview(tester), isNot(contains('변경 없음')));
    expect(_preview(tester), isNot(contains('Unlock time')));
    expect(find.text('Restore previous settings'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('공유 창이 열리지 않아도 저장 결과가 남고 다시 공유할 수 있다', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    var attempts = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (++attempts == 1) throw PlatformException(code: 'share_failed');
      return '';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await _open(tester);
    final original = _preview(tester);
    await _tap(tester, '변경만 공유');
    expect(find.textContaining('공유 창을 열지 못했어요'), findsOneWidget);
    await _tap(tester, '변경만 공유');
    expect(attempts, 2);
    expect(find.textContaining('공유 창을 열지 못했어요'), findsNothing);
    expect(_preview(tester), original);
  });

  testWidgets('작은 화면에서 큰 글씨로도 복원과 완료가 가능하고 중복 복원을 막는다', (tester) async {
    final pending = Completer<void>();
    var restored = 0;
    var done = 0;
    await _open(
      tester,
      narrow: true,
      onRevert: () {
        restored++;
        return pending.future;
      },
      onDone: () => done++,
    );
    expect(_preview(tester), startsWith('[Schedule update] · Day 2\n'));
    expect(_preview(tester), endsWith('Place 4  14:00 → Not set'));
    await _tap(tester, 'Restore previous times');
    await _tap(tester, 'Restore previous times');
    await _tap(tester, 'Done');
    expect(restored, 1);
    expect(done, 0);
    pending.complete();
    await tester.pumpAndSettle();
    await _tap(tester, 'Done');
    expect(done, 1);
    expect(tester.takeException(), isNull);
  });
}
