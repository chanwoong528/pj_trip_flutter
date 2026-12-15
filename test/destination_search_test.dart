import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_search.dart';
import 'package:pj_trip/screens/screen_travel.dart';
import 'package:pj_trip/services/domestic_place_search.dart';
import 'package:pj_trip/services/service_search.dart';
import 'package:pj_trip/store/pods_place_view.dart';

/// Nominatim `/search?format=json&addressdetails=1` 응답 한 건의 모양.
Map<String, dynamic> _nominatim({
  String? name,
  required Map<String, String> address,
}) => {
  'lat': '38.0754',
  'lon': '128.6189',
  'boundingbox': ['37.9', '38.2', '128.4', '128.8'],
  'name': ?name,
  'address': address,
};

const _busan = ModelTravel(
  id: 1,
  travelName: '부산 여행',
  placeName: '부산',
  lat: 35.1796,
  lng: 129.0756,
);

PlaceCandidate _kakao(String id) => PlaceCandidate(
  title: '결과 $id',
  address: '주소 $id',
  lat: 35.1,
  lng: 129.1,
  provider: PlaceProvider.kakao,
  providerPlaceId: id,
);

/// 근처(반경 있음)와 전국(반경 없음) 응답을 따로 주고, 받은 옵션을 기록하는 가짜 검색.
class _FakeKakaoSearch extends ServiceSearch {
  _FakeKakaoSearch({required this.nearby, required this.nationwide});

  final List<PlaceCandidate> nearby;
  final List<PlaceCandidate> nationwide;
  bool nationwideFails = false;
  final calls = <KakaoSearchOptions>[];

  @override
  Future<List<PlaceCandidate>> searchKakao(
    String query, {
    KakaoSearchOptions options = const KakaoSearchOptions(),
  }) async {
    calls.add(options);
    if (nationwideFails && options.radiusMeters == null) {
      throw const SearchException('unavailable');
    }
    return options.radiusMeters == null ? nationwide : nearby;
  }
}

class _CitySearch extends ServiceSearch {
  final requests = <String, Completer<List<PlaceCandidate>>>{};

  @override
  Future<List<PlaceCandidate>> searchCity(
    String query, {
    required String languageCode,
  }) {
    return (requests[query] = Completer<List<PlaceCandidate>>()).future;
  }
}

