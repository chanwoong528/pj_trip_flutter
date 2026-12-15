import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/geo_bounds.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_search.dart';
import 'package:pj_trip/services/service_search.dart';
import 'package:pj_trip/store/pods_place_view.dart';

const _trips = [
  ModelTrip(id: 10, travelId: 1, tripName: 'Day 1', tripOrder: 1),
  ModelTrip(id: 11, travelId: 1, tripName: 'Day 2', tripOrder: 2),
];

const _tokyoTravel = ModelTravel(
  id: 1,
  travelName: '도쿄 여행',
  placeName: '도쿄',
  lat: 35.6895,
  lng: 139.6917,
  trips: _trips,
);

PlaceCandidate _candidate(String title) {
  return PlaceCandidate(
    title: title,
    address: '$title 주소',
    lat: 35.6,
    lng: 139.7,
    provider: PlaceProvider.google,
    providerPlaceId: 'g-$title',
  );
}

/// 검색어별로 응답 시점을 테스트가 정하는 가짜 검색.
class _ControlledSearch extends ServiceSearch {
  final Map<String, Completer<List<PlaceCandidate>>> pending = {};

  @override
  Future<List<PlaceCandidate>> searchGoogleText(
    String query, {
    required String languageCode,
    GeoBounds? bounds,
  }) {
    return (pending[query] = Completer<List<PlaceCandidate>>()).future;
  }
}

Future<void> _pumpSearch(
  WidgetTester tester, {
  required ServiceSearch search,
  SearchAddTarget? addTarget,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [serviceSearchProvider.overrideWithValue(search)],
      child: MaterialApp(
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ScreenSearchHook(travel: _tokyoTravel, addTarget: addTarget),
      ),
    ),
  );
}

double _resultScrollOffset(WidgetTester tester) {
  final resultList = find.descendant(
    of: find.byType(ListView),
    matching: find.byType(Scrollable),
  );
  return tester.state<ScrollableState>(resultList.first).position.pixels;
}

Future<void> _submit(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField), query);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pump();
}

