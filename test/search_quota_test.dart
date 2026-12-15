import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pj_trip/services/service_search.dart';

const _emptyKakaoBody = '{"documents":[],"meta":{"is_end":true}}';
const _emptyGoogleBody = '{"places":[]}';

void main() {
  test('일부 검색 결과가 깨져 있어도 유효한 장소를 원래 순서로 남긴다', () async {
    final search = ServiceSearch(
      client: MockClient(
        (request) async => http.Response('''
        {"documents":[
          {"id":"a","place_name":"Alpha","x":"129.1","y":"35.1"},
          null,
          {"id":"b","place_name":"Bad","x":"wrong","y":"35"},
          {"id":"c","place_name":"Too far","x":"181","y":"35"},
          {"place_name":"No id","x":"129","y":"35"},
          {"id":"d","place_name":"Delta","x":"129.2","y":"35.2"}
        ]}
      ''', 200),
      ),
      kakaoRestApiKey: 'test-key',
    );
    final places = await search.searchKakao('부산');
    expect(places.map((place) => place.title), ['Alpha', 'Delta']);
    expect(places.every((place) => place.userQuery == '부산'), isTrue);
  });

  test('지도를 벗어나는 여행지 경계가 있는 응답은 저장 후보에서 제외한다', () async {
    final search = ServiceSearch(
      client: MockClient(
        (request) async => http.Response(
          '[{"name":"Paris","lat":"48","lon":"2","boundingbox":["100","102","1","3"]}]',
          200,
        ),
      ),
    );
    await expectLater(
      search.searchCity('Paris', languageCode: 'en'),
      throwsA(isA<SearchException>()),
    );
  });

  group('ServiceSearch 한도 초과(429) 처리', () {
    late DateTime now;
    late int kakaoCalls;
    late int googleCalls;
    late int kakaoStatus;

    ServiceSearch searchWith() {
      final client = MockClient((request) async {
        if (request.url.host == 'dapi.kakao.com') {
          kakaoCalls++;
          return http.Response(_emptyKakaoBody, kakaoStatus);
        }
        googleCalls++;
        return http.Response(_emptyGoogleBody, 200);
      });
      return ServiceSearch(
        client: client,
        kakaoRestApiKey: 'kakao-key',
        googlePlacesApiKey: 'google-key',
        now: () => now,
      );
    }

    setUp(() {
      now = DateTime(2026, 12, 14, 12);
      kakaoCalls = 0;
      googleCalls = 0;
      kakaoStatus = 429;
    });

    Future<SearchFailure?> failureOf(Future<void> Function() call) async {
      try {
        await call();
        return null;
      } on SearchException catch (error) {
        return error.failure;
      }
    }

    test('429를 받으면 대기 시간 동안 같은 공급자를 다시 호출하지 않는다', () async {
      final search = searchWith();

      expect(
        await failureOf(() => search.searchKakao('해운대')),
        SearchFailure.quotaExceeded,
      );
      expect(kakaoCalls, 1);

      now = now.add(kQuotaCooldown - const Duration(seconds: 1));
      expect(
        await failureOf(() => search.searchKakao('광안리')),
        SearchFailure.quotaExceeded,
      );
      expect(kakaoCalls, 1, reason: '대기 중에는 네트워크를 쓰지 않는다');
    });

    test('대기 시간이 지나면 다시 호출한다', () async {
      final search = searchWith();
      await failureOf(() => search.searchKakao('해운대'));

      kakaoStatus = 200;
      now = now.add(kQuotaCooldown);
      expect(await failureOf(() => search.searchKakao('해운대')), isNull);
      expect(kakaoCalls, 2);
    });

    test('공급자가 본문으로 알리는 한도 초과도 같은 대기 시간을 적용한다', () async {
      final client = MockClient((request) async {
        if (request.url.host == 'dapi.kakao.com') {
          kakaoCalls++;
          return http.Response('{"code":-10}', 400);
        }
        googleCalls++;
        return http.Response('{"status":"OVER_QUERY_LIMIT"}', 200);
      });
      final search = ServiceSearch(
        client: client,
        kakaoRestApiKey: 'kakao-key',
        googlePlacesApiKey: 'google-key',
        now: () => now,
      );
      for (var i = 0; i < 2; i++) {
        expect(
          await failureOf(() => search.searchKakao('해운대')),
          SearchFailure.quotaExceeded,
        );
        expect(
          await failureOf(
            () => search.searchGoogleText('Tokyo', languageCode: 'ko'),
          ),
          SearchFailure.quotaExceeded,
        );
      }
      expect(kakaoCalls, 1);
      expect(googleCalls, 1);
    });

    test('응답 구조가 잘못돼도 검색 화면에서 복구할 수 있는 오류로 돌려준다', () async {
      final search = ServiceSearch(
        client: MockClient(
          (request) async =>
              http.Response('{"documents":{}, "places":42}', 200),
        ),
        kakaoRestApiKey: 'kakao-key',
        googlePlacesApiKey: 'google-key',
      );
      expect(
        await failureOf(() => search.searchKakao('해운대')),
        SearchFailure.other,
      );
      expect(
        await failureOf(
          () => search.searchGoogleText('Tokyo', languageCode: 'ko'),
        ),
        SearchFailure.other,
      );
      expect(
        await failureOf(() => search.searchCity('서울', languageCode: 'ko')),
        SearchFailure.other,
      );
    });

    test('한 공급자가 막혀도 다른 공급자는 그대로 호출한다', () async {
      final search = searchWith();
      await failureOf(() => search.searchKakao('해운대'));

      expect(
        await failureOf(
          () => search.searchGoogleText('Tower', languageCode: 'ko'),
        ),
        isNull,
      );
      expect(googleCalls, 1);
    });
  });
}
