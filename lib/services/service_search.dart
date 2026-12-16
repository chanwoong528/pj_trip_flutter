import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:pj_trip/config/app_config.dart';
import 'package:pj_trip/domain/geo_bounds.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_candidate.dart';

const Duration _requestTimeout = Duration(seconds: 10);
const int _nearbySearchRadiusMeters = 100;
const int _nearbySearchMaxResults = 10;
const int _citySearchMaxResults = 10;
const String _googleFieldMask =
    'places.id,places.displayName,places.formattedAddress,places.location';
const int _httpOk = 200;
const int _kakaoQuotaCode = -10;

/// 카카오 키워드 검색 `radius`의 최댓값(미터). 카카오 로컬 API 문서상 0~20000.
const int kKakaoMaxRadiusMeters = 20000;
const int _httpNotFound = 404;
const int _httpTooManyRequests = 429;

/// 한도 초과(429)를 받은 뒤 같은 공급자를 다시 부르지 않는 시간.
/// 사용자가 다시 검색을 눌러도 이 시간 동안은 네트워크 호출 없이 바로 실패시킨다.
const Duration kQuotaCooldown = Duration(minutes: 10);

/// 한도를 따로 세는 API 공급자.
enum _Api { kakao, google, nominatim }

/// Nominatim 이용 정책상 앱을 식별할 수 있는 User-Agent가 필요하다.
const String _nominatimUserAgent = 'TripScheduler/1.0 (com.moonspace.pj_trip)';

/// 실패 원인. 화면 상태(오프라인, 쿼터 초과, 찾을 수 없음)를 나누는 데 쓴다.
enum SearchFailure {
  /// 연결 실패나 타임아웃.
  network,

  /// HTTP 429. 공급자 호출 한도를 넘었다.
  quotaExceeded,

  /// HTTP 404. 장소 ID가 더 이상 유효하지 않다.
  notFound,

  /// 그 밖의 실패(키 누락, 4xx/5xx, 응답 형식 오류).
  other,
}

/// 검색 실패. 빈 결과와 구분하기 위해 던진다.
class SearchException implements Exception {
  const SearchException(this.message, {this.failure = SearchFailure.other});

  final String message;
  final SearchFailure failure;

  @override
  String toString() => 'SearchException(${failure.name}): $message';
}

/// 카카오 키워드 검색의 한 페이지.
class KakaoSearchPage {
  const KakaoSearchPage({required this.candidates, required this.isEnd});

  final List<PlaceCandidate> candidates;

  /// 마지막 페이지면 true(`meta.is_end`).
  final bool isEnd;
}

/// 카카오 키워드 검색 옵션. 장소를 다시 찾을 때 검색 중심과 페이지를 지정한다.
class KakaoSearchOptions {
  const KakaoSearchOptions({
    this.centerLat,
    this.centerLng,
    this.radiusMeters,
    this.page = 1,
    this.size,
  });

  final double? centerLat;
  final double? centerLng;
  final int? radiusMeters;
  final int page;
  final int? size;

  Map<String, String> toQueryParameters() {
    final hasCenter = centerLat != null && centerLng != null;
    return {
      if (hasCenter) 'x': '$centerLng',
      if (hasCenter) 'y': '$centerLat',
      if (hasCenter && radiusMeters != null) 'radius': '$radiusMeters',
      'page': '$page',
      if (size != null) 'size': '$size',
    };
  }
}

class ServiceSearch {
  ServiceSearch({
    http.Client? client,
    String kakaoRestApiKey = AppConfig.kakaoRestApiKey,
    String googlePlacesApiKey = AppConfig.googlePlacesApiKey,
    DateTime Function() now = DateTime.now,
  }) : _client = client ?? http.Client(),
       _kakaoRestApiKey = kakaoRestApiKey,
       _googlePlacesApiKey = googlePlacesApiKey,
       _now = now;

  final http.Client _client;
  final String _kakaoRestApiKey;
  final String _googlePlacesApiKey;
  final DateTime Function() _now;

  bool configuredFor({required bool korea}) =>
      (korea ? _kakaoRestApiKey : _googlePlacesApiKey).trim().isNotEmpty;

  /// 공급자별로 한도 초과 뒤 다시 호출해도 되는 시각.
  final Map<_Api, DateTime> _quotaBlockedUntil = {};

  /// 카카오 키워드 검색(한국). 결과마다 사용자가 친 [query]를 붙여 돌려준다.
  /// [options]에 중심·반경을 주면 그 범위 안의 결과만 받는다.
  Future<List<PlaceCandidate>> searchKakao(
    String query, {
    KakaoSearchOptions options = const KakaoSearchOptions(),
  }) async {
    final page = await searchKakaoPage(query, options: options);
    return page.candidates;
  }