void main() {
  testWidgets('명시적으로 붙여넣은 공유 글에서 이름만 채우고 검색 전에는 요청하지 않는다', (tester) async {
    final search = _ControlledSearch();
    final messenger = tester.binding.defaultBinaryMessenger;
    var clipboardReads = 0;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method != 'Clipboard.getData') return null;
      clipboardReads++;
      return {'text': '[지도] 도쿄 타워\n도쿄도 미나토구\nhttps://example.com/map'};
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await _pumpSearch(tester, search: search);
    await tester.pumpAndSettle();
    expect(clipboardReads, 0);
    await tester.tap(find.text('장소 붙여넣기'));
    await tester.pumpAndSettle();
    expect(clipboardReads, 1);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '도쿄 타워',
    );
    expect(search.pending, isEmpty);
    await tester.tap(find.text('장소 검색'));
    await tester.pump();
    expect(search.pending.keys, ['도쿄 타워']);
    search.pending.values.single.complete([_candidate('타워 결과')]);
    await tester.pumpAndSettle();
    expect(find.text('타워 결과'), findsOneWidget);
  });

  testWidgets('클립보드 응답을 기다리는 동안 직접 쓴 이름을 덮지 않는다', (tester) async {
    final search = _ControlledSearch();
    final clipboard = Completer<Map<String, String>>();
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') return clipboard.future;
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await _pumpSearch(tester, search: search);
    await tester.tap(find.text('장소 붙여넣기'));
    await tester.enterText(find.byType(TextField), '직접 쓴 이름');
    clipboard.complete({'text': '늦게 도착한 이름'});
    await tester.pumpAndSettle();
    expect(find.text('직접 쓴 이름'), findsOneWidget);
    expect(search.pending, isEmpty);
  });

  testWidgets('검색어를 지우면 늦게 도착한 결과나 오류로 이전 검색이 다시 나타나지 않는다', (tester) async {
    final search = _ControlledSearch();
    await _pumpSearch(tester, search: search);

    await _submit(tester, '타워');
    await tester.tap(find.byIcon(CupertinoIcons.xmark_circle_fill));
    await tester.pump();
    search.pending['타워']!.complete([_candidate('타워 결과')]);
    await tester.pump();
    expect(find.text('타워 결과'), findsNothing);
    expect(find.text('장소 붙여넣기'), findsOneWidget);

    await _submit(tester, '호텔');
    await tester.enterText(find.byType(TextField), '카페');
    search.pending['호텔']!.completeError(const SearchException('down'));
    await tester.pump();
    expect(find.text('다시 시도'), findsNothing);
    expect(find.text('카페'), findsOneWidget);
  });

  testWidgets('검색 응답 경합: 마지막 요청의 응답만 반영한다(A6)', (tester) async {
    final search = _ControlledSearch();
    await _pumpSearch(tester, search: search);

    await _submit(tester, 'A');
    await _submit(tester, 'B');
    search.pending['B']!.complete([_candidate('B 결과')]);
    await tester.pump();
    search.pending['A']!.complete([_candidate('A 결과')]);
    await tester.pump();

    expect(find.text('B 결과'), findsOneWidget);
    expect(find.text('A 결과'), findsNothing, reason: '늦게 온 이전 응답은 버린다');
  });

  testWidgets('긴 이름과 큰 글씨로 가로 입력 중에는 일차 선택을 접고 키보드가 닫히면 복원한다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(568, 320);
    tester.view.viewInsets = const FakeViewPadding(bottom: 172);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpSearch(
      tester,
      search: _ControlledSearch(),
      addTarget: SearchAddTarget(
        trips: _trips,
        initialTripId: 11,
        tripLabelOf: (trip) => '${trip.tripOrder}일차',
        onAdd: (_, _, _) async => 1,
        onUndo: (_) async {},
      ),
    );
    await tester.enterText(find.byType(TextField), '긴 장소 이름을 입력하는 중입니다');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('장소 검색').hitTestable(), findsOneWidget);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '2일차'))
          .selected,
      isTrue,
    );
  });

  testWidgets('이름만 담기는 검색을 보내지 않고 일차별로 저장하며 취소할 수 있다', (tester) async {
    final search = _ControlledSearch();
    final names = <(String, int)>[];
    final undone = <int>[];
    await _pumpSearch(
      tester,
      search: search,
      addTarget: SearchAddTarget(
        trips: _trips,
        initialTripId: 10,
        tripLabelOf: (trip) => '${trip.tripOrder}일차',
        onAdd: (_, _, _) async => fail('지도 검색 결과를 저장하지 않는다'),
        onAddName: (name, tripId) async {
          names.add((name, tripId));
          return 17;
        },
        onUndo: (id) async => undone.add(id),
      ),
    );
    await tester.enterText(find.byType(TextField), '  집합  ');
    await tester.pump();
    await tester.tap(find.text('1일차에 이름만 담기'));
    await tester.pumpAndSettle();
    expect(names, [('집합', 10)]);
    expect(search.pending, isEmpty);
    expect(find.text('담음 ✓'), findsOneWidget);
    await tester.tap(find.text('2일차'));
    await tester.pumpAndSettle();
    expect(find.text('2일차에 이름만 담기'), findsOneWidget);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(undone, [17]);
    expect(find.text('일정 보기'), findsNothing);
  });

  testWidgets('검색 실패: 검색어와 다시 시도 버튼을 보여 준다(A6)', (tester) async {
    final search = _ControlledSearch();
    await _pumpSearch(tester, search: search);

    await _submit(tester, '스카이트리');
    search.pending['스카이트리']!.completeError(const SearchException('down'));
    await tester.pump();

    expect(find.textContaining('‘스카이트리’ 검색에 실패했어요'), findsOneWidget);
    await tester.tap(find.text('다시 시도'));
    await tester.pump();
    search.pending['스카이트리']!.complete([_candidate('스카이트리')]);
    await tester.pump();
    expect(find.text('스카이트리 주소'), findsOneWidget);
  });

  testWidgets('결과 행에서 바로 담기: 중복 탭은 한 번만 저장하고, 담음 표시와 취소(A5)', (tester) async {
    final search = _ControlledSearch();
    final saveCompleter = Completer<int>();
    final undoCompleter = Completer<void>();
    final added = <(String, int)>[];
    final undone = <int>[];
    await _pumpSearch(
      tester,
      search: search,
      addTarget: SearchAddTarget(
        trips: _trips,
        initialTripId: 10,
        tripLabelOf: (trip) => '${trip.tripOrder}일차',
        onAdd: (candidate, tripId, _) {
          added.add((candidate.title, tripId));
          return saveCompleter.future;
        },
        onUndo: (placeId) {
          undone.add(placeId);
          return undoCompleter.future;
        },
      ),
    );

    await _submit(tester, '타워');
    search.pending['타워']!.complete([_candidate('도쿄 타워')]);
    await tester.pump();

    // 담을 일차를 바꾸면 버튼 문구도 바뀐다.
    expect(find.text('1일차에 담기'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '2일차'));
    await tester.pump();
    final addButton = find.text('2일차에 담기');
    expect(addButton, findsOneWidget);

    await tester.tap(addButton);
    await tester.tap(addButton, warnIfMissed: false);
    await tester.pump();
    expect(added, [('도쿄 타워', 11)], reason: '저장 중에는 다시 누를 수 없다');

    saveCompleter.complete(42);
    await tester.pumpAndSettle();
    expect(find.text('담음 ✓'), findsOneWidget);
    expect(find.text('2일차에 담았어요'), findsOneWidget);
    expect(find.text('도쿄 타워'), findsOneWidget, reason: '검색 결과가 그대로 남는다');

    await tester.tap(find.text('취소'));
    await tester.pump();
    final viewItinerary = find.widgetWithText(ElevatedButton, '일정 보기');
    expect(tester.widget<ElevatedButton>(viewItinerary).onPressed, isNull);
    undoCompleter.complete();
    await tester.pumpAndSettle();
    expect(undone, [42]);
    expect(viewItinerary, findsNothing);
    expect(find.text('2일차에 담기'), findsOneWidget);
  });

  testWidgets('작은 화면에 큰 글자이면 장소명과 주소 아래에 담기 버튼이 놓인다', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final search = _ControlledSearch();
    await _pumpSearch(
      tester,
      search: search,
      addTarget: SearchAddTarget(
        trips: _trips,
        initialTripId: 10,
        tripLabelOf: (trip) => '${trip.tripOrder}일차',
        onAdd: (_, _, _) async => 7,
        onUndo: (_) async {},
      ),
    );
    await _submit(tester, '도쿄');
    search.pending['도쿄']!.complete([_candidate('도쿄 타워 전망대')]);
    await tester.pumpAndSettle();
    final address = find.text('도쿄 타워 전망대 주소');
    final add = find.text('1일차에 담기');
    expect(
      tester.getTopLeft(add).dy,
      greaterThan(tester.getBottomLeft(address).dy),
    );
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text('일정 보기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('결과 아래에 직접 핀 입구가 있다(A3)', (tester) async {
    final search = _ControlledSearch();
    SearchExit? exit;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [serviceSearchProvider.overrideWithValue(search)],
        child: MaterialApp(
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => exit = await Navigator.push<SearchExit>(
                context,
                MaterialPageRoute(
                  builder: (context) => ScreenSearchHook(
                    travel: _tokyoTravel,
                    addTarget: SearchAddTarget(
                      trips: _trips,
                      initialTripId: 11,
                      tripLabelOf: (trip) => '${trip.tripOrder}일차',
                      onAdd: (_, _, _) async => 1,
                      onUndo: (_) async {},
                    ),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await _submit(tester, '없는곳');
    search.pending['없는곳']!.complete(const []);
    await tester.pump();
    await tester.tap(find.text('찾는 곳이 없나요? 지도에서 직접 찍기'));
    await tester.pumpAndSettle();

    expect(exit, isA<SearchManualPin>());
    expect((exit! as SearchManualPin).tripId, 11);
  });

  testWidgets('같은 곳을 여러 일차에 담아도 일차별로 담음 표시·취소가 따로 동작한다', (tester) async {
    final search = _ControlledSearch();
    var nextPlaceId = 100;
    final added = <(int, int)>[];
    final undone = <int>[];
    await _pumpSearch(
      tester,
      search: search,
      addTarget: SearchAddTarget(
        trips: _trips,
        initialTripId: 10,
        tripLabelOf: (trip) => '${trip.tripOrder}일차',
        onAdd: (candidate, tripId, _) async {
          final placeId = nextPlaceId++;
          added.add((tripId, placeId));
          return placeId;
        },
        onUndo: (placeId) async => undone.add(placeId),
      ),
    );
    await _submit(tester, '타워');
    search.pending['타워']!.complete([_candidate('도쿄 타워')]);
    await tester.pump();

    await tester.tap(find.text('1일차에 담기'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '2일차'));
    await tester.pump();
    await tester.tap(find.text('2일차에 담기'));
    await tester.pumpAndSettle();
    expect(added, [(10, 100), (11, 101)]);

    // 1일차로 돌아와도 담음 표시가 남아 다시 담을 수 없다.
    await tester.tap(find.widgetWithText(ChoiceChip, '1일차'));
    await tester.pump();
    expect(find.text('담음 ✓'), findsOneWidget);
    expect(find.text('1일차에 담기'), findsNothing);

    // 2일차 추가를 취소해도 1일차 표시는 남는다.
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(undone, [101]);
    expect(find.text('담음 ✓'), findsOneWidget, reason: '1일차 표시는 그대로');
    await tester.tap(find.widgetWithText(ChoiceChip, '2일차'));
    await tester.pump();
    expect(find.text('2일차에 담기'), findsOneWidget);
  });

  testWidgets('행 본문을 누르면 검색 화면 위에서 미리보기를 열고, 저장 뒤에도 결과에 머문다(A5)', (
    tester,
  ) async {
    final search = _ControlledSearch();
    final added = <(String, int, String?)>[];
    SearchExit? exit;
    var isExited = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [serviceSearchProvider.overrideWithValue(search)],
        child: MaterialApp(
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                exit = await Navigator.push<SearchExit>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ScreenSearchHook(
                      travel: _tokyoTravel,
                      addTarget: SearchAddTarget(
                        trips: _trips,
                        initialTripId: 10,
                        tripLabelOf: (trip) => '${trip.tripOrder}일차',
                        onAdd: (candidate, tripId, userLabel) async {
                          added.add((candidate.title, tripId, userLabel));
                          return 7;
                        },
                        onUndo: (_) async {},
                      ),
                    ),
                  ),
                );
                isExited = true;
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await _submit(tester, '타워');
    search.pending['타워']!.complete([
      for (var index = 0; index < 20; index++) _candidate('타워 $index'),
    ]);
    await tester.pump();

    // 결과를 아래로 스크롤한 뒤 행 본문을 누른다.
    await tester.scrollUntilVisible(
      find.text('타워 15'),
      200,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    final scrollOffset = _resultScrollOffset(tester);
    await tester.tap(find.text('타워 15'));
    await tester.pumpAndSettle();
    expect(isExited, isFalse, reason: '검색 화면을 닫지 않는다');

    await tester.enterText(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      ),
      '전망대',
    );
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.widgetWithText(ChoiceChip, '2일차'),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('2일차에 추가'));
    await tester.pumpAndSettle();

    expect(added, [('타워 15', 11, '전망대')]);
    expect(find.byType(BottomSheet), findsNothing);
    expect(isExited, isFalse);
    expect(exit, isNull);
    expect(find.text('2일차에 담았어요'), findsOneWidget);
    expect(find.text('타워 15'), findsOneWidget, reason: '결과가 그대로 남는다');
    expect(_resultScrollOffset(tester), scrollOffset, reason: '스크롤 위치도 그대로다');
  });

  group('UI v4 C: 담기 흐름의 직접 핀 입구와 DAY 칩', () {
    const manualPinText = '찾는 곳이 없나요? 지도에서 직접 찍기';

    SearchAddTarget addTarget() => SearchAddTarget(
      trips: _trips,
      initialTripId: 10,
      tripLabelOf: (trip) => '${trip.tripOrder}일차',
      tripChipLabelOf: (trip) => 'DAY 0${trip.tripOrder}',
      onAdd: (_, _, _) async => 1,
      onAddName: (_, _) async => 5,
      onUndo: (_) async {},
    );

    testWidgets('검색 전에도 직접 핀 링크가 있고, 일차 칩은 DAY 모노 표기다', (tester) async {
      await _pumpSearch(
        tester,
        search: _ControlledSearch(),
        addTarget: addTarget(),
      );
      await tester.pump();
      expect(find.text(manualPinText), findsOneWidget);
      expect(find.text('DAY 01'), findsOneWidget);
      expect(find.text('DAY 02'), findsOneWidget);
      expect(
        find.bySemanticsLabel('1일차'),
        findsOneWidget,
        reason: '보이는 글자는 DAY 01, 읽어 주는 글자는 1일차',
      );
    });

    for (final (name, failure) in [
      ('검색 실패', SearchFailure.network),
      ('검색 제한(429)', SearchFailure.quotaExceeded),
    ]) {
      testWidgets('$name 상태에도 직접 핀 링크가 있다', (tester) async {
        final search = _ControlledSearch();
        await _pumpSearch(tester, search: search, addTarget: addTarget());
        await _submit(tester, '타워');
        search.pending['타워']!.completeError(
          SearchException('down', failure: failure),
        );
        await tester.pump();
        expect(find.text(manualPinText), findsOneWidget);
        await tester.tap(find.text('1일차에 이름만 담기'));
        await tester.pumpAndSettle();
        expect(find.text('일정 보기'), findsOneWidget);
      });
    }

    testWidgets('결과가 없을 때와 있을 때도 직접 핀 링크가 있다', (tester) async {
      final search = _ControlledSearch();
      await _pumpSearch(tester, search: search, addTarget: addTarget());
      await _submit(tester, '없는 곳');
      search.pending['없는 곳']!.complete([]);
      await tester.pump();
      expect(find.text(manualPinText), findsOneWidget);

      await _submit(tester, '타워');
      search.pending['타워']!.complete([_candidate('도쿄 타워')]);
      await tester.pump();
      expect(find.text('도쿄 타워'), findsOneWidget);
      expect(find.text(manualPinText), findsOneWidget);
    });
  });
}
