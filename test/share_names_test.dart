import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pj_trip/components/ui/bot_sheet_share_preview.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';
import 'package:pj_trip/services/service_share.dart';

const _named = ModelPlace(
  id: 1,
  tripId: 10,
  placeOrder: 0,
  provider: PlaceProvider.kakao,
  providerPlaceId: '111',
  userQuery: '해운대',
  userLabel: '바다',
  memo: '수영복',
);
const _queried = ModelPlace(
  id: 2,
  tripId: 10,
  placeOrder: 1,
  provider: PlaceProvider.kakao,
  providerPlaceId: '222',
  userQuery: '광안리',
);
const _bare = ModelPlace(
  id: 3,
  tripId: 12,
  placeOrder: 0,
  provider: PlaceProvider.unlinked,
);

ModelTravel _travel(List<ModelTrip> trips) => ModelTravel(
  id: 1,
  travelName: '부산 여행',
  placeName: '부산',
  lat: 35.1796,
  lng: 129.0756,
  trips: trips,
);

final _busan = _travel(const [
  ModelTrip(
    id: 10,
    travelId: 1,
    tripName: 'Day 1',
    tripOrder: 1,
    places: [_named, _queried],
  ),
  ModelTrip(id: 11, travelId: 1, tripName: 'Day 2', tripOrder: 2),
  ModelTrip(
    id: 12,
    travelId: 1,
    tripName: 'Day 3',
    tripOrder: 3,
    places: [_bare],
  ),
]);

final _emptyBusan = _travel(const [
  ModelTrip(id: 10, travelId: 1, tripName: 'Day 1', tripOrder: 1),
  ModelTrip(id: 11, travelId: 1, tripName: 'Day 2', tripOrder: 2),
]);

