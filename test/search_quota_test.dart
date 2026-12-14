import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pj_trip/services/service_search.dart';

const _emptyKakaoBody = '{"documents":[],"meta":{"is_end":true}}';
const _emptyGoogleBody = '{"places":[]}';

void main() {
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
