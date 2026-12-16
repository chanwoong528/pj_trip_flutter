import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/domain/course_plan.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';
import 'package:pj_trip/services/place_resolver/session_place_cache.dart';
import 'package:pj_trip/services/service_search.dart';
import 'package:pj_trip/utils/geo.dart';

/// 한 번에 외부로 보낼 수 있는 서로 다른 장소 이름 수.
const courseSearchBatch = 12;
String matchKey(String value) =>
    value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

/// API 응답은 지금 보는 화면에서만 사용한다. 저장할 때는 [link]만 쓴다.
class MatchOption {
  const MatchOption({required this.link, this.result, this.trip});
  final NewPlace link;
  final PlaceCandidate? result;
  final String? trip;
  GeoPoint? get point =>
      result == null ? link.pin : GeoPoint(result!.lat, result!.lng);
  Object get identity => (link.provider, link.providerPlaceId, link.pin);

  void remember(SessionPlaceCache cache, String language) {
    final item = result;
    if (item == null) return;
    cache.put(
      link.provider,
      link.providerPlaceId!,
      ResolvedPlace(
        title: item.title,
        address: item.address,
        point: point,
        category: item.category,
        fetchedAt: DateTime.now(),
      ),
      languageCode: language,
    );
  }
}

class CourseMatcher {
  CourseMatcher(this.city, this.search, this.language);
  final PlaceCandidate city;
  final ServiceSearch search;
  final String language;
  final _local = <String, Map<Object, MatchOption>>{};
  bool get domestic => isInKorea(city.lat, city.lng);
  bool get canSearch => search.configuredFor(korea: domestic);

  bool _near(GeoPoint p) {
    if (!GeoPoint.isValid(p.lat, p.lng) ||
        isInKorea(p.lat, p.lng) != domestic) {
      return false;
    }
    final meters = pointDistance(GeoPoint(city.lat, city.lng), p);
    final box = city.bounds;
    if (box == null || !box.isValid) return meters <= kKakaoMaxRadiusMeters;
    final inside =
        p.lat >= box.lowLatitude &&
        p.lat <= box.highLatitude &&
        (box.lowLongitude <= box.highLongitude
            ? p.lng >= box.lowLongitude && p.lng <= box.highLongitude
            : p.lng >= box.lowLongitude || p.lng <= box.highLongitude);
    return inside && meters <= 60000;
  }

  /// 과거 여행의 메모나 사진을 보지 않고 같은 지역의 사용자 표시 이름만 대조한다.
  void indexSaved(Iterable<ModelTravel> trips) {
    for (final travel in trips) {
      if (travel.isInKorea != domestic) continue;
      for (final day in travel.trips) {
        for (final place in day.places) {
          final name = place.userGivenName;
          if (name == null ||
              name.trim().isEmpty ||
              place.provider == PlaceProvider.unlinked ||
              (place.provider == PlaceProvider.pin && place.pin == null) ||
              (place.provider != PlaceProvider.pin &&
                  (place.providerPlaceId ?? '').isEmpty) ||
              (place.provider == PlaceProvider.google && domestic) ||
              (place.provider == PlaceProvider.kakao && !domestic) ||
              !_near(place.pin ?? GeoPoint(travel.lat, travel.lng))) {
            continue;
          }
          final option = MatchOption(
            link: NewPlace.fromSaved(place),
            trip: travel.travelName,
          );
          (_local[matchKey(name)] ??= {})[option.identity] = option;
        }
      }
    }
  }

  List<MatchOption> saved(String name) =>
      _local[matchKey(name)]?.values.toList() ?? const [];

  Future<List<MatchOption>> find(String name) async {
    final query = name.trim();
    if (query.isEmpty ||
        query.length > 100 ||
        query.contains(RegExp(r'https?://|[\r\n]', caseSensitive: false))) {
      return const [];
    }
    final results = domestic
        ? await search.searchKakao(
            query,
            options: KakaoSearchOptions(
              centerLat: city.lat,
              centerLng: city.lng,
              radiusMeters: kKakaoMaxRadiusMeters,
            ),
          )
        : await search.searchGoogleText(
            query,
            languageCode: language,
            bounds: city.bounds,
          );
    final seen = <String>{};
    return [
      for (final c in results)
        if (c.isSavable &&
            c.provider ==
                (domestic ? PlaceProvider.kakao : PlaceProvider.google) &&
            GeoPoint.isValid(c.lat, c.lng) &&
            seen.add(c.providerPlaceId!))
          MatchOption(
            link: NewPlace.fromCandidate(c.withUserQuery(query)),
            result: c,
          ),
    ];
  }

  /// 첫 번째 결과라는 이유로 지점을 정하지 않는다. 같은 이름의 다른 지점이나
  /// 도시 경계를 벗어난 결과는 확인할 후보로만 둔다.
  MatchOption? suggest(String name, List<MatchOption> options) {
    // 지난번에 붙인 별명(예: 숙소·점심)은 같은 장소라는 근거가 아니다.
    if (options.any((item) => item.result == null)) return null;
    final key = matchKey(name);
    final exact = options
        .where((item) => matchKey(item.result!.title) == key)
        .toList();
    if (exact.length != 1) return null;
    final item = exact.single;
    if (item.point == null || !_near(item.point!)) return null;
    // '카페봄해운대점', '카페봄(본점)'처럼 띄어쓰기 없는 지점도 확인받는다.
    final compact = key.replaceAll(' ', '');
    if (options.any(
      (other) =>
          other != item &&
          matchKey(other.result!.title).replaceAll(' ', '').startsWith(compact),
    )) {
      return null;
    }
    return item;
  }
}