void main() {
  testWidgets('영어 화면에서 기본 여행지를 고르면 검색 없이 영문 이름을 채운다', (tester) async {
    final search = _CitySearch();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [serviceSearchProvider.overrideWithValue(search)],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ScreenTravelHook(),
        ),
      ),
    );
    await tester.tap(find.widgetWithText(ActionChip, 'Busan'));
    await tester.pumpAndSettle();
    expect(find.byType(TravelCreateForm), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).last).controller!.text,
      'Busan',
    );
    await tester.enterText(find.byType(TextField).last, 'Weekend');
    await tester.enterText(find.byType(TextField).first, 'Jej');
    await tester.pump();
    await tester.tap(find.widgetWithText(ActionChip, 'Jeju'));
    await tester.pumpAndSettle();
    expect(find.text('Weekend'), findsOneWidget);
    expect(find.text('Jeju'), findsOneWidget);
    expect(search.requests, isEmpty);
  });

  testWidgets('여행지 검색 중 새 검색어를 입력하면 이전 응답과 오류를 무시한다', (tester) async {
    final search = _CitySearch();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [serviceSearchProvider.overrideWithValue(search)],
        child: const MaterialApp(
          locale: Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ScreenTravelHook(),
        ),
      ),
    );

    Future<void> submit(String query) async {
      await tester.enterText(find.byType(TextField).first, query);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
    }

    await submit('서울');
    await submit('부산');
    await submit('제주');
    expect(search.requests.keys, ['서울', '부산', '제주']);
    search.requests['제주']!.complete([_kakao('제주')]);
    await tester.pump();
    search.requests['서울']!.complete([_kakao('서울')]);
    search.requests['부산']!.completeError(const SearchException('down'));
    await tester.pump();
    expect(find.text('결과 제주'), findsOneWidget);
    expect(find.text('결과 서울'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);

    await tester.enterText(find.byType(TextField).first, '다른 여행지');
    await tester.pump();
    expect(find.text('결과 제주'), findsNothing);
    expect(search.requests, hasLength(3));
  });

  group('Nominatim 여행지 이름', () {
    test('군 단위(양양): county만 있어도 이름이 나오고 보조 줄은 "도, 국가"', () {
      final candidate = PlaceCandidate.fromNominatim(
        _nominatim(
          address: {'county': '양양군', 'province': '강원특별자치도', 'country': '대한민국'},
        ),
      );
      expect(candidate.title, '양양군');
      expect(candidate.address, '강원특별자치도, 대한민국');
    });

    test('사용자가 고른 장소 이름(name)을 행정 구역보다 먼저 쓴다', () {
      final candidate = PlaceCandidate.fromNominatim(
        _nominatim(
          name: '양양',
          address: {'county': '양양군', 'province': '강원특별자치도', 'country': '대한민국'},
        ),
      );
      expect(candidate.title, '양양');
    });

    test('같은 이름의 런던을 보조 줄로 가른다', () {
      final uk = PlaceCandidate.fromNominatim(
        _nominatim(
          name: 'London',
          address: {
            'city': 'London',
            'state_district': 'Greater London',
            'state': 'England',
            'country': 'United Kingdom',
          },
        ),
      );
      final canada = PlaceCandidate.fromNominatim(
        _nominatim(
          name: 'London',
          address: {
            'city': 'London',
            'county': 'Middlesex County',
            'state': 'Ontario',
            'country': 'Canada',
          },
        ),
      );
      expect(uk.title, 'London');
      expect(uk.address, 'England, United Kingdom');
      expect(canada.title, 'London');
      expect(canada.address, 'Ontario, Canada');
    });

    test('도시(서울): 이름과 같은 지역명은 보조 줄에서 빼고 국가만 남긴다', () {
      final candidate = PlaceCandidate.fromNominatim(
        _nominatim(
          name: '서울특별시',
          address: {'city': '서울특별시', 'country': '대한민국'},
        ),
      );
      expect(candidate.title, '서울특별시');
      expect(candidate.address, '대한민국');
    });
  });

  group('국내 장소 검색 범위', () {
    test('여행지 중심·최대 반경으로 먼저 찾고, 충분하면 그대로 쓴다', () async {
      final search = _FakeKakaoSearch(
        nearby: [_kakao('1'), _kakao('2'), _kakao('3')],
        nationwide: [_kakao('9')],
      );
      final result = await searchDomesticPlaces(
        search,
        _busan,
        '돼지국밥',
        isNationwide: false,
      );

      expect(result.scope, DomesticSearchScope.nearby);
      expect(result.candidates.map((each) => each.providerPlaceId), [
        '1',
        '2',
        '3',
      ]);
      final options = search.calls.single.toQueryParameters();
      expect(options['x'], '${_busan.lng}');
      expect(options['y'], '${_busan.lat}');
      expect(options['radius'], '$kKakaoMaxRadiusMeters');
    });

    test('근처 결과가 적으면 전국 결과를 겹치지 않게 뒤에 붙인다', () async {
      final search = _FakeKakaoSearch(
        nearby: [_kakao('1')],
        nationwide: [_kakao('1'), _kakao('7'), _kakao('7')],
      );
      final result = await searchDomesticPlaces(
        search,
        _busan,
        '성심당',
        isNationwide: false,
      );

      expect(result.scope, DomesticSearchScope.widened);
      expect(result.candidates.map((each) => each.providerPlaceId), ['1', '7']);
      expect(search.calls, hasLength(2));
    });

    test('전국 추가 요청이 실패해도 근처 결과를 쓸 수 있고, 둘 다 없으면 실패를 알린다', () async {
      final search = _FakeKakaoSearch(nearby: [_kakao('1')], nationwide: [])
        ..nationwideFails = true;
      final result = await searchDomesticPlaces(
        search,
        _busan,
        '국밥',
        isNationwide: false,
      );
      expect(result.scope, DomesticSearchScope.nearby);
      expect(result.candidates.single.providerPlaceId, '1');
      search.nearby.clear();
      await expectLater(
        searchDomesticPlaces(search, _busan, '국밥', isNationwide: false),
        throwsA(isA<SearchException>()),
      );
    });

    test('검색어가 바뀌었거나 근처만 선택한 경우 전국으로 재요청하지 않는다', () async {
      for (final current in [true, false]) {
        final search = _FakeKakaoSearch(
          nearby: [_kakao('1')],
          nationwide: [_kakao('7')],
        );
        final result = await searchDomesticPlaces(
          search,
          _busan,
          '국밥',
          isNationwide: false,
          widenIfNeeded: !current,
          isCurrent: () => current,
        );
        expect(result.scope, DomesticSearchScope.nearby);
        expect(search.calls, hasLength(1));
      }
    });

    test('전국에서 찾기는 반경 없이 한 번만 부른다', () async {
      final search = _FakeKakaoSearch(nearby: [], nationwide: [_kakao('7')]);
      final result = await searchDomesticPlaces(
        search,
        _busan,
        '성심당',
        isNationwide: true,
      );

      expect(result.scope, DomesticSearchScope.nationwide);
      expect(search.calls.single.toQueryParameters(), isNot(contains('x')));
    });
  });

  testWidgets('검색 화면: 범위를 작게 보여 주고 "전국에서 찾기"로 넓힌다', (tester) async {
    final search = _FakeKakaoSearch(
      nearby: [_kakao('1'), _kakao('2'), _kakao('3')],
      nationwide: [_kakao('7')],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [serviceSearchProvider.overrideWithValue(search)],
        child: MaterialApp(
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ScreenSearchHook(travel: _busan, initialQuery: '국밥'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('부산 근처 결과'), findsOneWidget);
    expect(find.text('결과 1'), findsOneWidget);

    await tester.tap(find.text('전국에서 찾기'));
    await tester.pumpAndSettle();
    expect(find.text('전국 결과'), findsOneWidget);
    expect(find.text('결과 7'), findsOneWidget);
    expect(find.text('결과 1'), findsNothing);

    search.nearby.removeRange(1, 3);
    await tester.tap(find.text('부산 근처만'));
    await tester.pumpAndSettle();
    expect(find.text('부산 근처 결과'), findsOneWidget);
    expect(find.text('결과 7'), findsNothing);
    expect(search.calls, hasLength(3));
    search.nationwideFails = true;
    await tester.tap(find.text('전국에서 찾기'));
    await tester.pumpAndSettle();
    expect(find.text('결과 1'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });
}