  /// 카카오 키워드 검색 한 페이지. 저장한 장소를 ID로 다시 찾을 때 쓴다.
  Future<KakaoSearchPage> searchKakaoPage(
    String query, {
    KakaoSearchOptions options = const KakaoSearchOptions(),
  }) async {
    final body = await _getKakao('/v2/local/search/keyword.json', {
      'query': query,
      ...options.toQueryParameters(),
    });
    final candidates = _parseAll(
      body['documents'],
      (json) => PlaceCandidate.fromKakao(json).withUserQuery(query),
    );
    final meta = body['meta'];
    if (meta != null && meta is! Map<String, dynamic>) {
      throw const SearchException('Unexpected Kakao metadata');
    }
    final isEnd = meta?['is_end'];
    if (isEnd != null && isEnd is! bool) {
      throw const SearchException('Unexpected Kakao pagination');
    }
    return KakaoSearchPage(candidates: candidates, isEnd: isEnd ?? true);
  }

  /// 카카오 좌표→주소 변환(한국): 지도에서 찍은 지점의 주소.
  /// 주소가 없는 곳(바다 등)이면 null.
  Future<PlaceCandidate?> reverseGeocodeKakao(double lat, double lng) async {
    final body = await _getKakao('/v2/local/geo/coord2address.json', {
      'x': '$lng',
      'y': '$lat',
    });
    final candidates = _parseAll(
      body['documents'],
      (json) => PlaceCandidate.fromKakaoAddress(json, lat: lat, lng: lng),
    );
    return candidates.firstOrNull;
  }

  /// 구글 텍스트 검색(해외). [bounds]가 있으면 그 영역 결과를 우선한다.
  /// 결과마다 사용자가 친 [query]를 붙여 돌려준다.
  Future<List<PlaceCandidate>> searchGoogleText(
    String query, {
    required String languageCode,
    GeoBounds? bounds,
  }) async {
    final body = await _postGoogle('places:searchText', {
      'textQuery': query,
      'languageCode': languageCode,
      if (bounds != null)
        'locationBias': {
          'rectangle': {
            'low': {
              'latitude': bounds.lowLatitude,
              'longitude': bounds.lowLongitude,
            },
            'high': {
              'latitude': bounds.highLatitude,
              'longitude': bounds.highLongitude,
            },
          },
        },
    });
    // 검색어는 사용자 입력이라 저장해 두고, 이름을 정하지 않은 장소의 이름으로 쓴다.
    return _parseAll(
      body['places'],
      (json) => PlaceCandidate.fromGoogle(json).withUserQuery(query),
    );
  }

  /// 구글 주변 검색: 지도에서 찍은 지점 근처의 장소.
  Future<List<PlaceCandidate>> searchGoogleNearby(
    double lat,
    double lng, {
    required String languageCode,
  }) async {
    final body = await _postGoogle('places:searchNearby', {
      'languageCode': languageCode,
      'maxResultCount': _nearbySearchMaxResults,
      'locationRestriction': {
        'circle': {
          'center': {'latitude': lat, 'longitude': lng},
          'radius': _nearbySearchRadiusMeters,
        },
      },
    });
    return _parseAll(body['places'], PlaceCandidate.fromGoogle);
  }

  /// 구글 Place Details(New). [fields]는 응답에 받을 필드 이름(`location`, `displayName` 등).
  /// ID가 폐기됐으면 [SearchFailure.notFound]를 던진다.
  Future<Map<String, dynamic>> getGooglePlaceDetails(
    String placeId, {
    required List<String> fields,
    required String languageCode,
  }) async {
    _assertKey(_googlePlacesApiKey, 'GOOGLE_PLACE_API_KEY');

    final uri = Uri.https(
      'places.googleapis.com',
      '/v1/places/${Uri.encodeComponent(placeId)}',
      {'languageCode': languageCode},
    );
    return _send<Map<String, dynamic>>(
      _Api.google,
      () => _client.get(
        uri,
        headers: {
          'X-Goog-Api-Key': _googlePlacesApiKey,
          'X-Goog-FieldMask': fields.join(','),
        },
      ),
    );
  }

