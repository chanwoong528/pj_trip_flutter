import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pj_trip/components/ui/bot_sheet_meeting.dart';
import 'package:pj_trip/components/ui/bot_sheet_share_preview.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/visit_time.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_day_timing.dart';
import 'package:pj_trip/services/itinerary_cards.dart';
import 'package:pj_trip/services/meeting_notice.dart';

const _trip = ModelTravel(
  id: 1,
  travelName: '비공개 여행명',
  placeName: '부산',
  lat: 35.1796,
  lng: 129.0756,
  trips: [
    ModelTrip(
      id: 1,
      travelId: 1,
      tripName: '',
      tripOrder: 1,
      places: [
        ModelPlace(
          id: 1,
          tripId: 1,
          placeOrder: 0,
          provider: PlaceProvider.unlinked,
        ),
      ],
    ),
    ModelTrip(id: 2, travelId: 1, tripName: '', tripOrder: 2),
    ModelTrip(
      id: 3,
      travelId: 1,
      tripName: '',
      tripOrder: 3,
      places: [
        ModelPlace(
          id: 3,
          tripId: 3,
          placeOrder: 0,
          provider: PlaceProvider.google,
          providerPlaceId: 'ChIJ_3',
          userLabel: '숙소',
          visitTime: '23:55',
        ),
        ModelPlace(
          id: 4,
          tripId: 3,
          placeOrder: 5,
          provider: PlaceProvider.kakao,
          providerPlaceId: '444',
          userQuery: '부산역',
          visitTime: '23:55',
          memo: '개인 예약번호 1234',
        ),
      ],
    ),
  ],
);

Finder _key(String name) => find.byKey(ValueKey(name));

String _preview(WidgetTester tester, [String key = 'meeting-preview']) =>
    tester.widget<SelectableText>(_key(key)).data!;

