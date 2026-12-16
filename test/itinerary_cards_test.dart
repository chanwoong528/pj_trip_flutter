import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/components/ui/itinerary_cards.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/l10n/gen/app_localizations_en.dart';
import 'package:pj_trip/l10n/gen/app_localizations_ko.dart';
import 'package:pj_trip/services/itinerary_cards.dart';

final _travel = ModelTravel(
  id: 1,
  travelName: '친구들과 겨울 여행',
  placeName: '공유 제외 도시',
  lat: 35.1796,
  lng: 129.0756,
  startDate: DateTime(2026, 12, 30),
  trips: [
    const ModelTrip(id: 1, travelId: 1, tripOrder: 1, tripName: ''),
    ModelTrip(
      id: 3,
      travelId: 1,
      tripOrder: 3,
      tripName: '공유 제외 일차 이름',
      places: [
        const ModelPlace(
          id: 101,
          tripId: 3,
          placeOrder: 2,
          provider: PlaceProvider.google,
          providerPlaceId: '공유 제외 ID',
          userQuery: '부산 맛집',
          userLabel: '점심',
          memo: '공유 제외 예약 번호',
          visitTime: '09:05',
        ),
        const ModelPlace(
          id: 102,
          tripId: 3,
          placeOrder: 3,
          provider: PlaceProvider.kakao,
          userQuery: '부산역',
          visitTime: '형식 오류',
        ),
        for (int i = 3; i <= 11; i++)
          ModelPlace(
            id: 100 + i,
            tripId: 3,
            placeOrder: i + 1,
            provider: PlaceProvider.unlinked,
          ),
      ],
    ),
    const ModelTrip(
      id: 4,
      travelId: 1,
      tripOrder: 4,
      tripName: '',
      places: [
        ModelPlace(
          id: 120,
          tripId: 4,
          placeOrder: 10,
          provider: PlaceProvider.kakao,
          userLabel: '숙소',
          visitTime: '00:00',
        ),
      ],
    ),
  ],
);

