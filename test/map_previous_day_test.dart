import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/components/ui/bot_sheet_place_quick.dart';
import 'package:pj_trip/components/ui/dashed_line.dart';
import 'package:pj_trip/components/ui/marker_icon.dart';
import 'package:pj_trip/components/ui/place_category_badge.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/map_pin.dart';
import 'package:pj_trip/domain/place_category.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';

String _placeLabel(int order) => '장소 $order';

const GeoPoint _travelCenter = GeoPoint(35.1, 129.0);

PlaceView _kakaoView(int order, {PlaceResolution? resolution}) {
  return PlaceView(
    place: ModelPlace(
      id: 100 + order,
      tripId: 1,
      placeOrder: order - 1,
      provider: PlaceProvider.kakao,
      providerPlaceId: 'k$order',
    ),
    order: order,
    resolution:
        resolution ??
        Resolved(
          ResolvedPlace(
            title: '카카오 $order',
            address: '부산 $order',
            point: GeoPoint(35.0 + order / 100, 129.0),
            category: PlaceCategory.food,
            fetchedAt: DateTime(2026, 12, 14),
          ),
        ),
  );
}

PlaceView _googleView(int order) {
  return PlaceView(
    place: ModelPlace(
      id: 200 + order,
      tripId: 1,
      placeOrder: order - 1,
      provider: PlaceProvider.google,
      providerPlaceId: 'g$order',
    ),
    order: order,
    resolution: Resolved(
      ResolvedPlace(
        title: 'Google $order',
        point: const GeoPoint(35.2, 129.2),
        fetchedAt: DateTime(2026, 12, 14),
      ),
    ),
  );
}

PreviousDayPin? _pick(List<PlaceView> views, {bool isKakaoMap = true}) {
  return previousDayLastPinOf(
    views.reversed,
    _placeLabel,
    isKakaoMap: isKakaoMap,
    dayOrder: 1,
  );
}

MapPin _todayPin(int order) {
  return MapPin(
    id: order,
    order: order,
    point: GeoPoint(35.5 + order / 100, 129.5),
    title: '오늘 $order',
  );
}

