import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/day_timing.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/trip_pace.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_trip_pace.dart';
import 'package:pj_trip/services/travel_duration.dart';

const day = ModelTrip(
  id: 1,
  travelId: 1,
  tripOrder: 1,
  tripName: '',
  places: [
    ModelPlace(
      id: 1,
      tripId: 1,
      placeOrder: 0,
      provider: PlaceProvider.pin,
      userLabel: '숙소',
      visitTime: '09:00',
      pin: GeoPoint(35.17, 129.10),
    ),
    ModelPlace(
      id: 2,
      tripId: 1,
      placeOrder: 1,
      provider: PlaceProvider.pin,
      userLabel: '카페',
      pin: GeoPoint(35.18, 129.11),
    ),
    ModelPlace(
      id: 3,
      tripId: 1,
      placeOrder: 2,
      provider: PlaceProvider.pin,
      userLabel: '기차',
      visitTime: '10:10',
      timeLocked: true,
      pin: GeoPoint(35.19, 129.11),
    ),
  ],
);
TravelLeg leg(int n) => TravelLeg(TravelMode.walk, n, DurationSource.entered);
void main() {
  test('여유를 더해도 약속 시각은 고정하며, 늦은 시각은 뒷 일정에 전파된다', () {
    final result = evaluatePace(
      anchors: [540, null, 605, 620],
      stays: [30, 30, 10, 0],
      legs: [leg(10), leg(15), leg(10)],
      first: 0,
      buffer: 10,
    );
    expect(result.late, 2);
    expect(result.stops[2].arrival, 625);
    expect(result.stops[2].margin, -20);
    expect(result.stops[2].leaveBy, 580);
    expect(result.stops.last.margin, -25);
    expect(result.canApply, isFalse);
    expect(result.newTimes([1, 2, 3, 4], [540, null, 605, 620], {}), isEmpty);
  });
  test('방문 완료·예약은 두고 조정 가능한 체류만 줄인다', () {
    final stays = [30, 45, 0];
    List<int>? shorten(Set<int> frozen) => shortenStays(
      anchors: [540, null, 620],
      stays: stays,
      legs: [leg(10), leg(15)],
      protected: frozen,
      first: 540,
      buffer: 10,
      target: 2,
    );
    expect(shorten({0}), [30, 15, 0]);
    expect(stays, [30, 45, 0]);
    expect(shorten({0, 1}), isNull);
  });
  test('시간을 모르는 구간은 뒤 예약에서 재계산하고 자정을 넘기면 적용을 막는다', () {
    final result = evaluatePace(
      anchors: [null, null, 600, null],
      stays: [10, 10, 10, 0],
      legs: [null, leg(10), leg(15)],
      first: 540,
      buffer: 0,
    );
    expect(result.stops[1].start, isNull);
    expect(result.stops[2].margin, isNull);
    expect(result.stops[3].start, 625);
    expect(result.canApply, isFalse);
    final midnight = evaluatePace(
      anchors: [null, null],
      stays: [10, 0],
      legs: [leg(10)],
      first: 1430,
      buffer: 0,
    );
    expect(midnight.overflows, isTrue);
    expect(midnight.canApply, isFalse);
  });
  test('출발지, 예약, 고정한 미정 칸을 보호하고 시각 채우기는 한 번에 실행 취소', () {
    final timing = DayTiming(day);
    expect(timing.applyPace({1: '08:00', 2: '09:40'}), isFalse);
    expect(timing.hasChanges, isFalse);
    expect(timing.applyPace({2: '09:40'}), isTrue);
    expect(timing.changes, {2: '09:40'});
    timing.undo();
    expect(timing.hasChanges, isFalse);
    timing.toggleLock(2);
    expect(timing.applyPace({2: '09:40'}), isFalse);
  });
  test('국내 사용자 핀만 카카오 모빌리티로 보내며 올림, 좌표 출처와 모드를 검증한다', () async {
    var sent = 0;
    final service = TravelDuration(
      kakaoKey: 'demo',
      client: MockClient((request) async {
        sent++;
        expect(request.url.host, 'apis-navi.kakaomobility.com');
        expect(request.url.queryParameters['origin'], '129.1,35.17');
        expect(request.headers['Authorization'], 'KakaoAK demo');
        return http.Response(
          '{"routes":[{"result_code":0,"summary":{"duration":601}}]}',
          200,
        );
      }),
    );
    final result = await service.lookup(
      day.places[0],
      day.places[1],
      TravelMode.drive,
      domestic: true,
    );
    expect(result.minutes, 11);
    expect(result.source, DurationSource.kakao);
    const kakao = ModelPlace(
      id: 3,
      tripId: 1,
      placeOrder: 0,
      provider: PlaceProvider.kakao,
      providerPlaceId: '123',
    );
    expect(
      service.supports(kakao, day.places[1], TravelMode.drive, domestic: true),
      isFalse,
    );
    expect(
      service.supports(
        day.places[0],
        day.places[1],
        TravelMode.walk,
        domestic: true,
      ),
      isFalse,
    );
    expect(sent, 1);
  });
  test('해외는 구글 ID와 사용자가 찍은 핀만 사용하고 요청 한도를 구분한다', () async {
    const origin = ModelPlace(
      id: 1,
      tripId: 1,
      placeOrder: 0,
      provider: PlaceProvider.google,
      providerPlaceId: 'g-one',
      userLabel: '비공개',
    );
    const dest = ModelPlace(
      id: 2,
      tripId: 1,
      placeOrder: 1,
      provider: PlaceProvider.pin,
      pin: GeoPoint(35.8, 139.7),
    );
    var n = 0;
    final service = TravelDuration(
      googleKey: 'demo',
      client: MockClient((request) async {
        expect(request.url.host, 'routes.googleapis.com');
        final body = jsonDecode(request.body);
        expect(body['origin'], {'placeId': 'g-one'});
        expect(body['travelMode'], 'TRANSIT');
        expect(request.body, isNot(contains('비공개')));
        expect(body['destination']['location']['latLng']['longitude'], 139.7);
        return n++ == 0
            ? http.Response('{"routes":[{"duration":"120.1s"}]}', 200)
            : http.Response('{}', 429);
      }),
    );
    Future<TravelLeg> check() =>
        service.lookup(origin, dest, TravelMode.transit, domestic: false);
    expect((await check()).minutes, 3);
    await expectLater(
      check(),
      throwsA(
        isA<DurationLookupFailed>().having((e) => e.limited, 'limited', true),
      ),
    );
  });
  testWidgets('작은 화면에서 이동시간 입력, 약속 경고, 체류 단축, 새 시각만 반영', (t) async {
    t.view.physicalSize = const Size(335, 690);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Map<int, String>? update;
    final timing = DayTiming(day);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              onPressed: () async {
                update = await Navigator.of(ctx).push<Map<int, String>>(
                  MaterialPageRoute(
                    builder: (_) => ScreenTripPace(
                      trip: day,
                      domestic: true,
                      values: timing.values,
                      locked: timing.locked,
                    ),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    Future<void> tap(String key) async {
      final f = find.byKey(ValueKey(key));
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    for (final i in [0, 1]) {
      await tap('pace-leg-$i');
      await t.enterText(find.byKey(const ValueKey('pace-input')), '10');
      await tap('pace-confirm');
    }
    expect(find.textContaining('10분 늦어요'), findsOneWidget);
    await tap('make-room-2');
    expect(find.textContaining('10분 여유'), findsOneWidget);
    await tap('pace-apply');
    expect(update, {2: '09:40'});
    expect(timing.values[2], isNull);
  });
}