  /// 여행지(도시·국가) 검색. Nominatim 공개 서버는 자동완성 용도를 금지하므로
  /// 타이핑마다 호출하지 말고 사용자가 검색을 "제출"했을 때만 호출한다.
  Future<List<PlaceCandidate>> searchCity(
    String query, {
    required String languageCode,
  }) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': query,
      'format': 'json',
      'limit': '$_citySearchMaxResults',
      'addressdetails': '1',
      'accept-language': languageCode,
    });

    final body = await _send<List<dynamic>>(
      _Api.nominatim,
      () => _client.get(uri, headers: {'User-Agent': _nominatimUserAgent}),
    );
    return _parseAll(body, PlaceCandidate.fromNominatim);
  }

  Future<Map<String, dynamic>> _getKakao(
    String path,
    Map<String, String> queryParameters,
  ) async {
    _assertKey(_kakaoRestApiKey, 'KAKAO_REST_API_KEY');

    return _send<Map<String, dynamic>>(
      _Api.kakao,
      () => _client.get(
        Uri.https('dapi.kakao.com', path, queryParameters),
        headers: {'Authorization': 'KakaoAK $_kakaoRestApiKey'},
      ),
    );
  }

  Future<Map<String, dynamic>> _postGoogle(
    String method,
    Map<String, dynamic> requestBody,
  ) async {
    _assertKey(_googlePlacesApiKey, 'GOOGLE_PLACE_API_KEY');

    return _send<Map<String, dynamic>>(
      _Api.google,
      () => _client.post(
        Uri.https('places.googleapis.com', '/v1/$method'),
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': _googlePlacesApiKey,
          'X-Goog-FieldMask': _googleFieldMask,
        },
        body: jsonEncode(requestBody),
      ),
    );
  }

  /// 요청을 보내고 JSON 본문을 반환한다. 실패는 모두 [SearchException]으로 바꾼다.
  ///
  /// [api]가 한도 초과로 막혀 있으면 요청을 보내지 않고 바로 실패시킨다.
  Future<T> _send<T extends Object>(
    _Api api,
    Future<http.Response> Function() request,
  ) async {
    final blockedUntil = _quotaBlockedUntil[api];
    if (blockedUntil != null && _now().isBefore(blockedUntil)) {
      throw SearchException(
        'Quota cooldown: ${api.name}',
        failure: SearchFailure.quotaExceeded,
      );
    }

    final http.Response response;
    try {
      response = await request().timeout(_requestTimeout);
    } on Exception catch (error) {
      // 오류 문자열에 요청 URL(검색어·장소 ID)이 들어갈 수 있어 타입만 남긴다.
      throw SearchException(
        'Network error: ${error.runtimeType}',
        failure: SearchFailure.network,
      );
    }

    Object? body;
    try {
      body = json.decode(utf8.decode(response.bodyBytes));
    } on FormatException {
      // 429·404는 본문이 HTML이거나 비어 있어도 상태 코드로 처리한다.
      if (response.statusCode == _httpOk) {
        throw const SearchException('Invalid response body');
      }
    }
    final isQuotaExceeded =
        response.statusCode == _httpTooManyRequests ||
        (api == _Api.kakao && body is Map && body['code'] == _kakaoQuotaCode) ||
        (api == _Api.google &&
            body is Map &&
            body['status'] == 'OVER_QUERY_LIMIT');
    if (isQuotaExceeded) {
      _quotaBlockedUntil[api] = _now().add(kQuotaCooldown);
      throw const SearchException(
        'Usage limit reached',
        failure: SearchFailure.quotaExceeded,
      );
    }
    if (response.statusCode != _httpOk) {
      throw SearchException(
        'HTTP ${response.statusCode}',
        failure: response.statusCode == _httpNotFound
            ? SearchFailure.notFound
            : SearchFailure.other,
      );
    }
    if (body is! T) throw const SearchException('Unexpected response shape');
    return body;
  }

  List<PlaceCandidate> _parseAll(
    Object? items,
    PlaceCandidate Function(Map<String, dynamic>) parse,
  ) {
    if (items == null) return [];
    if (items is! List) {
      throw const SearchException('Expected a list of places');
    }
    final results = <PlaceCandidate>[];
    for (final item in items) {
      if (item is! Map<String, dynamic>) continue;
      final PlaceCandidate place;
      try {
        place = parse(item);
      } on Object catch (error) {
        // 일부 결과만 잘못된 경우에는 나머지 장소를 계속 쓸 수 있게 한다.
        if (error is TypeError ||
            error is FormatException ||
            error is RangeError) {
          continue;
        }
        rethrow;
      }
      if (place.title.trim().isEmpty ||
          !GeoPoint.isValid(place.lat, place.lng) ||
          place.bounds?.isValid == false ||
          (place.provider != null &&
              (place.providerPlaceId?.trim().isEmpty ?? true))) {
        continue;
      }
      results.add(place);
    }
    if (items.isNotEmpty && results.isEmpty) {
      throw const SearchException('Unexpected response shape');
    }
    return results;
  }

  void _assertKey(String key, String name) {
    if (key.isEmpty) throw SearchException('Missing API key: $name');
  }
}
