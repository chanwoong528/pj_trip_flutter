import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pj_trip/components/ui/home_departures.dart';
import 'package:pj_trip/components/ui/ticket_deck.dart';
import 'package:pj_trip/components/ui/travel_card.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_home.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/pods_travel.dart';

const _screenSize = Size(390, 844);

ModelTravel _travel(int id) {
  return ModelTravel(
    id: id,
    travelName: '여행 $id',
    placeName: '부산광역시',
    lat: 35.1796,
    lng: 129.0756,
    trips: [ModelTrip(id: id, travelId: id, tripName: 'Day 1', tripOrder: 1)],
  );
}

/// 날짜 없는 여행 5개. 홈 순서는 id 큰 것 먼저다(5, 4, 3, 2, 1).
final _fiveTravels = [for (int id = 1; id <= 5; id++) _travel(id)];

Widget _app(
  List<ModelTravel> travels, {
  double textScale = 1,
  Future<List<ModelTravel>> Function()? load,
}) {
  return ProviderScope(
    overrides: [
      travelListProvider.overrideWith(
        (ref) async => load == null ? travels : await load(),
      ),
    ],
    child: MaterialApp(
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: app!,
      ),
      routes: {'/map': (context) => const Scaffold(body: Text('map-opened'))},
      home: const ScreenHomeHook(),
    ),
  );
}

Finder _cardOf(int travelId) => find.byWidgetPredicate(
  (widget) => widget is TravelCard && widget.travel.id == travelId,
);

final _deck = find.byType(TicketDeck);

/// 덱 맨 앞(원래 너비) 카드의 여행 id. 뒤 카드는 작게 그려진다.
int _frontTravelId(WidgetTester tester) {
  final frontWidth = _screenSize.width - 40;
  final cards = tester.widgetList<TravelCard>(find.byType(TravelCard));
  final fronts = [
    for (final card in cards)
      if ((tester.getSize(_cardOf(card.travel.id)).width -
                      tester.getRect(_cardOf(card.travel.id)).width)
                  .abs() <
              0.5 &&
          (tester.getRect(_cardOf(card.travel.id)).width - frontWidth).abs() <
              0.5)
        card.travel.id,
  ];
  expect(fronts, hasLength(1), reason: '맨 앞 카드는 한 장이어야 한다');
  return fronts.single;
}

double _cardExtent() => ticketDeckCardExtent(TextScaler.noScaling);

Future<void> _pumpDeck(WidgetTester tester, {double textScale = 1}) async {
  await tester.pumpWidget(_app(_fiveTravels, textScale: textScale));
  await tester.pumpAndSettle();
}

