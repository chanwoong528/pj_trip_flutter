import 'package:pj_trip/constant/constant.dart';
import 'package:pj_trip/db/google_coord_cache.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';
import 'package:pj_trip/services/place_resolver/session_place_cache.dart';
import 'package:pj_trip/services/service_search.dart';
import 'package:pj_trip/utils/safe_log.dart';

const List<String> _locationOnlyFields = ['location'];
const List<String> _titleFields = [
  'displayName',
  'formattedAddress',
  'location',
];

/// 구글 장소를 place ID로 다시 찾는다(Place Details).
///
/// - 상호·주소는 [SessionPlaceCache](메모리)에만 둔다.
/// - 좌표는 [GoogleCoordCache]에 [kGoogleCoordCacheDays]일 둔다. 약관이 허용한 유일한 디스크 저장이다.
/// - 이름이 필요 없고(사용자 이름이 있음) 유효한 캐시 좌표가 있으면 호출하지 않는다.
/// - 좌표 캐시를 읽거나 쓰지 못해도 조회는 계속하고, 받은 응답은 그대로 돌려준다.
class GooglePlaceResolver implements PlaceResolver {
  GooglePlaceResolver({
    required ServiceSearch search,
    required SessionPlaceCache cache,
    required GoogleCoordCache coordCache,
    DateTime Function()? now,
  }) : _search = search,
       _cache = cache,
       _coordCache = coordCache,
       _now = now ?? DateTime.now;

  final ServiceSearch _search;
  final SessionPlaceCache _cache;
  final GoogleCoordCache _coordCache;
  final DateTime Function() _now;

  final Map<(String, bool, String), Future<PlaceResolution>> _pending = {};
  final Map<String, DateTime> _offlineRetryAt = {};

  @override
  Future<PlaceResolution> resolve(ResolveRequest request) {
    final placeId = request.providerPlaceId;
    if (placeId == null || placeId.isEmpty) {
      return Future.value(const NotFound());
    }

    final key = (placeId, request.needTitle, request.languageCode);
    return _pending.putIfAbsent(key, () async {
      try {
        return await _resolve(placeId, request);
      } finally {
        _pending.remove(key);
      }
    });
  }

  Future<PlaceResolution> _resolve(
    String placeId,
    ResolveRequest request,
  ) async {
    final languageCode = request.languageCode;
    final cached = _cache.get(
      PlaceProvider.google,
      placeId,
      languageCode: languageCode,
    );
    final hasEnoughCached =
        cached != null && (!request.needTitle || cached.title != null);
    if (hasEnoughCached) return Resolved(cached);

    final cachedPoint = await _readCachedPoint(placeId);
    if (!request.needTitle && cachedPoint != null) {
      return Resolved(
        ResolvedPlace(
          title: cached?.title,
          address: cached?.address,
          point: cachedPoint,
          fetchedAt: cached?.fetchedAt ?? _now(),
        ),
      );
    }

    // 상세 조회도 좌표를 돌려준다. 같은 언어의 요청이 이미 있으면 합친다.
    if (!request.needTitle) {
      final details = _pending[(placeId, true, languageCode)];
      if (details != null) return details;
    }

    final retryAt = _offlineRetryAt[placeId];
    if (retryAt != null && _now().isBefore(retryAt)) {
      return Offline(cachedPoint: cachedPoint);
    }

    final Map<String, dynamic> details;
    try {
      details = await _search.getGooglePlaceDetails(
        placeId,
        fields: request.needTitle ? _titleFields : _locationOnlyFields,
        languageCode: request.languageCode,
      );
    } on SearchException catch (error) {
      return _resolutionForFailure(error, placeId, cachedPoint);
    }
    _offlineRetryAt.remove(placeId);

    final point = _parsePoint(details['location']);
    if (point == null) return LookupFailed(cachedPoint: cachedPoint);
    if (!request.needTitle) {
      // 지도보다 뒤에 열었던 상세가 먼저 도착했으면 그 이름·주소·좌표를 보존한다.
      final current = _cache.get(
        PlaceProvider.google,
        placeId,
        languageCode: languageCode,
      );
      if (current != null && current.point != null) return Resolved(current);
    }
    await _writeCachedPoint(placeId, point);

    final displayName = details['displayName'];
    final title = displayName is Map ? displayName['text'] : null;
    final address = details['formattedAddress'];
    if (request.needTitle && (title is! String || title.trim().isEmpty)) {
      return LookupFailed(cachedPoint: point);
    }
    final latest = _cache.get(
      PlaceProvider.google,
      placeId,
      languageCode: languageCode,
    );
    final resolved = ResolvedPlace(
      title: title is String ? title : latest?.title,
      address: address is String ? address : latest?.address,
      point: point,
      fetchedAt: _now(),
    );
    _cache.put(
      PlaceProvider.google,
      placeId,
      resolved,
      languageCode: languageCode,
    );
    return Resolved(resolved);
  }

  /// 캐시를 못 읽으면 캐시가 없는 것으로 본다. 로그에는 예외 타입만 남긴다.
  Future<GeoPoint?> _readCachedPoint(String placeId) async {
    try {
      return await _coordCache.get(placeId);
    } catch (error) {
      logErrorSafely('Failed to read the Google coordinate cache', error);
      return null;
    }
  }

  /// 캐시를 못 써도 방금 받은 응답은 그대로 쓴다.
  Future<void> _writeCachedPoint(String placeId, GeoPoint point) async {
    try {
      await _coordCache.put(placeId, point);
    } catch (error) {
      logErrorSafely('Failed to write the Google coordinate cache', error);
    }
  }

  GeoPoint? _parsePoint(Object? location) {
    if (location is! Map<String, dynamic>) return null;
    final lat = location['latitude'];
    final lng = location['longitude'];
    if (lat is! num || lng is! num) return null;
    if (!GeoPoint.isValid(lat.toDouble(), lng.toDouble())) return null;
    return GeoPoint(lat.toDouble(), lng.toDouble());
  }

  PlaceResolution _resolutionForFailure(
    SearchException error,
    String placeId,
    GeoPoint? cachedPoint,
  ) {
    switch (error.failure) {
      case SearchFailure.network:
        _offlineRetryAt[placeId] = _now().add(kOfflineRetryBackoff);
        return Offline(cachedPoint: cachedPoint);
      case SearchFailure.quotaExceeded:
        return QuotaExceeded(cachedPoint: cachedPoint);
      case SearchFailure.notFound:
        return const NotFound();
      case SearchFailure.other:
        return LookupFailed(cachedPoint: cachedPoint);
    }
  }
}
