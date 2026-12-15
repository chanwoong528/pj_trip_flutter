import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pj_trip/components/ui/bot_sheet_share_preview.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/l10n/gen/app_localizations_en.dart';
import 'package:pj_trip/l10n/gen/app_localizations_ko.dart';
import 'package:pj_trip/services/service_share.dart';

const _travel = ModelTravel(
  id: 1,
  travelName: '봄 여행',
  placeName: '',
  lat: 37.123456,
  lng: 127.654321,
  trips: [
    ModelTrip(
      id: 1,
      travelId: 1,
      tripName: '',
      tripOrder: 1,
      journal: '나만의 일기',
      mood: 'wistful',
      places: [
        ModelPlace(
          id: 1,
          tripId: 1,
          placeOrder: 0,
          provider: PlaceProvider.kakao,
          providerPlaceId: '145',
          userLabel: '약속 장소',
          visitTime: '09:30',
          memo: '개인 예약 번호',
        ),
        ModelPlace(
          id: 2,
          tripId: 1,
          placeOrder: 1,
          provider: PlaceProvider.google,
          providerPlaceId: 'ChIJ_tower',
          userQuery: '타워',
        ),
        ModelPlace(
          id: 3,
          tripId: 1,
          placeOrder: 2,
          provider: PlaceProvider.pin,
          pinSource: PinSource.manualPin,
          pin: GeoPoint(35.1587, 129.1604),
          userLabel: '해변, 입구',
        ),
        ModelPlace(
          id: 4,
          tripId: 1,
          placeOrder: 3,
          provider: PlaceProvider.pin,
          pinSource: PinSource.manualPin,
          pin: GeoPoint(35.6586, 139.7454),
          userLabel: '전망대',
        ),
      ],
    ),
    ModelTrip(
      id: 2,
      travelId: 1,
      tripName: '',
      tripOrder: 2,
      places: [
        ModelPlace(
          id: 5,
          tripId: 2,
          placeOrder: 0,
          provider: PlaceProvider.unlinked,
          userLabel: '숙소 로비',
        ),
        ModelPlace(
          id: 6,
          tripId: 2,
          placeOrder: 1,
          provider: PlaceProvider.kakao,
        ),
      ],
    ),
  ],
);

final _withMissingPin = _travel.copyWith(
  trips: [
    _travel.trips.first.copyWith(
      places: [
        ..._travel.trips.first.places,
        const ModelPlace(
          id: 9,
          tripId: 1,
          placeOrder: 50,
          provider: PlaceProvider.pin,
          userQuery: '산책길',
          memo: '공유하지 않을 내용',
        ),
      ],
    ),
    _travel.trips.last,
  ],
);

String _text({bool useDirections = false}) => buildItineraryText(
  travel: _travel,
  dayLabel: (day) => '$day일차',
  placeLabel: (number) => '장소 $number',
  localeName: 'ko',
  useDirections: useDirections,
  labelOverrides: const {2: '  입구 A & B  '},
);

String _preview(WidgetTester tester) => tester
    .widget<SelectableText>(find.byKey(const ValueKey('share-preview-text')))
    .data!;