String _text(ModelTravel travel, {Map<int, String> overrides = const {}}) =>
    buildItineraryText(
      travel: travel,
      dayLabel: (day) => '$day일차',
      placeLabel: (order) => '장소 $order',
      localeName: 'ko',
      labelOverrides: overrides,
    );

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('ko'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

/// 미리보기 시트를 여는 버튼을 띄우고, 보낸 글과 저장한 이름을 모은다.
class _SheetProbe {
  String? sentText = 'unset';
  final renamed = <int, String>{};

  Future<void> pump(
    WidgetTester tester,
    ModelTravel travel, {
    RenamePlace? onRename,
    String appShareUrl = '',
  }) async {
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              sentText = await showSharePreview(
                context,
                travel: travel,
                appShareUrl: appShareUrl,
                onRenamePlace:
                    onRename ??
                    (placeId, label) async => renamed[placeId] = label,
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }
}

String _previewText(WidgetTester tester) => tester
    .widget<SelectableText>(find.byKey(const ValueKey('share-preview-text')))
    .data!;

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  group('공유 글 이름', () {
    test('사용자 이름 → 검색어 → "장소 N" 순이고, 빈 일차는 빠진다', () {
      final text = _text(_busan);
      expect(text, contains('1. 바다 '));
      expect(text, contains('2. 광안리 '));
      expect(text, contains('[3일차]\n1. 장소 1'));
      expect(text, isNot(contains('2일차')));
    });

    test('미리보기에서 적고 있는 이름이 가장 먼저다', () {
      final text = _text(_busan, overrides: {2: '광안대교 야경', 3: '  '});
      expect(text, contains('2. 광안대교 야경 '));
      expect(text, contains('1. 장소 1'), reason: '빈 입력은 무시한다');
    });

    test('보낼 장소와 이름 없는 장소를 센다', () {
      expect(hasShareablePlace(_busan), isTrue);
      expect(hasShareablePlace(_emptyBusan), isFalse);
      expect(unnamedPlacesOf(_busan).map((each) => each.place.id), [2, 3]);
      expect(unnamedPlacesOf(_busan).last.tripOrder, 3);
      expect(unnamedPlacesOf(_busan).last.order, 1);
    });
  });

  group('앱 목록 제목', () {
    test('사용자 이름 → 실시간 상호 → 검색어 → "장소 N"', () {
      String titleOf(ModelPlace place, {PlaceResolution? resolution}) =>
          PlaceView(
            place: place,
            order: 2,
            resolution: resolution,
          ).displayTitle((order) => '장소 $order');
      final live = Resolved(
        ResolvedPlace(
          title: '광안리해수욕장',
          address: '수영구',
          fetchedAt: DateTime(2026),
        ),
      );

      expect(titleOf(_named, resolution: live), '바다');
      expect(titleOf(_queried, resolution: live), '광안리해수욕장');
      expect(titleOf(_queried), '광안리');
      expect(titleOf(_bare), '장소 2');
    });
  });

  test('구글 장소도 사용자가 친 검색어를 저장한다', () {
    const google = PlaceCandidate(
      title: 'API상호',
      address: 'API주소',
      lat: 35.6,
      lng: 139.7,
      provider: PlaceProvider.google,
      providerPlaceId: 'ChIJ_x',
      userQuery: ' 스카이트리 ',
    );
    final newPlace = NewPlace.fromCandidate(google);
    expect(newPlace.userQuery, '스카이트리');
    expect(newPlace.toLinkColumns()['userQuery'], '스카이트리');
    expect(newPlace.toLinkColumns().values, isNot(contains('API상호')));
  });

  test('앱 링크는 공백이나 로그인 정보가 섞이지 않은 HTTPS 주소만 허용한다', () {
    for (final raw in [
      '',
      '   ',
      'example.com',
      'http://example.com/trip',
      'https:///trip',
      'https://user:password@example.com/trip',
      'https://example.com/link\nhttps://example.org',
      r'https://example.com\path',
      'myapp://trip/open',
    ]) {
      expect(parseAppShareLink(raw), isNull, reason: raw);
    }
    const valid = 'https://example.com/store?id=trip';
    expect(parseAppShareLink('  $valid  ').toString(), valid);
  });

  group('공유 미리보기 시트', () {
    testWidgets('앱 링크는 직접 선택한 경우에만 붙고 메모 포함 여부와 별개다', (tester) async {
      const url = 'https://example.com/trip';
      final probe = _SheetProbe();
      await probe.pump(tester, _busan, appShareUrl: url);
      final toggle = find.text('앱 링크 포함');
      expect(find.text('example.com'), findsOneWidget);
      final original = _previewText(tester);
      expect(original, isNot(contains(url)));
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      final withLink = _previewText(tester);
      expect(withLink, '$original\n\n트립 스케줄러 $url');
      expect(withLink, isNot(contains('수영복')));
      String? clipboard;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = call.arguments['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.tap(find.text('복사'));
      await tester.pumpAndSettle();
      expect(clipboard, withLink);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(_previewText(tester), original);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await tester.tap(find.text('보내기'));
      await tester.pumpAndSettle();
      expect(probe.sentText, withLink);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(_previewText(tester), original);
    });
    testWidgets('실제 수정 시각만 넣고 날짜 범위·메모 표시를 바꾸거나 다시 보내도 시각은 같다', (tester) async {
      final probe = _SheetProbe();
      final travel = _busan.copyWith(modifiedAt: DateTime(2025, 8, 7, 9, 4));
      await probe.pump(tester, travel);
      const stamp = '일정 수정 2025년 8월 7일 09:04';
      expect(_previewText(tester).split('\n')[1], stamp);
      await tester.ensureVisible(find.text('메모 포함'));
      await tester.tap(find.text('메모 포함'));
      await tester.pumpAndSettle();
      expect(_previewText(tester), contains('수영복'));
      await tester.ensureVisible(find.text('1일차'));
      await tester.tap(find.text('1일차'));
      await tester.pumpAndSettle();
      final preview = _previewText(tester);
      expect(preview.split('\n')[1], stamp);
      await tester.tap(find.text('보내기'));
      await tester.pumpAndSettle();
      expect(probe.sentText, preview);
      expect(probe.renamed, isEmpty);
    });

    testWidgets('원하는 하루만 복사하고 보내며 다른 날의 이름과 메모를 섞지 않는다', (tester) async {
      final probe = _SheetProbe();
      await probe.pump(tester, _busan);
      String? clipboard;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = call.arguments['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      expect(find.text('2일차'), findsNothing);
      await tester.tap(find.text('메모 포함'));
      await tester.pumpAndSettle();
      expect(_previewText(tester), contains('수영복'));
      await tester.enterText(
        find.byKey(const ValueKey('share-place-name-2')),
        '첫날 저녁',
      );
      await tester.pump();
      await tester.ensureVisible(find.text('3일차'));
      await tester.tap(find.text('3일차'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('share-place-name-2')), findsNothing);
      expect(find.text('메모 포함'), findsNothing);
      expect(_previewText(tester), isNot(contains('[1일차]')));
      await tester.enterText(
        find.byKey(const ValueKey('share-place-name-3')),
        '기차역',
      );
      await tester.pump();
      final thirdDay = _previewText(tester);
      expect(thirdDay.split('\n'), [
        '부산 여행 (부산)',
        startsWith('일정 수정 '),
        '',
        '[3일차]',
        '1. 기차역',
      ]);

      await tester.tap(find.text('복사'));
      await tester.pumpAndSettle();
      expect(clipboard, thirdDay);
      expect(probe.renamed, {3: '기차역'});
      expect(find.text('복사됨'), findsOneWidget);
      expect(probe.sentText, 'unset');
      await tester.tap(find.text('전체 일정'));
      await tester.pumpAndSettle();
      expect(_previewText(tester), contains('첫날 저녁'));
      expect(_previewText(tester), isNot(contains('수영복')));
      expect(find.text('복사'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('share-place-name-2')))
            .controller!
            .text,
        '첫날 저녁',
      );

      await tester.tap(find.text('3일차'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('보내기'));
      await tester.pumpAndSettle();
      expect(probe.sentText, thirdDay);
    });

    testWidgets('입력 완료와 보내기를 연달아 눌러도 이름을 중복 저장하지 않는다', (tester) async {
      final probe = _SheetProbe();
      final pending = Completer<void>();
      final writes = <String>[];
      await probe.pump(
        tester,
        _busan,
        onRename: (_, label) {
          writes.add(label);
          return pending.future;
        },
      );
      await tester.enterText(
        find.byKey(const ValueKey('share-place-name-3')),
        '역 앞',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.tap(find.text('보내기'));
      await tester.pump();
      expect(probe.sentText, 'unset');
      pending.complete();
      await tester.pumpAndSettle();
      expect(writes, ['역 앞']);
      expect(probe.sentText, contains('역 앞'));
    });

    testWidgets('장소가 많아도 작은 화면에서 스크롤 없이 보내기와 복사에 닿는다', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final travel = _travel([
        _busan.trips.first.copyWith(
          places: [
            for (var i = 1; i <= 25; i++)
              ModelPlace(
                id: i,
                tripId: 10,
                placeOrder: i - 1,
                provider: PlaceProvider.kakao,
                providerPlaceId: 'p$i',
                userQuery: '장소 $i',
              ),
          ],
        ),
      ]);
      final probe = _SheetProbe();
      await probe.pump(tester, travel);
      expect(tester.takeException(), isNull);
      expect(find.text('전체 일정'), findsNothing);
      expect(find.text('복사').hitTestable(), findsOneWidget);
      await tester.tap(find.text('보내기'));
      await tester.pumpAndSettle();
      expect(
        probe.sentText,
        contains('25. 장소 25 https://place.map.kakao.com/p25'),
      );
    });

    testWidgets('메모는 기본으로 빠지고, 켜면 보이는 본문 그대로 보낸다', (tester) async {
      final probe = _SheetProbe();
      await probe.pump(tester, _busan);

      expect(find.text('앱 링크 포함'), findsNothing);
      expect(_previewText(tester), isNot(contains('수영복')));
      expect(
        _previewText(tester),
        isNot(contains('일정 수정')),
        reason: '기록이 없는 예전 일정은 시각을 추측하지 않는다',
      );
      await tester.tap(find.text('메모 포함'));
      await tester.pumpAndSettle();
      final withMemo = _previewText(tester);
      expect(withMemo, contains('\n   수영복'));

      await tester.ensureVisible(find.text('보내기'));
      await tester.tap(find.text('보내기'));
      await tester.pumpAndSettle();
      expect(probe.sentText, withMemo);
      expect(probe.renamed, isEmpty, reason: '검색어 그대로면 저장하지 않는다');
    });

    testWidgets('이름 없는 장소를 그 자리에서 이름 짓고, 보낼 때 저장한다', (tester) async {
      final probe = _SheetProbe();
      await probe.pump(tester, _busan);

      expect(find.text('이름을 정하지 않은 장소 2곳'), findsOneWidget);
      final queriedField = find.byKey(const ValueKey('share-place-name-2'));
      expect(tester.widget<TextField>(queriedField).controller!.text, '광안리');

      await tester.enterText(
        find.byKey(const ValueKey('share-place-name-3')),
        '돼지국밥집',
      );
      await tester.pump();
      expect(_previewText(tester), contains('[3일차]\n1. 돼지국밥집'));

      await tester.ensureVisible(find.text('보내기'));
      await tester.tap(find.text('보내기'));
      await tester.pumpAndSettle();
      expect(probe.renamed, {3: '돼지국밥집'});
      expect(probe.sentText, contains('1. 돼지국밥집'));
    });

    testWidgets('입력칸에서 완료를 누르면 바로 저장한다', (tester) async {
      final probe = _SheetProbe();
      await probe.pump(tester, _busan);

      await tester.enterText(
        find.byKey(const ValueKey('share-place-name-2')),
        '광안대교',
      );
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      expect(probe.renamed, {2: '광안대교'});
    });

    testWidgets('모든 일차가 비었으면 보내기를 막고 안내한다', (tester) async {
      final probe = _SheetProbe();
      await probe.pump(tester, _emptyBusan);

      expect(
        find.byKey(const ValueKey('share-nothing-to-send')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('share-preview-text')), findsNothing);
      final sendButton = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('보내기'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(sendButton.onPressed, isNull);
    });

    testWidgets('그냥 닫으면 보내지 않는다', (tester) async {
      final probe = _SheetProbe();
      await probe.pump(tester, _busan);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(probe.sentText, isNull);
    });
  });
}
