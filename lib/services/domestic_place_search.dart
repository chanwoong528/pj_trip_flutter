import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/services/service_search.dart';

/// 근처 결과가 이보다 적으면 전국 결과를 뒤에 이어 붙인다.
const int kNearbyMinResults = 3;

/// 국내(카카오) 장소 검색을 어느 범위로 했는지. 화면에 작게 알려 준다.
enum DomesticSearchScope {
  /// 여행지 중심 반경 안의 결과만.
  nearby,

  /// 근처 결과가 적어 전국 결과를 뒤에 이어 붙였다.
  widened,

  /// 사용자가 "전국에서 찾기"를 골랐다.
  nationwide,
}

typedef DomesticSearchResult = ({
  List<PlaceCandidate> candidates,
  DomesticSearchScope scope,
});

/// 국내 여행의 장소 검색. 여행지 중심(travel lat/lng)에서 카카오 최대 반경 안을 먼저 찾고,
/// 결과가 [kNearbyMinResults]개보다 적으면 전국 결과를 겹치지 않게 뒤에 붙인다.
/// [isNationwide]가 true면 처음부터 전국에서 찾는다.
/// '근처만'을 직접 선택했거나 검색어가 바뀌었으면 추가 요청을 하지 않는다.
Future<DomesticSearchResult> searchDomesticPlaces(
  ServiceSearch serviceSearch,
  ModelTravel travel,
  String query, {
  required bool isNationwide,
  bool widenIfNeeded = true,
  bool Function()? isCurrent,
}) async {
  if (isNationwide) {
    return (
      candidates: await serviceSearch.searchKakao(query),
      scope: DomesticSearchScope.nationwide,
    );
  }

  final nearby = await serviceSearch.searchKakao(
    query,
    options: KakaoSearchOptions(
      centerLat: travel.lat,
      centerLng: travel.lng,
      radiusMeters: kKakaoMaxRadiusMeters,
    ),
  );
  final nearbyResult = (candidates: nearby, scope: DomesticSearchScope.nearby);
  if (!widenIfNeeded ||
      nearby.length >= kNearbyMinResults ||
      isCurrent?.call() == false) {
    return nearbyResult;
  }

  final List<PlaceCandidate> nationwide;
  try {
    nationwide = await serviceSearch.searchKakao(query);
  } on SearchException {
    if (nearby.isEmpty) rethrow;
    return nearbyResult;
  }
  final nearbyIds = nearby
      .map((candidate) => candidate.providerPlaceId)
      .toSet();
  final extra = nationwide
      .where((candidate) => nearbyIds.add(candidate.providerPlaceId))
      .toList();
  if (extra.isEmpty) return nearbyResult;
  return (
    candidates: [...nearby, ...extra],
    scope: DomesticSearchScope.widened,
  );
}