Future<void> _open(
  WidgetTester tester,
  ValueChanged<String?> onSend, {
  bool english = false,
  ModelTravel travel = _travel,
  RenamePlace? rename,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: english ? AppTheme.darkTheme : AppTheme.lightTheme,
      locale: Locale(english ? 'en' : 'ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              onSend(
                await showSharePreview(
                  context,
                  travel: travel,
                  onRenamePlace: rename ?? (_, _) async {},
                  appShareUrl: '',
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  final ko = AppLocalizationsKo();

  test('본문의 실제 지도 링크를 기준으로 빠진 번호와 사용자 이름을 수집한다', () {
    for (final directions in [false, true]) {
      final preview = buildItineraryPreview(
        travel: _withMissingPin,
        dayLabel: ko.dayLabel,
        placeLabel: ko.placeLabel,
        localeName: ko.localeName,
        labelOverrides: const {6: '  시장 앞  ', 9: '  '},
        useDirections: directions,
      );
      expect(preview.missingLinks, [
        (day: 1, number: 5, label: '산책길'),
        (day: 2, number: 1, label: '숙소 로비'),
        (day: 2, number: 2, label: '시장 앞'),
      ]);
      for (final item in preview.missingLinks) {
        expect(
          preview.text.split('\n'),
          contains('${item.number}. ${item.label}'),
        );
      }
      expect(preview.text, isNot(contains('공유하지 않을 내용')));
      expect(preview.text, isNot(contains(ko.shareMissingLinks(3))));
    }
  });

  test('길찾기는 공급자 ID와 직접 찍은 핀만 쓰고, 연결하지 않은 이름과 번호를 지킨다', () {
    expect(_text(), contains('https://place.map.kakao.com/145'));
    final text = _text(useDirections: true);
    expect(text, contains('1. 09:30 약속 장소 https://map.kakao.com/link/to/145'));
    final links = RegExp(
      r'https://\S+',
    ).allMatches(text).map((match) => Uri.parse(match[0]!)).toList();
    expect(links, hasLength(4));
    expect(text, contains('2. 입구 A & B\nhttps://www.google.com/maps/dir/'));
    expect(links[1].path, '/maps/dir/');
    expect(links[1].queryParameters['destination_place_id'], 'ChIJ_tower');
    expect(links[1].queryParameters['destination'], '입구 A & B');
    expect(links[2].host, 'map.kakao.com');
    expect(links[2].pathSegments[1], 'to');
    expect(links[2].pathSegments.last, endsWith(',35.1587,129.1604'));
    expect(links[3].path, '/maps/dir/');
    expect(links[3].queryParameters['destination'], '35.6586,139.7454');
    expect(text, endsWith('[2일차]\n1. 숙소 로비\n2. 장소 2'));
    for (final secret in [
      '개인 예약 번호',
      '나만의 일기',
      'wistful',
      '37.123456',
      '127.654321',
    ]) {
      expect(text, isNot(contains(secret)));
    }
  });

  testWidgets('장소 보기에서 길찾기로 바꾸면 확인한 본문 그대로 복사하고 보낸다', (tester) async {
    String? copied;
    String? sent;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = call.arguments['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await _open(tester, (value) => sent = value);
    final initial = _preview(tester);
    expect(initial, contains('https://place.map.kakao.com/145'));
    await tester.tap(find.text('길찾기'));
    await tester.pumpAndSettle();
    final directions = _preview(tester);
    expect(directions, contains('https://map.kakao.com/link/to/145'));
    expect(directions, isNot(contains('개인 예약 번호')));
    await tester.tap(find.text('복사'));
    await tester.pumpAndSettle();
    expect(copied, directions);
    expect(find.text('복사됨'), findsOneWidget);
    await tester.tap(find.text('장소 보기'));
    await tester.pumpAndSettle();
    expect(_preview(tester), initial);
    expect(find.text('복사'), findsOneWidget);
    await tester.tap(find.text('길찾기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('보내기'));
    await tester.pumpAndSettle();
    expect(sent, directions);
  });

  testWidgets('위치가 없는 날에는 링크 선택기를 숨기고 다른 날로 돌아오면 선택을 유지한다', (tester) async {
    await _open(tester, (_) {});
    await tester.tap(find.text('길찾기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2일차'));
    await tester.pumpAndSettle();
    expect(find.text('지도 링크'), findsNothing);
    expect(find.text(ko.shareMissingLinks(2)), findsOneWidget);
    expect(_preview(tester), isNot(contains('https://')));
    await tester.tap(find.text('1일차'));
    await tester.pumpAndSettle();
    expect(find.text('지도 링크'), findsOneWidget);
    expect(find.text(ko.shareMissingShow), findsNothing);
    expect(_preview(tester), contains('https://map.kakao.com/link/to/145'));
    expect(_preview(tester), isNot(contains('숙소 로비')));
  });

  testWidgets('빠진 링크를 펼치면 미리보기의 이름과 실제 일차가 나오고 안내는 보내지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(920, 1300);
    addTearDown(tester.view.reset);
    String? sent;
    await _open(tester, (value) => sent = value, travel: _withMissingPin);
    final initial = _preview(tester);
    expect(find.text(ko.shareMissingLinks(3)), findsOneWidget);
    expect(find.text(ko.shareMissingHint), findsNothing);
    await tester.tap(find.text(ko.shareMissingShow));
    await tester.pumpAndSettle();
    expect(find.text(ko.shareMissingHint), findsOneWidget);
    expect(find.text('1일차 · 5. 산책길'), findsOneWidget);
    expect(find.text('2일차 · 1. 숙소 로비'), findsOneWidget);
    expect(find.text('2일차 · 2. 장소 2'), findsOneWidget);
    expect(_preview(tester), initial);
    await tester.enterText(
      find.byKey(const ValueKey('share-place-name-6')),
      '  시장 입구  ',
    );
    await tester.pumpAndSettle();
    expect(find.text('2일차 · 2. 시장 입구'), findsOneWidget);
    expect(_preview(tester), contains('2. 시장 입구'));
    await tester.ensureVisible(find.text(ko.scheduleLess));
    await tester.tap(find.text(ko.scheduleLess));
    await tester.pumpAndSettle();
    expect(find.text(ko.shareMissingHint), findsNothing);
    await tester.ensureVisible(find.text('1일차'));
    await tester.tap(find.text('1일차'));
    await tester.pumpAndSettle();
    expect(find.text(ko.shareMissingLinks(1)), findsOneWidget);
    await tester.tap(find.text(ko.shareMissingShow));
    await tester.pumpAndSettle();
    expect(find.text('2일차 · 1. 숙소 로비'), findsNothing);
    await tester.tap(find.text('2일차'));
    await tester.pumpAndSettle();
    expect(find.text(ko.shareMissingHint), findsNothing);
    await tester.tap(find.text(ko.shareMissingShow));
    await tester.pumpAndSettle();
    expect(find.text('2일차 · 2. 시장 입구'), findsOneWidget);
    final selected = _preview(tester);
    await tester.tap(find.text(ko.shareSend));
    await tester.pumpAndSettle();
    expect(sent, selected);
    expect(sent, isNot(contains('산책길')));
    expect(sent, isNot(contains(ko.shareMissingHint)));
    expect(sent, isNot(contains(ko.shareMissingLinks(2))));
  });

  testWidgets('이름을 저장하는 동안 다른 창이 열리면 그 창을 닫지 않고 보내기를 다시 활성화한다', (tester) async {
    final pending = Completer<void>();
    String? sent;
    await _open(
      tester,
      (value) => sent = value,
      rename: (_, _) => pending.future,
    );
    await tester.enterText(
      find.byKey(const ValueKey('share-place-name-6')),
      '시장 앞',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(ko.shareSend));
    await tester.pump();
    unawaited(
      showDialog<void>(
        context: tester.element(find.byType(BotSheetSharePreview)),
        builder: (_) => const AlertDialog(title: Text('안내')),
      ),
    );
    await tester.pump();
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('안내'), findsOneWidget);
    expect(sent, isNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(ko.shareSend).hitTestable(), findsOneWidget);
    await tester.tap(find.text(ko.shareSend));
    await tester.pumpAndSettle();
    expect(sent, contains('시장 앞'));
  });

  testWidgets('작은 화면과 큰 영어 글꼴로 링크를 선택하고 보낼 수 있다', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, (_) {}, english: true);
    final en = AppLocalizationsEn();
    await tester.ensureVisible(find.text(en.shareMissingShow));
    await tester.tap(find.text(en.shareMissingShow));
    await tester.pumpAndSettle();
    expect(find.text(en.shareMissingHint), findsOneWidget);
    expect(find.text('Day 2 · 2. Place 2'), findsOneWidget);
    await tester.ensureVisible(find.text('Directions'));
    await tester.tap(find.text('Directions'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(_preview(tester), contains('https://map.kakao.com/link/to/145'));
    expect(find.text('Send').hitTestable(), findsOneWidget);
  });
}