Future<void> _dragDeck(WidgetTester tester, double dy) async {
  await tester.drag(_deck, Offset(0, dy));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.physicalSize = _screenSize;
    view.devicePixelRatio = 1;
  });

  tearDown(
    () => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first
        .reset(),
  );

  testWidgets('저장된 여행을 읽지 못해도 홈에서 다시 시도해 열 수 있다', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      _app(
        const [],
        load: () async {
          if (++attempts == 1) throw StateError('load failed');
          return [_travel(7)];
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(_cardOf(7), findsOneWidget);
    await tester.tap(_cardOf(7));
    await tester.pumpAndSettle();
    expect(find.text('map-opened'), findsOneWidget);
  });

  testWidgets('백업에 모든 여행의 개인 메모가 들어가는지 확인한 뒤 취소할 수 있다', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(_app(_fiveTravels, textScale: 2));
    await tester.pumpAndSettle();
    final more = find.byTooltip('백업 및 데이터 출처');
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.text('전체 일정 백업'), findsOneWidget);
    await tester.tap(find.text('백업 내보내기'));
    await tester.pumpAndSettle();
    expect(find.textContaining('모든 여행의 일정과 개인 메모'), findsOneWidget);
    expect(find.textContaining('사진을 제외한 JSON'), findsOneWidget);
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isFalse,
    );
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(find.textContaining('암호화 없이'), findsOneWidget);
    await tester.ensureVisible(find.text('취소'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.text('백업 가져오기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('여행이 5개면 정렬 첫 번째가 덱 맨 앞, 위치는 1 / 5', (tester) async {
    await _pumpDeck(tester);

    expect(find.text('BOARDING PASSES · 5'), findsOneWidget);
    expect(_deck, findsOneWidget);
    expect(_frontTravelId(tester), 5);
    expect(find.text('1 / 5'), findsOneWidget);
    // 뒤 카드 두 장만 그려지고, 앞 카드 위로 조금씩 삐져나온다.
    expect(find.byType(TravelCard), findsNWidgets(3));
    final frontTop = tester.getRect(_cardOf(5)).top;
    final secondTop = tester.getRect(_cardOf(4)).top;
    final thirdTop = tester.getRect(_cardOf(3)).top;
    expect(secondTop, lessThan(frontTop));
    expect(thirdTop, lessThan(secondTop));
    expect(
      tester.getRect(_cardOf(4)).width,
      lessThan(tester.getRect(_cardOf(5)).width),
    );
    expect(find.textContaining('전체 보기'), findsNothing);
  });

  testWidgets('덱을 위로 끌어 놓으면 다음 카드가 앞으로 맞춰진다', (tester) async {
    await _pumpDeck(tester);

    await _dragDeck(tester, -_cardExtent() * 0.7);

    expect(_frontTravelId(tester), 4);
    expect(find.text('2 / 5'), findsOneWidget);
  });

  testWidgets('조금만 끌다 놓으면 원래 카드로 돌아온다', (tester) async {
    await _pumpDeck(tester);

    await _dragDeck(tester, -_cardExtent() * 0.3);

    expect(_frontTravelId(tester), 5);
    expect(find.text('1 / 5'), findsOneWidget);
  });

  testWidgets('아래로 끌면 이전 카드로 돌아간다', (tester) async {
    await _pumpDeck(tester);
    await _dragDeck(tester, -_cardExtent() * 0.7);
    expect(find.text('2 / 5'), findsOneWidget);

    await _dragDeck(tester, _cardExtent() * 0.7);

    expect(_frontTravelId(tester), 5);
    expect(find.text('1 / 5'), findsOneWidget);
  });

  testWidgets('빠르게 튕기면 거리가 짧아도 한 장만 넘어간다', (tester) async {
    await _pumpDeck(tester);

    await tester.fling(_deck, const Offset(0, -60), 3000);
    await tester.pumpAndSettle();
    expect(_frontTravelId(tester), 4);
    expect(find.text('2 / 5'), findsOneWidget);

    await tester.fling(_deck, Offset(0, -_cardExtent() * 1.4), 5000);
    await tester.pumpAndSettle();
    expect(find.text('3 / 5'), findsOneWidget);
  });

  testWidgets('처음과 끝을 넘어가지 않는다', (tester) async {
    await _pumpDeck(tester);

    await _dragDeck(tester, _cardExtent());
    await tester.fling(_deck, const Offset(0, 120), 3000);
    await tester.pumpAndSettle();
    expect(_frontTravelId(tester), 5);
    expect(find.text('1 / 5'), findsOneWidget);

    for (var step = 0; step < 6; step++) {
      await tester.fling(_deck, const Offset(0, -120), 3000);
      await tester.pumpAndSettle();
    }
    expect(_frontTravelId(tester), 1);
    expect(find.text('5 / 5'), findsOneWidget);
  });

  testWidgets('끝을 길게 끌거나 터치가 취소돼도 앞 티켓을 잃지 않는다', (tester) async {
    await _pumpDeck(tester);
    final gesture = await tester.startGesture(tester.getCenter(_deck));
    await gesture.moveBy(const Offset(0, 30));
    await gesture.moveBy(const Offset(0, 3000));
    await tester.pump();
    expect(_cardOf(5), findsOneWidget);
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(_frontTravelId(tester), 5);
    expect(find.text('1 / 5'), findsOneWidget);
  });

  testWidgets('덱 바깥을 끌면 페이지가 스크롤된다', (tester) async {
    await _pumpDeck(tester);

    final deckTop = tester.getTopLeft(_deck).dy;
    await tester.dragFrom(
      tester.getTopLeft(find.byType(HomeDepartures)) + const Offset(40, 40),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(_deck).dy, lessThan(deckTop));
    expect(_frontTravelId(tester), 5);
  });

  testWidgets('삐져나온 뒤 카드 띠를 탭하면 그 카드가 앞으로 오고 열리지 않는다', (tester) async {
    await _pumpDeck(tester);

    final frontTop = tester.getRect(_cardOf(5)).top;
    final secondRect = tester.getRect(_cardOf(4));
    await tester.tapAt(
      Offset(secondRect.center.dx, (secondRect.top + frontTop) / 2),
    );
    await tester.pumpAndSettle();

    expect(_frontTravelId(tester), 4);
    expect(find.text('2 / 5'), findsOneWidget);
    expect(find.text('map-opened'), findsNothing);
  });

  testWidgets('앞 카드를 탭하면 그 여행이 열린다', (tester) async {
    await _pumpDeck(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ScreenHomeHook)),
    );

    await tester.tap(_cardOf(5));
    await tester.pumpAndSettle();

    expect(find.text('map-opened'), findsOneWidget);
    expect(container.read(currentTravelProvider)?.id, 5);
  });

  testWidgets('모든 티켓을 넘기지 않고 여행 이름·도시·연도로 찾아 바로 연다', (tester) async {
    final travel = ModelTravel(
      id: 77,
      travelName: '겨울 휴가',
      placeName: 'London',
      lat: 51.51,
      lng: -0.12,
      startDate: DateTime(2023, 12, 31),
      trips: const [
        ModelTrip(id: 20, travelId: 77, tripName: 'day 1', tripOrder: 1),
        ModelTrip(id: 21, travelId: 77, tripName: 'day 2', tripOrder: 2),
      ],
    );
    await tester.pumpWidget(_app([..._fiveTravels, travel]));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ScreenHomeHook)),
    );
    expect(_cardOf(77), findsNothing);
    await tester.tap(find.byTooltip('내 여행 찾기'));
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    await tester.enterText(field, '제주');
    await tester.pump();
    expect(find.text('일치하는 여행이 없어요.'), findsOneWidget);
    await tester.tap(
      find.byTooltip(
        MaterialLocalizations.of(tester.element(field)).clearButtonTooltip,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    await tester.enterText(field, '  겨울  LONDON  2024  ');
    await tester.pump();
    expect(find.text('겨울 휴가'), findsOneWidget);
    await tester.tap(find.text('겨울 휴가'));
    await tester.pumpAndSettle();
    expect(find.text('map-opened'), findsOneWidget);
    expect(container.read(currentTravelProvider)?.id, 77);
  });

  testWidgets('장소 검색은 일차별 첫 일치 결과만 보여 주고 메모나 별칭 뒤의 원래 검색어는 제외한다', (
    tester,
  ) async {
    final travel = _travel(1).copyWith(
      trips: [
        for (var day = 1; day <= 2; day++)
          ModelTrip(
            id: day,
            travelId: 1,
            tripName: '',
            tripOrder: day,
            places: [
              for (var i = 0; i < 2; i++)
                ModelPlace(
                  id: day * 10 + i,
                  tripId: day,
                  placeOrder: i,
                  provider: PlaceProvider.kakao,
                  providerPlaceId: 'private-id-$day-$i',
                  userLabel: i == 0 ? 'CAFE 해변' : 'CAFE 골목',
                  userQuery: '커피',
                  memo: '비밀 예약번호',
                ),
            ],
          ),
      ],
    );
    await tester.pumpWidget(_app([travel]));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('내 여행 찾기'));
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    for (final query in ['예약번호', 'private-id', '커피']) {
      await tester.enterText(field, query);
      await tester.pump();
      expect(find.text('일치하는 여행이 없어요.'), findsOneWidget);
    }
    await tester.enterText(field, '부산 cafe');
    await tester.pump();
    expect(find.text('1일차 · CAFE 해변'), findsOneWidget);
    expect(find.text('2일차 · CAFE 해변'), findsOneWidget);
    expect(find.textContaining('CAFE 골목'), findsNothing);
    await tester.tap(find.text('2일차 · CAFE 해변'));
    await tester.pumpAndSettle();
    expect(
      ModalRoute.settingsOf(tester.element(find.text('map-opened')))?.arguments,
      2,
    );
  });

  testWidgets('공유 영역에 뒷장의 색 띠와 여행명이 함께 보인다', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(key: key, child: _app(_fiveTravels)),
    );
    await tester.pumpAndSettle();
    final front = tester.getRect(_cardOf(5));
    await tester.drag(_cardOf(5), const Offset(110, 0));
    await tester.pumpAndSettle();
    final back = tester.getRect(_cardOf(4));
    final button = tester.getRect(find.widgetWithText(TextButton, '공유'));
    final title = tester.getRect(find.text('여행 4'));
    final x = back.left.round() + 9;
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      try {
        final data = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        int pixel(int x, int y) => data.getUint32(4 * (image.width * y + x));
        // 앞 티켓 윗변의 위·아래가 같은 뒷장 머리 띠다. 그 아래는 종이색이다.
        final top = front.top.round();
        final band = pixel(x, top - 4);
        expect(pixel(x, top + 8), band);
        expect(pixel(x, top + 40), isNot(band));
        // 같은 색의 빈 사각형으로 대체하는 회귀도 실제 렌더링에서 검출한다.
        final ink = [
          for (var y = title.top.ceil(); y < title.bottom.floor(); y++)
            for (var i = title.left.ceil(); i < button.right.floor(); i++)
              if (pixel(i, y) != band) pixel(i, y),
        ];
        expect(ink, isNotEmpty);
      } finally {
        image.dispose();
      }
    });
  });

  testWidgets('공유를 열고 덱을 넘긴 뒤 다른 여행을 밀면 버튼이 겹치지 않는다', (tester) async {
    await _pumpDeck(tester, textScale: 1.5);
    await _dragDeck(tester, -_cardExtent() * .9);
    expect(_frontTravelId(tester), 4);
    await tester.drag(_cardOf(4), const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(find.text('공유').hitTestable(), findsOneWidget);
    await _dragDeck(tester, _cardExtent() * .9);
    expect(_frontTravelId(tester), 5);
    expect(find.text('공유'), findsNothing);
    await tester.drag(_cardOf(5), const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(find.text('공유'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('공유 글자를 누르면 원만 내려가고 취소하면 미리 보기 없이 돌아온다', (tester) async {
    await _pumpDeck(tester);
    await tester.drag(_cardOf(5), const Offset(120, 0));
    await tester.pumpAndSettle();

    final icon = find.byIcon(CupertinoIcons.share);
    final label = find.text('공유');
    final restingCenter = tester.getCenter(icon);
    final labelCenter = tester.getCenter(label);
    final press = await tester.startGesture(labelCenter);
    await tester.pumpAndSettle();
    expect(tester.getCenter(icon).dy, greaterThan(restingCenter.dy));
    expect(tester.getCenter(label), labelCenter);
    await press.cancel();
    await tester.pumpAndSettle();
    expect(tester.getCenter(icon), restingCenter);
    expect(find.text('보내기 전에 확인'), findsNothing);
  });

  testWidgets('앞 카드를 오른쪽으로 밀어 공유하면 공유 미리 보기가 열린다', (tester) async {
    await _pumpDeck(tester);

    await tester.drag(_cardOf(5), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(find.text('1 / 5'), findsOneWidget);
    await tester.tap(find.text('공유'));
    await tester.pumpAndSettle();

    expect(find.text('보내기 전에 확인'), findsOneWidget);
    // 이 여행들은 장소가 없어 본문 대신 "보낼 장소가 없다" 안내가 보인다.
    expect(find.byKey(const ValueKey('share-nothing-to-send')), findsOneWidget);
  });

  testWidgets('화면 낭독기는 조절 동작으로 모든 여행을 차례로 옮겨 다닌다', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpDeck(tester);

    // 위치("n / 5")를 값으로 읽어 주는 덱 노드.
    final adjustable = find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          (widget.properties.value?.endsWith(' / 5') ?? false),
    );
    expect(
      tester.getSemantics(adjustable),
      matchesSemantics(
        value: '여행 5, 1 / 5',
        increasedValue: '여행 4, 2 / 5',
        hasIncreaseAction: true,
      ),
    );

    final visited = <String>[];
    for (var step = 0; step < 4; step++) {
      tester.widget<Semantics>(adjustable.first).properties.onIncrease!.call();
      await tester.pumpAndSettle();
      visited.add(tester.getSemantics(adjustable.first).value);
    }
    expect(visited, [
      '여행 4, 2 / 5',
      '여행 3, 3 / 5',
      '여행 2, 4 / 5',
      '여행 1, 5 / 5',
    ]);
    expect(_frontTravelId(tester), 1);
    semantics.dispose();
  });

  testWidgets('해가 바뀌는 긴 날짜도 앞 티켓의 폭을 줄이지 않는다', (tester) async {
    final trip = ModelTravel(
      id: 12,
      travelName: '새해 부산 여행',
      placeName: '부산',
      lat: 35.18,
      lng: 129.08,
      startDate: DateTime(DateTime.now().year + 1, 12, 31),
      trips: const [
        ModelTrip(id: 1, travelId: 12, tripName: '', tripOrder: 1),
        ModelTrip(id: 2, travelId: 12, tripName: '', tripOrder: 2),
      ],
    );
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpWidget(_app([trip, _travel(5)], textScale: 1.5));
    await tester.pumpAndSettle();
    final date = find.textContaining('12월 31일');
    expect(date, findsOneWidget);
    final ticket = tester.getRect(_cardOf(trip.id));
    expect(ticket.width, closeTo(280, 0.5));
    expect(ticket.contains(tester.getCenter(date)), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('텍스트 1.5배에서도 덱 카드가 넘치지 않는다', (tester) async {
    await _pumpDeck(tester, textScale: 1.5);

    expect(tester.takeException(), isNull);
    expect(find.text('1 / 5'), findsOneWidget);
    await _dragDeck(
      tester,
      -ticketDeckCardExtent(TextScaler.linear(1.5)) * 0.7,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('2 / 5'), findsOneWidget);
  });

  for (final count in [0, 1]) {
    testWidgets('여행이 $count개면 덱 없이 홈이 정상으로 그려진다', (tester) async {
      await tester.pumpWidget(
        _app([for (int id = 1; id <= count; id++) _travel(id)]),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('1 / $count'), findsNothing);
      expect(find.byTooltip('내 여행 찾기'), findsNothing);
      expect(find.byType(TravelCard), findsNWidgets(count));
      expect(find.byType(HomeDepartures), findsOneWidget);
      if (count == 0) expect(find.text('계획된 여행이 없습니다'), findsOneWidget);

      final homeScroll = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      homeScroll.jumpTo(homeScroll.maxScrollExtent);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
