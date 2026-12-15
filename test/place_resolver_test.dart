import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pj_trip/db/google_coord_cache.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/services/place_resolver/google_place_resolver.dart';
import 'package:pj_trip/services/place_resolver/kakao_place_resolver.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';
import 'package:pj_trip/services/place_resolver/session_place_cache.dart';
import 'package:pj_trip/services/service_search.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _busan = GeoPoint(35.1796, 129.0756);
const _tokyo = GeoPoint(35.6895, 139.6917);

ResolveRequest _kakaoRequest(String placeId, {String? query = '해운대'}) {
  return ResolveRequest(
    provider: PlaceProvider.kakao,
    providerPlaceId: placeId,
    userQuery: query,
    userLabel: null,
    needTitle: true,
    center: _busan,
    languageCode: 'ko',
  );
}

ResolveRequest _googleRequest(
  String placeId, {
  required bool needTitle,
  String languageCode = 'ko',
}) {
  return ResolveRequest(
    provider: PlaceProvider.google,
    providerPlaceId: placeId,
    userQuery: null,
    userLabel: needTitle ? null : '내 이름',
    needTitle: needTitle,
    center: _tokyo,
    languageCode: languageCode,
  );
}

Map<String, dynamic> _kakaoDocument(String id, String name) => {
  'id': id,
  'place_name': name,
  'address_name': '부산 $name 주소',
  'road_address_name': '',
  'x': '129.16',
  'y': '35.15',
};

http.Response _json(Object body, {int status = 200}) {
  return http.Response.bytes(utf8.encode(jsonEncode(body)), status);
}

/// 페이지별 카카오 응답을 돌려주는 가짜 클라이언트. 받은 요청을 [requests]에 쌓는다.
MockClient _kakaoPages(
  List<Map<String, dynamic>> pages,
  List<http.Request> requests,
) {
  return MockClient((request) async {
    requests.add(request);
    final page = int.parse(request.url.queryParameters['page'] ?? '1');
    return _json(pages[page - 1]);
  });
}

