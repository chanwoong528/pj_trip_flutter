import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/map_pin.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';
import 'package:pj_trip/services/service_navigation.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:pj_trip/utils/camera_math.dart';
import 'package:pj_trip/utils/guarded_save.dart';

MapPin _pin(int order, double lat, double lng) {
  return MapPin(
    id: order,
    order: order,
    point: GeoPoint(lat, lng),
    title: '$order',
  );
}

void main() {
  group('buildDirectionsUri (사용자 핀 좌표)', () {
    test('한국은 카카오맵 링크', () {
      final uri = buildDirectionsUri(
        name: '해운대, 부산',
        lat: 35.1587,
        lng: 129.1604,
      );

      expect(uri.host, 'map.kakao.com');
      expect(uri.toString(), endsWith(',35.1587,129.1604'));
      // 이름의 쉼표는 구분자와 섞이지 않도록 공백으로 바뀐다.
      expect(uri.pathSegments.last, '해운대  부산,35.1587,129.1604');
    });

    test('해외는 구글 지도 링크', () {
      final uri = buildDirectionsUri(
        name: 'Tokyo Tower',
        lat: 35.6586,
        lng: 139.7454,
      );

      expect(uri.host, 'www.google.com');
      expect(uri.queryParameters['destination'], '35.6586,139.7454');
    });
  });

  group('PlaceLinkTarget', () {
    test('카카오 장소는 ID로만 링크를 만든다(좌표 없음)', () {
      const target = PlaceLinkTarget(
        provider: PlaceProvider.kakao,
        label: '해운대해수욕장',
        providerPlaceId: '7942812',
      );

      expect(target.viewUri.toString(), 'https://place.map.kakao.com/7942812');
      expect(
        target.directionsUri.toString(),
        'https://map.kakao.com/link/to/7942812',
      );
    });

    test('구글 장소는 place_id를 넣는다', () {
      const target = PlaceLinkTarget(
        provider: PlaceProvider.google,
        label: '도쿄 타워',
        providerPlaceId: 'ChIJ_tower',
      );

      expect(target.viewUri!.queryParameters['query_place_id'], 'ChIJ_tower');
      expect(target.viewUri!.queryParameters['query'], '도쿄 타워');
      expect(
        target.directionsUri!.queryParameters['destination_place_id'],
        'ChIJ_tower',
      );
    });

    test('외부 URL 텍스트에는 API 상호 대신 사용자 이름이나 "장소"를 넣는다', () {
      const googleResult = PlaceCandidate(
        title: 'API상호',
        address: '',
        lat: 35.6586,
        lng: 139.7454,
        provider: PlaceProvider.google,
        providerPlaceId: 'ChIJ_tower',
      );
      final candidateLink = PlaceLinkTarget.ofCandidate(
        googleResult,
        fallbackLabel: '장소',
      )!;
      expect(candidateLink.directionsUri!.queryParameters['destination'], '장소');
      expect(candidateLink.viewUri.toString(), isNot(contains('API')));

      const unnamed = ModelPlace(
        id: 1,
        tripId: 1,
        placeOrder: 0,
        provider: PlaceProvider.google,
        providerPlaceId: 'ChIJ_tower',
      );
      const named = ModelPlace(
        id: 2,
        tripId: 1,
        placeOrder: 1,
        provider: PlaceProvider.google,
        providerPlaceId: 'ChIJ_tower',
        userLabel: '타워',
      );
      expect(
        PlaceLinkTarget.ofPlace(
          unnamed,
          fallbackLabel: '장소',
        ).viewUri!.queryParameters['query'],
        '장소',
      );
      expect(
        PlaceLinkTarget.ofPlace(
          named,
          fallbackLabel: '장소',
        ).directionsUri!.queryParameters['destination'],
        '타워',
      );
    });

    test('핀은 사용자 좌표, 연결 안 된 장소는 링크 없음', () {
      const pin = PlaceLinkTarget(
        provider: PlaceProvider.pin,
        label: '숙소',
        pin: GeoPoint(35.6586, 139.7454),
      );
      const unlinked = PlaceLinkTarget(
        provider: PlaceProvider.unlinked,
        label: '장소 1',
      );

      expect(
        pin.directionsUri!.queryParameters['destination'],
        '35.6586,139.7454',
      );
      expect(unlinked.viewUri, isNull);
      expect(unlinked.directionsUri, isNull);
    });
  });

  group('fitCameraToPoints', () {
    test('점이 없으면 null', () {
      expect(fitCameraToPoints([]), isNull);
    });

    test('점이 하나면 그 위치를 가까이 본다', () {
      final camera = fitCameraToPoints([const GeoPoint(35.0, 139.0)])!;

      expect(camera.lat, 35.0);
      expect(camera.lng, 139.0);
      expect(camera.zoom, 15);
    });

    test('여러 점이면 가운데를 보고, 멀리 떨어질수록 줌이 낮다', () {
      final near = fitCameraToPoints([
        const GeoPoint(35.00, 139.00),
        const GeoPoint(35.02, 139.02),
      ])!;
      final far = fitCameraToPoints([
        const GeoPoint(35.0, 139.0),
        const GeoPoint(36.0, 140.0),
      ])!;

      expect(near.lat, closeTo(35.01, 1e-9));
      expect(near.lng, closeTo(139.01, 1e-9));
      expect(far.zoom, lessThan(near.zoom));
      expect(far.zoom, greaterThanOrEqualTo(8));
    });
  });

  group('지도 핀과 경로', () {
    test('좌표가 없는 장소는 빼고, 번호는 원래 순서를 따른다', () {
      final views = [
        const PlaceView(
          place: ModelPlace(
            id: 1,
            tripId: 1,
            placeOrder: 0,
            provider: PlaceProvider.pin,
            pin: GeoPoint(35.0, 139.0),
          ),
          order: 1,
          resolution: LocalOnly(),
        ),
        const PlaceView(
          place: ModelPlace(
            id: 2,
            tripId: 1,
            placeOrder: 1,
            provider: PlaceProvider.kakao,
            providerPlaceId: '1',
          ),
          order: 2,
          resolution: Offline(),
        ),
        const PlaceView(
          place: ModelPlace(
            id: 3,
            tripId: 1,
            placeOrder: 2,
            provider: PlaceProvider.google,
            providerPlaceId: 'g',
          ),
          order: 3,
          resolution: Offline(cachedPoint: GeoPoint(35.1, 139.1)),
        ),
      ];

      final pins = mapPinsOf(views, (order) => '장소 $order', isKakaoMap: false);
      expect(pins.map((pin) => pin.order), [1, 3]);
      expect(pins.last.point, const GeoPoint(35.1, 139.1));
    });

    test('지도에는 그 지도의 공급자 좌표와 사용자 핀만 넘긴다', () {
      const kakaoView = PlaceView(
        place: ModelPlace(
          id: 1,
          tripId: 1,
          placeOrder: 0,
          provider: PlaceProvider.kakao,
          providerPlaceId: 'k',
        ),
        order: 1,
        resolution: Offline(cachedPoint: GeoPoint(37.5, 127.0)),
      );
      const googleView = PlaceView(
        place: ModelPlace(
          id: 2,
          tripId: 1,
          placeOrder: 1,
          provider: PlaceProvider.google,
          providerPlaceId: 'g',
        ),
        order: 2,
        resolution: Offline(cachedPoint: GeoPoint(35.6, 139.7)),
      );
      const pinView = PlaceView(
        place: ModelPlace(
          id: 3,
          tripId: 1,
          placeOrder: 2,
          provider: PlaceProvider.pin,
          pin: GeoPoint(35.0, 139.0),
        ),
        order: 3,
        resolution: LocalOnly(),
      );
      const views = [kakaoView, googleView, pinView];
      String label(int order) => '$order';

      expect(
        mapPinsOf(views, label, isKakaoMap: false).map((pin) => pin.order),
        [2, 3],
        reason: 'Google 지도에는 카카오 좌표를 넘기지 않는다',
      );
      expect(
        mapPinsOf(views, label, isKakaoMap: true).map((pin) => pin.order),
        [1, 3],
        reason: '카카오 지도에는 구글 좌표를 넘기지 않는다',
      );
      expect(drawablePointOf(kakaoView, isKakaoMap: false), isNull);
    });

    test('경로선은 번호가 연속된 구간만 잇는다', () {
      final segments = routeSegmentsOf([
        _pin(1, 35.0, 139.0),
        _pin(2, 35.1, 139.1),
        _pin(4, 35.2, 139.2),
        _pin(5, 35.3, 139.3),
        _pin(7, 35.4, 139.4),
      ]);

      expect(
        segments.map((segment) => segment.map((pin) => pin.order).toList()),
        [
          [1, 2],
          [4, 5],
        ],
      );
    });
  });

  test(
    'buildItineraryText: 이름(없으면 "장소 N")·시간·공식 링크만 들어가고 메모는 기본으로 빠진다',
    () async {
      await initializeDateFormatting('ko');
      final travel = ModelTravel(
        id: 1,
        travelName: '도쿄 여행',
        placeName: '도쿄',
        lat: 35.6895,
        lng: 139.6917,
        startDate: DateTime(2027, 3, 14),
        trips: [
          const ModelTrip(
            id: 1,
            travelId: 1,
            tripName: 'Day 1',
            tripOrder: 1,
            places: [
              ModelPlace(
                id: 1,
                tripId: 1,
                placeOrder: 0,
                provider: PlaceProvider.google,
                providerPlaceId: 'ChIJ_tower',
                userLabel: '타워',
                memo: '전망대 예약',
                visitTime: '10:00',
              ),
              ModelPlace(
                id: 2,
                tripId: 1,
                placeOrder: 1,
                provider: PlaceProvider.unlinked,
              ),
            ],
          ),
          const ModelTrip(id: 2, travelId: 1, tripName: 'Day 2', tripOrder: 2),
        ],
      );

      final text = buildItineraryText(
        travel: travel,
        dayLabel: (day) => '$day일차',
        placeLabel: (order) => '장소 $order',
        localeName: 'ko',
        emptyDayText: '장소 없음',
      );

      expect(
        text,
        [
          '도쿄 여행 (도쿄)',
          '',
          '[1일차 (3. 14.)]',
          '1. 10:00 타워 https://www.google.com/maps/search/?api=1&query=%ED%83%80%EC%9B%8C&query_place_id=ChIJ_tower',
          '2. 장소 2',
          '',
          '[2일차 (3. 15.)]',
          '장소 없음',
        ].join('\n'),
      );

      final textWithMemo = buildItineraryText(
        travel: travel,
        dayLabel: (day) => '$day일차',
        placeLabel: (order) => '장소 $order',
        localeName: 'ko',
        emptyDayText: '장소 없음',
        includeMemo: true,
      );
      expect(textWithMemo, contains('\n   전망대 예약\n'));
      expect(hasShareableMemo(travel), isTrue);
    },
  );

  group('saveThen (직접 핀 저장 뒤 처리)', () {
    test('저장에 성공하고 화면이 살아 있으면 onSaved만 부른다', () async {
      final calls = <String>[];
      await saveThen(
        save: () async {},
        isActive: () => true,
        onSaved: () => calls.add('saved'),
        onFailed: (_) => calls.add('failed'),
      );
      expect(calls, ['saved']);
    });

    test('저장에 실패하면 이동하지 않고 onFailed만 부른다', () async {
      final calls = <String>[];
      await saveThen(
        save: () async => throw StateError('db'),
        isActive: () => true,
        onSaved: () => calls.add('saved'),
        onFailed: (_) => calls.add('failed'),
      );
      expect(calls, ['failed']);
    });

    test('기다리는 동안 화면이 닫혔으면 아무것도 부르지 않는다', () async {
      final calls = <String>[];
      var isActive = true;
      await saveThen(
        save: () async => isActive = false,
        isActive: () => isActive,
        onSaved: () => calls.add('saved'),
        onFailed: (_) => calls.add('failed'),
      );
      await saveThen(
        save: () async {
          isActive = false;
          throw StateError('db');
        },
        isActive: () => isActive,
        onSaved: () => calls.add('saved'),
        onFailed: (_) => calls.add('failed'),
      );
      expect(calls, isEmpty);
    });
  });
}