Future<void> _open(
  WidgetTester tester, {
  int? placeId,
  String locale = 'ko',
  Map<int, String> overrides = const {},
  RenamePlace? onRename,
  WriteDayTimes? onSaveTimes,
  ModelTravel travel = _trip,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: locale == 'ko' ? AppTheme.lightTheme : AppTheme.darkTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () {
              if (placeId == null) {
                showSharePreview(
                  context,
                  travel: travel,
                  onSaveTimes: onSaveTimes,
                  appShareUrl: 'https://example.com/app',
                  onRenamePlace: onRename ?? (_, _) async {},
                );
              } else {
                showMeetingNotice(
                  context,
                  travel: travel,
                  onSaveTimes: onSaveTimes,
                  placeId: placeId,
                  labelOverrides: overrides,
                );
              }
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  test('지연으로 자정을 넘기면 다음 해 날짜와 시각을 쓰고 기존 장소 번호를 유지한다', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('ko'));
    final travel = ModelTravel(
      id: 1,
      travelName: '',
      placeName: '',
      lat: 0,
      lng: 0,
      startDate: DateTime(2026, 12, 29),
      trips: [_trip.trips.last],
    );
    final stop = meetingStops(travel).last;
    expect(stop.date, DateTime(2026, 12, 31));
    final notice = buildMeetingNotice(
      l10n: l10n,
      stop: stop,
      name: ' KTX 부산역 ',
      minutes: visitMinutes(stop.place.visitTime)! + 10,
      message: ' 2번 출구로 오세요 ',
    );
    expect(notice.hasLink, isTrue);
    expect(notice.text.split('\n'), [
      '[집합 시간 변경]',
      '3일차 · 다음 날 · ${DateFormat.yMMMEd('ko').format(DateTime(2027))} · 00:05',
      '2. KTX 부산역',
      '2번 출구로 오세요',
      '길찾기 https://map.kakao.com/link/to/444',
    ]);
    expect(stop.place.visitTime, '23:55');
  });

  test('잘못된 시각을 추측하지 않고 구글 길찾기에는 사용자가 적은 이름을 쓴다', () async {
    for (final invalid in [null, '', '1:05', '24:00', '13:60', 'xx:yy']) {
      expect(visitMinutes(invalid), isNull);
    }
    final notice = buildMeetingNotice(
      l10n: await AppLocalizations.delegate.load(const Locale('en')),
      stop: meetingStops(_trip).elementAt(1),
      name: 'Lobby & café',
      minutes: null,
      message: '',
    );
    expect(
      notice.text,
      startsWith('[Meet up]\nDay 3 · Not set\n1. Lobby & café\n'),
    );
    final link = Uri.parse(notice.text.split('Directions ').last);
    expect(link.path, '/maps/dir/');
    expect(link.queryParameters['destination'], 'Lobby & café');
    expect(link.queryParameters['destination_place_id'], 'ChIJ_3');
  });

  testWidgets('전체 공유의 메모·앱 링크·경고는 집합 공지에 넣지 않고 선택한 하루에서만 고른다', (tester) async {
    final saved = <int>[];
    await _open(tester, onRename: (id, _) async => saved.add(id));
    expect(find.text('3일차 · 같은 시각'), findsOneWidget);
    expect(_preview(tester, 'share-preview-text'), isNot(contains('같은 시각')));
    await _tap(tester, find.text('1일차'));
    expect(find.text('3일차 · 같은 시각'), findsNothing);
    await _tap(tester, find.text('3일차'));
    await _tap(tester, find.text('메모 포함'));
    await _tap(tester, find.text('앱 링크 포함'));
    await tester.enterText(_key('share-place-name-4'), '부산역 광장');
    await tester.pumpAndSettle();
    final original = _preview(tester, 'share-preview-text');
    expect(original, contains('개인 예약번호'));
    expect(original, contains('https://example.com/app'));
    await _tap(tester, find.text('집합 공지'));
    expect(_key('meeting-stop-1'), findsNothing);
    expect(_key('meeting-stop-3'), findsOneWidget);
    await _tap(tester, _key('meeting-stop-4'));
    expect(_preview(tester).split('\n'), [
      '[집합 공지]',
      '3일차 · 23:55',
      '2. 부산역 광장',
      '길찾기 https://map.kakao.com/link/to/444',
    ]);
    await tester.enterText(_key('meeting-name'), '역 앞 시계탑');
    await tester.pumpAndSettle();
    expect(_preview(tester), contains('역 앞 시계탑'));
    expect(_preview(tester), endsWith('https://map.kakao.com/link/to/444'));
    expect(find.textContaining('원래 장소로 안내해요'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_preview(tester, 'share-preview-text'), original);
    expect(saved, isEmpty);
  });

  testWidgets('공지 시각을 명시적으로 저장하면 재공유 본문과 이미지가 갱신되고 한마디는 공지에만 남는다', (
    tester,
  ) async {
    final writes = <Map<int, String?>>[];
    final travel = _trip.withDayTimes(3, {3: '11:30', 4: '12:00'});
    await _open(
      tester,
      travel: travel,
      onSaveTimes:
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
            expect(travelId, 1);
            expect(tripId, 3);
            expect(expected, {3: '11:30', 4: '12:00'});
            writes.add(changes);
          },
    );
    await _tap(tester, find.text('3일차'));
    await _tap(tester, find.text('집합 공지'));
    await _tap(tester, _key('meeting-stop-4'));
    await tester.enterText(_key('meeting-note'), '파란 모자 찾아요');
    await _tap(tester, find.text('+30분'));
    await _tap(tester, find.text('시간표에도 반영'));
    expect(writes, isEmpty);
    await _tap(tester, find.text('1곳 시간 저장'));
    expect(writes, [
      {4: '12:30'},
    ]);
    expect(_preview(tester, 'timing-preview'), contains('12:00 → 12:30'));
    await _tap(tester, find.text('완료'));
    expect(find.text('시간표에 반영됨'), findsOneWidget);
    expect(_preview(tester), contains('파란 모자 찾아요'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final updated = _preview(tester, 'share-preview-text');
    expect(updated, contains('12:30 부산역'));
    expect(updated, isNot(contains('파란 모자')));
    expect(updated, isNot(contains('개인 예약번호')));
    expect(updated, isNot(contains('[1일차]')));
    await _tap(tester, find.text('전체 일정'));
    expect(_preview(tester, 'share-preview-text'), contains('12:30 부산역'));
    final pages = buildItineraryCards(
      travel: travel.withDayTimes(3, writes.single),
      l10n: AppLocalizations.of(tester.element(find.text('일정표 이미지'))),
      labelOverrides: {},
    );
    expect(pages.last.stops.last.time, '12:30');
  });

  testWidgets('고정만 저장해도 공지 초안은 남고 다시 연 시간표는 최신 고정을 사용한다', (tester) async {
    final travel = _trip.withDayTimes(
      3,
      {3: '11:30', 4: '12:00'},
      locks: {4: true},
    );
    var writes = 0;
    await _open(
      tester,
      travel: travel,
      onSaveTimes:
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
            expect(expected, {3: '11:30', 4: '12:00'});
            expect(expectedLocks, {3: writes == 1, 4: true});
            if (writes++ == 0) {
              expect(changes, isEmpty);
              expect(lockChanges, {3: true});
            } else {
              expect(changes, {4: '12:30'});
              expect(lockChanges, {4: true});
            }
          },
    );
    await _tap(tester, find.text('3일차'));
    await _tap(tester, find.text('집합 공지'));
    await _tap(tester, _key('meeting-stop-4'));
    await _tap(tester, find.text('+30분'));
    await _tap(tester, find.text('시간표에도 반영'));
    await _tap(tester, _key('timing-lock-3'));
    await _tap(tester, find.text('시간 고정 설정 저장'));
    expect(_key('timing-preview'), findsNothing);
    await _tap(tester, find.text('완료'));
    expect(_preview(tester), contains('12:30'));
    await _tap(tester, find.text('시간표에도 반영'));
    await _tap(tester, find.text('공지 시간으로 고정 · 12:30'));
    await _tap(tester, find.text('시간과 고정 설정 저장'));
    expect(_preview(tester, 'timing-preview'), isNot(contains('고정')));
    await _tap(tester, find.text('완료'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final preview = _preview(tester, 'share-preview-text');
    expect(preview, contains('12:30 부산역'));
    expect(preview, isNot(contains('고정')));
    expect(writes, 2);
  });

  testWidgets('다음 날의 집합 공지가 같은 날 시각을 덮어쓰지 않는다', (tester) async {
    await _open(
      tester,
      placeId: 4,
      onSaveTimes:
          ({
            required travelId,
            required tripId,
            required expected,
            required changes,
            required expectedLocks,
            required lockChanges,
            required expectedEstimates,
            required estimates,
          }) async => fail('다음 날은 공지 전용'),
    );
    await _tap(tester, find.text('+10분'));
    expect(find.text('시간표에도 반영'), findsNothing);
    expect(find.textContaining('다음 날 시각은 공지에만'), findsOneWidget);
    expect(_preview(tester), contains('다음 날 · 00:05'));
  });

  testWidgets('시간 보정은 누적되지 않으며 시간 선택기와 미리보기에 반영된다', (tester) async {
    await _open(tester, placeId: 4, overrides: {4: '  '});
    final original = _preview(tester);
    expect(original, contains('부산역'));
    await _tap(tester, find.text('+10분'));
    expect(find.text('00:05'), findsOneWidget);
    expect(_preview(tester), contains('다음 날 · 00:05'));
    await _tap(tester, _key('meeting-time'));
    expect(
      tester
          .widget<TimePickerDialog>(find.byType(TimePickerDialog))
          .initialTime,
      const TimeOfDay(hour: 0, minute: 5),
    );
    await _tap(tester, find.text('확인'));
    expect(_preview(tester), contains('다음 날 · 00:05'));
    await _tap(tester, find.byTooltip('원래 시간'));
    await _tap(tester, find.text('+10분'));
    await _tap(tester, find.text('+30분'));
    expect(_preview(tester), contains('다음 날 · 00:25'));
    await _tap(tester, find.text('+30분'));
    expect(_preview(tester), original);
  });

  testWidgets('복사와 시스템 공유에는 같은 본문만 전달하고 공유를 취소해도 초안을 유지한다', (tester) async {
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    final messenger = tester.binding.defaultBinaryMessenger;
    String? copied;
    MethodCall? dispatched;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = call.arguments['text'];
      return null;
    });
    messenger.setMockMethodCallHandler(channel, (call) async {
      dispatched = call;
      return '';
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      messenger.setMockMethodCallHandler(channel, null);
    });
    await _open(tester, placeId: 4);
    await tester.enterText(_key('meeting-note'), '2번 출구 앞에서 만나요');
    await tester.pumpAndSettle();
    final preview = _preview(tester);
    expect(preview, contains('2번 출구 앞에서 만나요'));
    await _tap(tester, find.text('복사'));
    expect(copied, preview);
    expect(find.text('복사됨'), findsOneWidget);
    await _tap(tester, find.text('보내기'));
    expect(dispatched?.method, 'share');
    expect(dispatched?.arguments['text'], preview);
    expect(dispatched?.arguments['paths'], isNull);
    expect(_preview(tester), preview);
    await _tap(tester, find.text('+10분'));
    expect(find.text('복사됨'), findsNothing);
    await _tap(tester, find.text('보내기'));
    expect(dispatched?.arguments['subject'], '집합 시간 변경');
    expect(dispatched?.arguments['text'], _preview(tester));
  });

  testWidgets('공유 창이 열리지 않아도 작성한 문구를 그대로 복사할 수 있다', (tester) async {
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    final messenger = tester.binding.defaultBinaryMessenger;
    String? copied;
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: 'share_failed');
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = call.arguments['text'];
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    await _open(tester, placeId: 4);
    await tester.enterText(_key('meeting-note'), '노란 우산을 찾아주세요');
    await tester.pumpAndSettle();
    final preview = _preview(tester);
    await _tap(tester, find.text('보내기'));
    expect(find.textContaining('공유 창을 열지 못했어요'), findsOneWidget);
    expect(copied, isNull);
    await _tap(tester, find.text('복사'));
    expect(copied, preview);
    expect(find.textContaining('공유 창을 열지 못했어요'), findsNothing);
  });

  testWidgets('링크와 이름이 모두 없으면 장소 입력을 기다리고 작은 화면에서 직접 시간을 지정할 수 있다', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, placeId: 1, locale: 'en');
    expect(find.text('Send').hitTestable(), findsOneWidget);
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNull,
    );
    expect(find.text('+10 min'), findsNothing);
    await tester.enterText(_key('meeting-name'), 'Gate 5');
    await tester.pumpAndSettle();
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNotNull,
    );
    expect(_preview(tester), '[Meet up]\nDay 1 · Not set\n1. Gate 5');
    expect(tester.takeException(), isNull);
    await _tap(tester, find.text('Set time'));
    await _tap(tester, find.text('OK'));
    expect(find.text('+10 min'), findsOneWidget);
    await _tap(tester, find.byTooltip('Clear time'));
    expect(_preview(tester), contains('Not set'));
    expect(tester.takeException(), isNull);
  });
}