void main() {
  setUpAll(sqfliteFfiInit);

  group('KakaoPlaceResolver', () {
    late SessionPlaceCache cache;

    setUp(() => cache = SessionPlaceCache());

    KakaoPlaceResolver resolverWith(http.Client client) {
      return KakaoPlaceResolver(
        search: ServiceSearch(client: client, kakaoRestApiKey: 'test-key'),
        cache: cache,
      );
    }

    test('ID가 정확히 일치하는 결과만 쓴다(이름이 같아도 ID가 다르면 아님)', () async {
      final requests = <http.Request>[];
      final resolver = resolverWith(
        _kakaoPages([
          {
            'documents': [
              _kakaoDocument('111', '해운대해수욕장'),
              _kakaoDocument('222', '해운대해수욕장'),
            ],
            'meta': {'is_end': true},
          },
        ], requests),
      );

      final result = await resolver.resolve(_kakaoRequest('222'));

      expect(result, isA<Resolved>());
      expect((result as Resolved).place.address, '부산 해운대해수욕장 주소');
      final query = requests.single.url.queryParameters;
      expect(query['query'], '해운대');
      expect(query['x'], '${_busan.lng}');
      expect(query['y'], '${_busan.lat}');
      expect(query['page'], '1');

      // 같은 검색어의 다른 장소는 세션 캐시로 바로 해석된다(추가 호출 없음).
      expect(await resolver.resolve(_kakaoRequest('111')), isA<Resolved>());
      expect(requests, hasLength(1));
    });

    test('첫 페이지에 없으면 다음 페이지를 본다', () async {
      final requests = <http.Request>[];
      final resolver = resolverWith(
        _kakaoPages([
          {
            'documents': [_kakaoDocument('1', 'a')],
            'meta': {'is_end': false},
          },
          {
            'documents': [_kakaoDocument('2', 'b')],
            'meta': {'is_end': false},
          },
          {
            'documents': [_kakaoDocument('3', 'target')],
            'meta': {'is_end': true},
          },
        ], requests),
      );

      final result = await resolver.resolve(_kakaoRequest('3'));

      expect((result as Resolved).place.title, 'target');
      expect(requests.map((request) => request.url.queryParameters['page']), [
        '1',
        '2',
        '3',
      ]);
    });

    test('근처에 일치하는 ID가 없으면 같은 검색어로 전국에서 담은 장소도 찾는다', () async {
      final requests = <http.Request>[];
      final resolver = resolverWith(
        MockClient((request) async {
          requests.add(request);
          final isNearby = request.url.queryParameters.containsKey('radius');
          return _json({
            'documents': [_kakaoDocument(isNearby ? 'local' : 'far', '같은 이름')],
            'meta': {'is_end': true},
          });
        }),
      );

      final result = await resolver.resolve(
        _kakaoRequest('far', query: '여행 중 들를 곳'),
      );
      expect(result, isA<Resolved>());
      expect(requests, hasLength(2));
      final nationwide = requests.last.url.queryParameters;
      expect(nationwide['query'], '여행 중 들를 곳');
      expect(nationwide['page'], '1');
      expect(nationwide.keys, isNot(contains('radius')));
      expect(nationwide.keys, isNot(contains('x')));
      expect(nationwide.keys, isNot(contains('y')));
    });

    test('마지막 페이지까지 없으면 NotFound, 최대 3페이지에서 멈춘다', () async {
      final requests = <http.Request>[];
      final endless = {
        'documents': [_kakaoDocument('1', 'a')],
        'meta': {'is_end': false},
      };
      final resolver = resolverWith(
        _kakaoPages([endless, endless, endless, endless], requests),
      );

      expect(await resolver.resolve(_kakaoRequest('999')), isA<NotFound>());
      expect(requests, hasLength(3));
    });

    test('검색어가 없으면 호출하지 않고 NotFound', () async {
      final requests = <http.Request>[];
      final resolver = resolverWith(_kakaoPages(const [], requests));

      expect(
        await resolver.resolve(_kakaoRequest('1', query: null)),
        isA<NotFound>(),
      );
      expect(requests, isEmpty);
    });

    test('429 후에는 대기 시간이 끝나야 같은 앱에서 조회를 재개한다', () async {
      var now = DateTime(2026, 12, 15);
      var callCount = 0;
      final resolver = KakaoPlaceResolver(
        cache: cache,
        search: ServiceSearch(
          kakaoRestApiKey: 'test-key',
          now: () => now,
          client: MockClient((request) async {
            callCount++;
            if (callCount == 1) {
              return _json({'errorType': 'RequestThrottled'}, status: 429);
            }
            return _json({
              'documents': [_kakaoDocument('2', '광안리')],
            });
          }),
        ),
      );

      expect(await resolver.resolve(_kakaoRequest('1')), isA<QuotaExceeded>());
      expect(
        await resolver.resolve(_kakaoRequest('2', query: '광안리')),
        isA<QuotaExceeded>(),
      );
      expect(callCount, 1);
      now = now.add(kQuotaCooldown);
      expect(
        await resolver.resolve(_kakaoRequest('2', query: '광안리')),
        isA<Resolved>(),
      );
      expect(callCount, 2);
    });

    test('연결이 없으면 Offline, 잠시 같은 검색어를 다시 시도하지 않는다', () async {
      var callCount = 0;
      final resolver = resolverWith(
        MockClient((request) async {
          callCount++;
          throw const SocketException('offline');
        }),
      );

      expect(await resolver.resolve(_kakaoRequest('1')), isA<Offline>());
      expect(await resolver.resolve(_kakaoRequest('1')), isA<Offline>());
      expect(callCount, 1);
    });
  });

  group('GooglePlaceResolver', () {
    late GoogleCoordCache coordCache;
    late DateTime now;

    setUp(() async {
      now = DateTime(2026, 12, 10);
      coordCache = await GoogleCoordCache.openWith(
        databaseFactoryFfi,
        inMemoryDatabasePath,
        now: () => now,
      );
    });

    tearDown(() => coordCache.close());

    GooglePlaceResolver resolverWith(http.Client client) {
      return GooglePlaceResolver(
        search: ServiceSearch(client: client, googlePlacesApiKey: 'test-key'),
        cache: SessionPlaceCache(now: () => now),
        coordCache: coordCache,
        now: () => now,
      );
    }

    test('구글 장소의 검색어가 있으면 목록은 캐시를 쓰고 상세를 열 때만 상호를 요청한다', () async {
      const place = ModelPlace(
        id: 1,
        tripId: 1,
        placeOrder: 0,
        provider: PlaceProvider.google,
        providerPlaceId: 'g1',
        userQuery: '도쿄 타워',
      );
      ResolveRequest query({bool? needTitle}) => ResolveRequest.of(
        place,
        center: _tokyo,
        languageCode: 'ko',
        needTitle: needTitle,
      );
      await coordCache.put('g1', _tokyo);
      final masks = <String?>[];
      final resolver = resolverWith(
        MockClient((request) async {
          masks.add(request.headers['X-Goog-FieldMask']);
          return _json({
            'displayName': {'text': '도쿄타워'},
            'location': {'latitude': 35.6, 'longitude': 139.7},
          });
        }),
      );
      expect((await resolver.resolve(query())).point, _tokyo);
      expect(masks, isEmpty);
      await resolver.resolve(query(needTitle: true));
      expect(masks, ['displayName,formattedAddress,location']);
      await resolver.resolve(query());
      expect(masks, hasLength(1));
    });

    test('동일 장소 상세를 이미 요청했으면 목록용 좌표를 따로 요청하지 않는다', () async {
      final received = Completer<void>();
      final response = Completer<http.Response>();
      var calls = 0;
      final resolver = resolverWith(
        MockClient((request) async {
          calls++;
          if (!received.isCompleted) received.complete();
          return response.future;
        }),
      );
      final detail = resolver.resolve(_googleRequest('g1', needTitle: true));
      await received.future;
      final map = resolver.resolve(_googleRequest('g1', needTitle: false));
      // 지도 쪽 캐시 읽기가 끝날 때까지 상세 응답을 보류한다.
      await coordCache.get('g1');
      response.complete(
        _json({
          'displayName': {'text': '전망대'},
          'location': {'latitude': 35.6, 'longitude': 139.7},
        }),
      );
      expect((await map).point, (await detail).point);
      expect(calls, 1);
    });

    test('늦은 좌표 응답이 먼저 받은 상세 결과나 좌표 캐시를 덮어쓰지 않는다', () async {
      final received = Completer<void>();
      final pointOnly = Completer<http.Response>();
      var calls = 0;
      final resolver = resolverWith(
        MockClient((request) async {
          calls++;
          if (request.headers['X-Goog-FieldMask'] == 'location') {
            received.complete();
            return pointOnly.future;
          }
          return _json({
            'displayName': {'text': '전망대'},
            'formattedAddress': '도쿄',
            'location': {'latitude': 35.6, 'longitude': 139.7},
          });
        }),
      );
      final map = resolver.resolve(_googleRequest('g1', needTitle: false));
      await received.future;
      final details = _googleRequest('g1', needTitle: true);
      await resolver.resolve(details);
      pointOnly.complete(
        _json({
          'location': {'latitude': 1, 'longitude': 2},
        }),
      );
      expect((await map).point, const GeoPoint(35.6, 139.7));
      expect(await coordCache.get('g1'), const GeoPoint(35.6, 139.7));
      expect(
        ((await resolver.resolve(details)) as Resolved).place.title,
        '전망대',
      );
      expect(calls, 2);
    });

    test('이름이 필요 없고 유효한 좌표 캐시가 있으면 호출하지 않는다', () async {
      await coordCache.put('g1', const GeoPoint(35.6586, 139.7454));
      var callCount = 0;
      final resolver = resolverWith(
        MockClient((request) async {
          callCount++;
          return _json({});
        }),
      );

      final result = await resolver.resolve(
        _googleRequest('g1', needTitle: false),
      );

      expect(result.point, const GeoPoint(35.6586, 139.7454));
      expect(callCount, 0);
    });

    test('캐시가 만료되면 location만 다시 받고 기한을 새로 시작한다', () async {
      await coordCache.put('g1', const GeoPoint(1, 1));
      now = now.add(const Duration(days: 29));
      final requests = <http.Request>[];
      final resolver = resolverWith(
        MockClient((request) async {
          requests.add(request);
          return _json({
            'location': {'latitude': 35.6586, 'longitude': 139.7454},
          });
        }),
      );

      final result = await resolver.resolve(
        _googleRequest('g1', needTitle: false),
      );

      expect(result.point, const GeoPoint(35.6586, 139.7454));
      expect(requests.single.url.path, '/v1/places/g1');
      expect(requests.single.headers['X-Goog-FieldMask'], 'location');
      expect(await coordCache.get('g1'), const GeoPoint(35.6586, 139.7454));
    });

    test('이름이 필요하면 상호·주소·좌표를 받는다', () async {
      final requests = <http.Request>[];
      final resolver = resolverWith(
        MockClient((request) async {
          requests.add(request);
          return _json({
            'displayName': {'text': '도쿄 타워'},
            'formattedAddress': '미나토구',
            'location': {'latitude': 35.6586, 'longitude': 139.7454},
          });
        }),
      );

      final result = await resolver.resolve(
        _googleRequest('g1', needTitle: true),
      );

      expect((result as Resolved).place.title, '도쿄 타워');
      expect(result.place.address, '미나토구');
      expect(
        requests.single.headers['X-Goog-FieldMask'],
        'displayName,formattedAddress,location',
      );
    });

    test('상세 조회의 범위 밖 좌표는 캐시를 오염시키지 않고 기존 위치를 남긴다', () async {
      await coordCache.put('g1', _tokyo);
      final resolver = resolverWith(
        MockClient(
          (_) async => _json({
            'displayName': {'text': '잘못된 좌표'},
            'location': {'latitude': 137, 'longitude': 139},
          }),
        ),
      );
      final result = await resolver.resolve(
        _googleRequest('g1', needTitle: true),
      );
      expect(result, isA<LookupFailed>());
      expect(result.point, _tokyo);
      expect(await coordCache.get('g1'), _tokyo);
      await coordCache.put('g1', const GeoPoint(32, -250));
      expect(await coordCache.get('g1'), _tokyo);
    });

    test('상세 이름의 형식이 잘못돼도 유효한 위치는 지도에 쓸 수 있다', () async {
      final resolver = resolverWith(
        MockClient(
          (_) async => _json({
            'displayName': 'invalid',
            'location': {'latitude': _tokyo.lat, 'longitude': _tokyo.lng},
          }),
        ),
      );
      final result = await resolver.resolve(
        _googleRequest('g1', needTitle: true),
      );
      expect(result, isA<LookupFailed>());
      expect(result.point, _tokyo);
      expect(await coordCache.get('g1'), _tokyo);
    });

    test('404면 NotFound', () async {
      final resolver = resolverWith(
        MockClient((request) async => _json({}, status: 404)),
      );

      expect(
        await resolver.resolve(_googleRequest('gone', needTitle: true)),
        isA<NotFound>(),
      );
    });

    test('좌표 캐시를 읽고 쓰지 못해도 받은 응답은 정상으로 돌려준다', () async {
      await coordCache.close(); // 이후 캐시 읽기·쓰기가 모두 예외를 던진다.
      var callCount = 0;
      final resolver = resolverWith(
        MockClient((request) async {
          callCount++;
          return _json({
            'displayName': {'text': '도쿄 타워'},
            'location': {'latitude': 35.6586, 'longitude': 139.7454},
          });
        }),
      );

      final result = await resolver.resolve(
        _googleRequest('g1', needTitle: true),
      );

      expect(result, isA<Resolved>());
      expect((result as Resolved).place.title, '도쿄 타워');
      expect(result.point, const GeoPoint(35.6586, 139.7454));
      expect(callCount, 1);
      // tearDown의 close를 위해 다시 연다.
      coordCache = await GoogleCoordCache.openWith(
        databaseFactoryFfi,
        inMemoryDatabasePath,
        now: () => now,
      );
    });

    test('언어가 바뀌면 다른 언어로 받은 상호를 쓰지 않고 다시 받는다', () async {
      final requests = <http.Request>[];
      final resolver = resolverWith(
        MockClient((request) async {
          requests.add(request);
          final isEnglish = request.url.queryParameters['languageCode'] == 'en';
          return _json({
            'displayName': {'text': isEnglish ? 'Tokyo Tower' : '도쿄 타워'},
            'location': {'latitude': 35.6586, 'longitude': 139.7454},
          });
        }),
      );

      final korean = await resolver.resolve(
        _googleRequest('g1', needTitle: true),
      );
      final koreanAgain = await resolver.resolve(
        _googleRequest('g1', needTitle: true),
      );
      final english = await resolver.resolve(
        _googleRequest('g1', needTitle: true, languageCode: 'en'),
      );

      expect((korean as Resolved).place.title, '도쿄 타워');
      expect((koreanAgain as Resolved).place.title, '도쿄 타워');
      expect((english as Resolved).place.title, 'Tokyo Tower');
      expect(requests, hasLength(2));
    });

    test('오프라인이면 유효한 캐시 좌표를 함께 돌려준다', () async {
      await coordCache.put('g1', const GeoPoint(35.6586, 139.7454));
      final resolver = resolverWith(
        MockClient((request) async => throw const SocketException('offline')),
      );

      final result = await resolver.resolve(
        _googleRequest('g1', needTitle: true),
      );

      expect(result, isA<Offline>());
      expect(result.point, const GeoPoint(35.6586, 139.7454));
    });
  });

  group('GoogleCoordCache', () {
    test('만료된 좌표는 읽지 않고, 정리하면 지워진다', () async {
      var now = DateTime(2026, 12, 10);
      final cache = await GoogleCoordCache.openWith(
        databaseFactoryFfi,
        inMemoryDatabasePath,
        now: () => now,
      );
      addTearDown(cache.close);

      await cache.put('old', const GeoPoint(1, 1));
      now = now.add(const Duration(days: 10));
      await cache.put('new', const GeoPoint(2, 2));

      now = now.add(const Duration(days: 20)); // old: 30일째, new: 20일째
      expect(await cache.get('old'), isNull, reason: '29일이 지나면 읽지 않는다');
      expect(await cache.get('new'), const GeoPoint(2, 2));

      expect(await cache.purgeExpired(), 1);
      expect(await cache.purgeExpired(), 0);
      expect(await cache.get('new'), const GeoPoint(2, 2));
    });
  });

  group('SessionPlaceCache', () {
    test('키에 언어가 들어간다(카카오는 응답이 언어와 무관해 공유한다)', () {
      final cache = SessionPlaceCache();
      final korean = ResolvedPlace(title: '도쿄 타워', fetchedAt: DateTime.now());
      cache.put(PlaceProvider.google, 'g1', korean, languageCode: 'ko');
      cache.put(PlaceProvider.kakao, 'k1', korean, languageCode: 'ko');

      expect(cache.get(PlaceProvider.google, 'g1', languageCode: 'ko'), korean);
      expect(cache.get(PlaceProvider.google, 'g1', languageCode: 'en'), isNull);
      expect(cache.get(PlaceProvider.kakao, 'k1', languageCode: 'en'), korean);
    });
  });

  group('CompositePlaceResolver', () {
    test('핀은 조회 없이 LocalOnly, 연결 안 된 장소는 Unlinked', () async {
      final resolver = CompositePlaceResolver(
        kakao: _FailingResolver(),
        google: _FailingResolver(),
      );
      ResolveRequest request(PlaceProvider provider) => ResolveRequest(
        provider: provider,
        providerPlaceId: null,
        userQuery: null,
        userLabel: null,
        needTitle: true,
        center: _busan,
        languageCode: 'ko',
      );

      expect(
        await resolver.resolve(request(PlaceProvider.pin)),
        isA<LocalOnly>(),
      );
      expect(
        await resolver.resolve(request(PlaceProvider.unlinked)),
        isA<Unlinked>(),
      );
    });
  });
}

class _FailingResolver implements PlaceResolver {
  @override
  Future<PlaceResolution> resolve(ResolveRequest request) {
    throw StateError('must not be called');
  }
}