void main() {
  final ko = AppLocalizationsKo();

  test('빈 일차를 빼고 긴 일차의 날짜와 원래 순번을 유지한다', () {
    final pages = buildItineraryCards(
      travel: _travel,
      l10n: ko,
      labelOverrides: {},
    );
    expect(pages.map((page) => (page.day, page.part, page.parts)), [
      (3, 1, 3),
      (3, 2, 3),
      (3, 3, 3),
      (4, 1, 1),
    ]);
    expect(pages[1].date, DateTime(2027, 1, 1));
    expect(pages[2].stops.single, (number: 11, name: '장소 11', time: null));
    expect(pages.last.stops.single, (number: 1, name: '숙소', time: '00:00'));
    expect(pages.expand((page) => page.stops).map((stop) => stop.number), [
      ...List.generate(11, (i) => i + 1),
      1,
    ]);
  });

  test('선택한 일차에서 적은 이름, 저장한 이름, 검색어, 번호 순으로만 넣는다', () {
    final selection = _travel.copyWith(trips: [_travel.trips[1]]);
    final pages = buildItineraryCards(
      travel: selection,
      l10n: AppLocalizationsEn(),
      labelOverrides: {101: '  ', 103: '  잠깐 들를 곳  ', 120: '범위 밖'},
    );
    expect(pages.every((p) => p.day == 3), isTrue);
    final page = pages.first;
    expect(page.title, _travel.travelName);
    expect(page.stops[0], (number: 1, name: '점심', time: '09:05'));
    expect(page.stops[1], (number: 2, name: '부산역', time: null));
    expect(page.stops[2].name, '잠깐 들를 곳');
    expect(page.stops[3].name, 'Place 4');
    expect(pages.toString(), isNot(contains('공유 제외')));
    expect(pages.toString(), isNot(contains('범위 밖')));
    expect(pages.toString(), isNot(contains('35.1796')));
  });

  testWidgets('긴 이름도 세로형 PNG로 만들고 미리보기와 같은 크기로 디코딩된다', (tester) async {
    final page = buildItineraryCards(
      travel: _travel,
      l10n: ko,
      labelOverrides: {101: '긴 이름이 있는 장소 ' * 10},
    ).first;
    await tester.runAsync(() async {
      final card = await renderItineraryCard(page, ko);
      addTearDown(card.image.dispose);
      expect(card.png.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
      final codec = await ui.instantiateImageCodec(card.png);
      addTearDown(codec.dispose);
      final decoded = (await codec.getNextFrame()).image;
      addTearDown(decoded.dispose);
      expect(decoded.width, 1080);
      expect(decoded.height, greaterThan(decoded.width));
      expect(decoded.width, card.image.width);
      expect(decoded.height, card.image.height);
    });
  });

  testWidgets('여러 장 공유는 원래 순서로 보내고, 한 장 공유는 미리 본 파일만 사용한다', (tester) async {
    final pages = buildItineraryCards(
      travel: _travel,
      labelOverrides: {},
      l10n: ko,
    );
    await tester.runAsync(() async {
      final preview = await renderItineraryCard(pages[1], ko);
      addTearDown(preview.image.dispose);
      final batch = await itineraryAttachments(
        pages: pages,
        l10n: ko,
        selected: 1,
        preview: preview.png,
        all: true,
      ).toList();
      expect(batch.map((file) => file.name), [
        'day-03-01.png',
        'day-03-02.png',
        'day-03-03.png',
        'day-04-01.png',
      ]);
      expect(batch[1].png, same(preview.png));
      for (final file in batch) {
        expect(file.png.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
      }
      final current = await itineraryAttachments(
        pages: pages,
        l10n: ko,
        selected: 1,
        preview: preview.png,
        all: false,
      ).single;
      expect(current.name, 'day-03-02.png');
      expect(current.png, same(preview.png));
    });
  });

  testWidgets('공유 전 한 장씩 확인하고 다음 장에서 실제 장소 번호가 이어진다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showItineraryCards(
                context,
                travel: _travel.copyWith(
                  trips: [
                    _travel.trips[1].copyWith(
                      places: [
                        const ModelPlace(
                          id: 101,
                          tripId: 3,
                          placeOrder: 2,
                          provider: PlaceProvider.kakao,
                          providerPlaceId: '123',
                          userLabel: 'Lunch',
                          visitTime: '09:05',
                        ),
                        ..._travel.trips[1].places.skip(1),
                      ],
                    ),
                    _travel.trips.last,
                  ],
                ),
                labelOverrides: {106: 'Next stop'},
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final preview = find.descendant(
      of: find.byType(InteractiveViewer),
      matching: find.byType(RawImage),
    );
    Future<void> waitForCard() async {
      await tester.pump();
      // PNG 인코딩은 Flutter의 테스트 시계 밖에서 끝난다.
      for (int i = 0; i < 100 && preview.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(preview, findsOneWidget);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Open'));
    await waitForCard();
    expect(find.text(AppLocalizationsEn().cardSharePage), findsOneWidget);
    expect(find.text('Share all 4'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Place 1 09:05')), findsOneWidget);
    final attach = find.byKey(const ValueKey('card-attach-directions'));
    expect(tester.widget<SwitchListTile>(attach).value, isFalse);
    await tester.ensureVisible(attach);
    await tester.tap(attach);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(attach).value, isTrue);
    expect(find.textContaining('1. Lunch'), findsOneWidget);
    expect(find.text(AppLocalizationsEn().cardLinkHint), findsOneWidget);
    await tester.ensureVisible(find.byIcon(CupertinoIcons.chevron_right));
    await tester.tap(find.byIcon(CupertinoIcons.chevron_right));
    await waitForCard();
    expect(attach, findsNothing);
    expect(find.text(AppLocalizationsEn().cardLinkHint), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Place 6 Next stop')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Place 1 09:05')), findsNothing);
    await tester.tap(find.byIcon(CupertinoIcons.xmark));
    await tester.pumpAndSettle();
    expect(preview, findsNothing);
  });

  testWidgets('장소가 하나도 없으면 빈 이미지나 공유 시트를 열지 않는다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: SizedBox()),
      ),
    );
    await tester.pumpAndSettle();
    await showItineraryCards(
      tester.element(find.byType(Scaffold)),
      travel: _travel.copyWith(trips: [_travel.trips.first]),
      labelOverrides: {},
    );
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });
}
