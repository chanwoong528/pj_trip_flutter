import 'package:pj_trip/constant/constant.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';
import 'package:pj_trip/services/place_resolver/session_place_cache.dart';
import 'package:pj_trip/services/service_search.dart';

/// 카카오 장소를 "사용자가 친 검색어로 다시 검색해서 저장한 ID와 정확히 같은 결과"로 찾는다.
///
/// - 이름이 같은 다른 장소로 바꾸지 않는다. ID가 일치할 때만 표시한다.
/// - 결과는 [SessionPlaceCache](메모리)에만 둔다.
/// - 같은 검색어·페이지 요청이 겹치면 하나로 합친다.
class KakaoPlaceResolver implements PlaceResolver {
  KakaoPlaceResolver({
    required ServiceSearch search,
    required SessionPlaceCache cache,
    DateTime Function()? now,
  }) : _search = search,
       _cache = cache,
       _now = now ?? DateTime.now;

  final ServiceSearch _search;
  final SessionPlaceCache _cache;
  final DateTime Function() _now;

  final Map<String, Future<KakaoSearchPage>> _pendingPages = {};
  final Map<String, DateTime> _offlineRetryAt = {};

  @override
  Future<PlaceResolution> resolve(ResolveRequest request) async {
    final placeId = request.providerPlaceId;
    if (placeId == null || placeId.isEmpty) return const NotFound();

    final cached = _cache.get(
      PlaceProvider.kakao,
      placeId,
      languageCode: request.languageCode,
    );
    if (cached != null) return Resolved(cached);

    // 검색어는 사용자가 직접 친 값만 쓴다(검색어가 없으면 사용자가 쓴 이름).
    final query = request.userQuery ?? request.userLabel;
    if (query == null || query.isEmpty) return const NotFound();

    final retryAt = _offlineRetryAt[query];
    if (retryAt != null && _now().isBefore(retryAt)) return const Offline();

    // 검색 화면에서 근처 결과가 적으면 전국 결과까지 이어서 보여 준다.
    // 재조회도 같은 검색어로 범위를 넓히되 두 범위를 합쳐 요청 수를 제한한다.
    GeoPoint? center = request.center;
    var page = 1;
    for (var attempt = 0; attempt < kKakaoMaxResolvePages; attempt++) {
      final KakaoSearchPage result;
      try {
        result = await _fetchPage(query, center, page);
      } on SearchException catch (error) {
        return _resolutionForFailure(error, query);
      }
      _offlineRetryAt.remove(query);

      // 같은 검색어로 저장한 다른 장소도 바로 표시할 수 있게 결과를 모두 메모리에 둔다.
      _cacheAll(result.candidates, request.languageCode);
      final match = _cache.get(
        PlaceProvider.kakao,
        placeId,
        languageCode: request.languageCode,
      );
      if (match != null) return Resolved(match);
      if (result.isEnd) {
        if (center == null) break;
        center = null;
        page = 1;
      } else {
        page++;
      }
    }
    return const NotFound();
  }

  Future<KakaoSearchPage> _fetchPage(String query, GeoPoint? center, int page) {
    final key = '$query|${center?.lat},${center?.lng}|$page';
    return _pendingPages.putIfAbsent(key, () async {
      try {
        return await _search.searchKakaoPage(
          query,
          options: KakaoSearchOptions(
            centerLat: center?.lat,
            centerLng: center?.lng,
            radiusMeters: center == null ? null : kKakaoResolveRadiusMeters,
            page: page,
            size: kKakaoResolvePageSize,
          ),
        );
      } finally {
        _pendingPages.remove(key);
      }
    });
  }

  void _cacheAll(List<PlaceCandidate> candidates, String languageCode) {
    final fetchedAt = _now();
    for (final candidate in candidates) {
      final placeId = candidate.providerPlaceId;
      if (placeId == null) continue;
      _cache.put(
        PlaceProvider.kakao,
        placeId,
        ResolvedPlace(
          title: candidate.title,
          address: candidate.address,
          point: GeoPoint(candidate.lat, candidate.lng),
          category: candidate.category,
          fetchedAt: fetchedAt,
        ),
        languageCode: languageCode,
      );
    }
  }

  PlaceResolution _resolutionForFailure(SearchException error, String query) {
    switch (error.failure) {
      case SearchFailure.network:
        _offlineRetryAt[query] = _now().add(kOfflineRetryBackoff);
        return const Offline();
      case SearchFailure.quotaExceeded:
        return const QuotaExceeded();
      case SearchFailure.notFound:
        return const NotFound();
      case SearchFailure.other:
        return const LookupFailed();
    }
  }
}