Widget _app(Widget child) {
  return MaterialApp(
    locale: const Locale('ko'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

void main() {
  group('previousDayLastPinOf', () {
    test('앞 일차에 장소가 없으면 null', () {
      expect(_pick([]), isNull);
    });

    test('좌표가 있는 장소가 없으면 null', () {
      final pick = _pick([
        _kakaoView(1, resolution: const NotFound()),
        _kakaoView(2, resolution: const Offline()),
      ]);
      expect(pick, isNull);
    });

    test('지도와 공급자가 맞지 않는 장소는 건너뛴다', () {
      // 마지막(구글)은 카카오 지도에 그릴 수 없어, 그 앞 카카오 장소를 고른다.
      final pick = _pick([_kakaoView(1), _googleView(2)]);
      expect(pick?.pin.id, 101);

      expect(_pick([_kakaoView(1)], isKakaoMap: false), isNull);
    });

    test('그릴 수 있는 마지막 장소를 어제 핀으로 고른다', () {
      final pick = _pick([
        _kakaoView(1),
        _kakaoView(2),
        _kakaoView(3, resolution: const NotFound()),
      ]);
      expect(pick, isNotNull);
      expect(pick!.pin.id, 102);
      expect(pick.pin.order, 2);
      expect(pick.pin.previousDayOrder, 1);
      expect(pick.pin.isPreviousDay, isTrue);
      expect(pick.view.place.id, 102);
    });

    test('더 뒤 장소를 아직 찾는 중이면 기다린다(앞 장소로 먼저 그리지 않는다)', () {
      final loadingLast = PlaceView(place: _kakaoView(2).place, order: 2);
      expect(_pick([_kakaoView(1), loadingLast]), isNull);
    });

    test('필요한 만큼만 읽는다(앞쪽 장소는 조회하지 않는다)', () {
      var readCount = 0;
      final views = [_kakaoView(1), _kakaoView(2), _kakaoView(3)];
      final lazyFromLast = views.reversed.map((view) {
        readCount++;
        return view;
      });
      previousDayLastPinOf(
        lazyFromLast,
        _placeLabel,
        isKakaoMap: true,
        dayOrder: 1,
      );
      expect(readCount, 1);
    });
  });

  group('어제 핀 카메라·선·draw key', () {
    final previousPin = _pick([_kakaoView(1)])!.pin;

    test('오늘 핀이 있으면 오늘 핀과 어제 핀을 함께 담는다', () {
      final points = tripCameraPointsOf(
        [_todayPin(1), _todayPin(2)],
        previousDayPin: previousPin,
        travelCenter: _travelCenter,
      );
      expect(points, [
        _todayPin(1).point,
        _todayPin(2).point,
        previousPin.point,
      ]);
    });

    test('오늘 핀이 없으면 어제 핀과 여행지를 담는다', () {
      final points = tripCameraPointsOf(
        [],
        previousDayPin: previousPin,
        travelCenter: _travelCenter,
      );
      expect(points, [previousPin.point, _travelCenter]);
    });

    test('둘 다 없으면 빈 목록(여행지 기본 카메라)', () {
      expect(tripCameraPointsOf([], travelCenter: _travelCenter), isEmpty);
    });

    test('어제 핀에서 오늘 첫 핀까지 잇는다', () {
      expect(previousDayBridgeOf([_todayPin(1), _todayPin(2)], previousPin), [
        previousPin.point,
        _todayPin(1).point,
      ]);
      expect(previousDayBridgeOf([], previousPin), isNull);
      expect(previousDayBridgeOf([_todayPin(1)], null), isNull);
    });

    test('어제 핀이 생기거나 바뀌면 draw key가 바뀐다', () {
      final pins = [_todayPin(1)];
      final withoutPrevious = pinsDrawKey(pins);
      final withPrevious = pinsDrawKey(pins, previousDayPin: previousPin);
      final otherPrevious = pinsDrawKey(
        pins,
        previousDayPin: _pick([_kakaoView(1), _kakaoView(2)])!.pin,
      );

      expect(withPrevious, isNot(withoutPrevious));
      expect(otherPrevious, isNot(withPrevious));
    });
  });

  testWidgets('어제 마커는 또렷하게 그리고 점선 테두리와 "어제" 배지를 쓴다', (tester) async {
    final look = categoryLookFor(PlaceCategory.food, showsPinIcon: false);
    await tester.pumpWidget(
      Center(
        child: MarkerIcon.previousDay(label: '어제', look: look),
      ),
    );

    expect(find.text('어제'), findsOneWidget);
    expect(find.text('1'), findsNothing);
    expect(find.byType(Opacity), findsNothing, reason: '흐리게 하지 않는다');
    final dashedBorders = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .where((paint) => paint.foregroundPainter is DashedBorderPainter);
    expect(dashedBorders, hasLength(1));
  });

  testWidgets('오늘 마커에는 점선 테두리가 없다', (tester) async {
    final look = categoryLookFor(PlaceCategory.food, showsPinIcon: false);
    await tester.pumpWidget(Center(child: MarkerIcon(number: 1, look: look)));

    final dashedBorders = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .where((paint) => paint.foregroundPainter is DashedBorderPainter);
    expect(dashedBorders, isEmpty);
  });

  group('빠른 동작 시트', () {
    testWidgets('길찾기와 자세히 보기를 보여 주고 콜백을 부른다', (tester) async {
      var directionsCount = 0;
      var detailCount = 0;
      await tester.pumpWidget(
        _app(
          BotSheetPlaceQuick(
            view: _kakaoView(2),
            onDirections: () => directionsCount++,
            onShowDetail: () => detailCount++,
          ),
        ),
      );

      expect(find.text('② 카카오 2'), findsOneWidget);
      expect(find.textContaining('부산 2'), findsOneWidget);
      expect(find.textContaining('일차 마지막 장소'), findsNothing);

      await tester.tap(find.text('길찾기'));
      await tester.tap(find.text('자세히 보기'));
      expect(directionsCount, 1);
      expect(detailCount, 1);
    });

    testWidgets('길찾기 링크가 없으면 버튼을 숨긴다', (tester) async {
      await tester.pumpWidget(
        _app(BotSheetPlaceQuick(view: _kakaoView(1), onShowDetail: () {})),
      );

      expect(find.text('길찾기'), findsNothing);
      expect(find.text('자세히 보기'), findsOneWidget);
    });

    testWidgets('앞 일차 장소면 "어제" 안내를 제목 위에 붙이고 번호는 뺀다', (tester) async {
      await tester.pumpWidget(
        _app(
          BotSheetPlaceQuick(
            view: _kakaoView(3),
            previousDayOrder: 1,
            onShowDetail: () {},
          ),
        ),
      );

      const notice = '어제 · 1일차 마지막 장소';
      expect(find.text(notice), findsOneWidget);
      expect(find.text('③ 카카오 3'), findsNothing);
      final noticeTop = tester.getTopLeft(find.text(notice)).dy;
      final titleTop = tester.getTopLeft(find.text('카카오 3')).dy;
      expect(noticeTop, lessThan(titleTop));
    });
  });
}
