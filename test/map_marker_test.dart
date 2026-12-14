import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/components/ui/marker_icon.dart';
import 'package:pj_trip/components/ui/place_category_badge.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/map_pin.dart';
import 'package:pj_trip/domain/place_category.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';

String _placeLabel(int order) => '장소 $order';

PlaceView _kakaoView({
  required int id,
  required PlaceCategory liveCategory,
  PlaceCategory? userCategory,
}) {
  return PlaceView(
    place: ModelPlace(
      id: id,
      tripId: 1,
      placeOrder: id - 1,
      provider: PlaceProvider.kakao,
      providerPlaceId: 'k$id',
      userCategory: userCategory,
    ),
    order: id,
    resolution: Resolved(
      ResolvedPlace(
        title: '카카오 $id',
        point: GeoPoint(35.1 + id / 100, 129.1),
        category: liveCategory,
        fetchedAt: DateTime(2026, 12, 14),
      ),
    ),
  );
}

void main() {
  group('mapPinsOf 분류', () {
    test('지도 핀은 목록과 같은 분류를 가진다(사용자 분류가 먼저)', () {
      final pins = mapPinsOf(
        [
          _kakaoView(id: 1, liveCategory: PlaceCategory.food),
          _kakaoView(
            id: 2,
            liveCategory: PlaceCategory.food,
            userCategory: PlaceCategory.drink,
          ),
        ],
        _placeLabel,
        isKakaoMap: true,
      );

      expect(pins.map((pin) => pin.category), [
        PlaceCategory.food,
        PlaceCategory.drink,
      ]);
      expect(pins.every((pin) => !pin.showsPinIcon), isTrue);
    });

    test('분류를 고르지 않은 직접 핀은 핀 아이콘을 쓴다', () {
      const manualPin = PlaceView(
        place: ModelPlace(
          id: 3,
          tripId: 1,
          placeOrder: 0,
          provider: PlaceProvider.pin,
          pin: GeoPoint(35.2, 129.2),
        ),
        order: 1,
        resolution: LocalOnly(),
      );

      final pin = mapPinsOf([manualPin], _placeLabel, isKakaoMap: true).single;

      expect(pin.showsPinIcon, isTrue);
      final look = categoryLookFor(
        pin.category,
        showsPinIcon: pin.showsPinIcon,
      );
      expect(look.icon, CupertinoIcons.pin_fill);
      expect(look.color, AppPalette.categoryEtc);
    });

    test('분류가 바뀌면 지도를 다시 그린다', () {
      final before = mapPinsOf(
        [_kakaoView(id: 1, liveCategory: PlaceCategory.food)],
        _placeLabel,
        isKakaoMap: true,
      );
      final after = mapPinsOf(
        [
          _kakaoView(
            id: 1,
            liveCategory: PlaceCategory.food,
            userCategory: PlaceCategory.stay,
          ),
        ],
        _placeLabel,
        isKakaoMap: true,
      );

      expect(pinsDrawKey(before), isNot(pinsDrawKey(after)));
    });
  });

  test('분류마다 색이 모두 다르다', () {
    final colors = PlaceCategory.values.map(placeCategoryColor).toSet();
    expect(colors.length, PlaceCategory.values.length);
  });

  testWidgets('지도 마커는 분류 색 원에 아이콘과 순서 번호를 함께 그린다', (tester) async {
    final look = categoryLookFor(PlaceCategory.drink, showsPinIcon: false);
    await tester.pumpWidget(Center(child: MarkerIcon(number: 3, look: look)));

    expect(find.byIcon(Icons.local_cafe_rounded), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    final circleColors = tester
        .widgetList<Container>(find.byType(Container))
        .map((container) => container.decoration)
        .whereType<BoxDecoration>()
        .map((decoration) => decoration.color);
    expect(circleColors, contains(AppPalette.categoryDrink));
    expect(
      tester.getSize(find.byType(MarkerIcon)),
      const Size.square(MarkerIcon.size),
    );
  });
}
