import 'package:pj_trip/domain/geo_bounds.dart';
import 'package:pj_trip/domain/place_category.dart';
import 'package:pj_trip/domain/place_provider.dart';

/// 검색 API(카카오·구글·Nominatim)나 지도 탭에서 얻은, 아직 저장되지 않은 장소.
///
/// 메모리 전용이다. [title], [address], [lat], [lng]는 화면 표시에만 쓰고 저장하지 않는다.
/// 저장할 때는 `NewPlace.fromCandidate`가 [provider], [providerPlaceId], [userQuery]만 가져간다.
/// 제공자마다 좌표 필드 이름과 순서가 달라서, 변환은 반드시 아래 팩토리에서만 한다.
class PlaceCandidate {
  const PlaceCandidate({
    required this.title,
    required this.address,
    required this.lat,
    required this.lng,
    this.bounds,
    this.provider,
    this.providerPlaceId,
    this.userQuery,
    this.category,
  });

  final String title;
  final String address;
  final double lat;
  final double lng;
  final GeoBounds? bounds;

  /// 저장할 수 있는 검색 결과면 kakao 또는 google. 주소 미리보기·여행지 후보는 null.
  final PlaceProvider? provider;
  final String? providerPlaceId;

  /// 이 후보를 찾을 때 사용자가 검색창에 직접 친 검색어.
  final String? userQuery;

  /// 카카오 분류를 바꾼 앱 분류. 화면 표시 전용이고 저장하지 않는다(구글·주소는 null).
  final PlaceCategory? category;

  bool get isSavable =>
      provider != null && (providerPlaceId?.isNotEmpty ?? false);

  PlaceCandidate withUserQuery(String query) {
    return PlaceCandidate(
      title: title,
      address: address,
      lat: lat,
      lng: lng,
      bounds: bounds,
      provider: provider,
      providerPlaceId: providerPlaceId,
      userQuery: query,
      category: category,
    );
  }

  /// 카카오 로컬 검색: `x` = 경도, `y` = 위도 (문자열).
  factory PlaceCandidate.fromKakao(Map<String, dynamic> json) {
    final roadAddress = json['road_address_name'] as String? ?? '';
    final lotAddress = json['address_name'] as String? ?? '';
    return PlaceCandidate(
      title: json['place_name'] as String? ?? '',
      address: roadAddress.isNotEmpty ? roadAddress : lotAddress,
      lat: double.parse(json['y'] as String),
      lng: double.parse(json['x'] as String),
      provider: PlaceProvider.kakao,
      providerPlaceId: json['id']?.toString(),
      category: categoryFromKakao(
        json['category_group_code'] as String?,
        json['category_name'] as String?,
      ),
    );
  }

  /// 카카오 좌표→주소 변환 결과. 지도에서 찍은 지점([lat], [lng])에 주소를 붙인다.
  /// 미리보기 전용이라 저장할 수 없다([provider]가 null).
  /// 건물 이름이 있으면 제목으로, 없으면 주소를 제목으로 쓴다.
  factory PlaceCandidate.fromKakaoAddress(
    Map<String, dynamic> json, {
    required double lat,
    required double lng,
  }) {
    final roadAddress = json['road_address'] as Map<String, dynamic>?;
    final lotAddress = json['address'] as Map<String, dynamic>?;
    final buildingName = roadAddress?['building_name'] as String? ?? '';
    final address =
        roadAddress?['address_name'] as String? ??
        lotAddress?['address_name'] as String? ??
        '';

    return PlaceCandidate(
      title: buildingName.isNotEmpty ? buildingName : address,
      address: buildingName.isNotEmpty ? address : '',
      lat: lat,
      lng: lng,
    );
  }

  /// 구글 Places (New): `location.latitude` / `location.longitude` (숫자).
  factory PlaceCandidate.fromGoogle(Map<String, dynamic> json) {
    final displayName = json['displayName'] as Map<String, dynamic>?;
    final location = json['location'] as Map<String, dynamic>;
    return PlaceCandidate(
      title: displayName?['text'] as String? ?? '',
      address: json['formattedAddress'] as String? ?? '',
      lat: (location['latitude'] as num).toDouble(),
      lng: (location['longitude'] as num).toDouble(),
      provider: PlaceProvider.google,
      providerPlaceId: json['id'] as String?,
    );
  }

  /// Nominatim: `lat` / `lon` (문자열), `boundingbox` = [남, 북, 서, 동].
  ///
  /// 제목은 사용자가 고른 바로 그 장소의 이름(`name`)을 먼저 쓰고, 없으면 주소의 가장 작은
  /// 행정 구역부터 찾는다(군 단위만 있는 "양양군"도 이름이 나온다).
  /// 보조 줄은 "도·주, 국가"다. 같은 이름의 도시(런던, 영국 / 런던, 캐나다)를 가르는 데 쓴다.
  factory PlaceCandidate.fromNominatim(Map<String, dynamic> json) {
    final address = json['address'] as Map<String, dynamic>? ?? const {};
    final boundingBox = json['boundingbox'] as List<dynamic>?;
    final title =
        _firstNonEmpty([
          json['name'],
          for (final key in _nominatimPlaceKeys) address[key],
        ]) ??
        '';
    final region = _firstNonEmpty([address['state'], address['province']]);
    final country = _firstNonEmpty([address['country']]);
    final subtitle = [
      if (region != null && region != title) region,
      if (country != null && country != title) country,
    ].join(', ');

    return PlaceCandidate(
      title: title,
      address: subtitle,
      lat: double.parse(json['lat'] as String),
      lng: double.parse(json['lon'] as String),
      bounds: boundingBox == null
          ? null
          : GeoBounds(
              lowLatitude: double.parse(boundingBox[0] as String),
              highLatitude: double.parse(boundingBox[1] as String),
              lowLongitude: double.parse(boundingBox[2] as String),
              highLongitude: double.parse(boundingBox[3] as String),
            ),
    );
  }
}

/// Nominatim 주소에서 장소 이름으로 쓸 행정 구역 키. 작은 단위부터.
const List<String> _nominatimPlaceKeys = [
  'city',
  'town',
  'village',
  'municipality',
  'county',
  'state_district',
  'province',
  'state',
  'region',
  'country',
];

String? _firstNonEmpty(Iterable<Object?> values) {
  for (final value in values) {
    if (value is! String) continue;
    final trimmed = value.trim();
    if (trimmed.isNotEmpty) return trimmed;
  }
  return null;
}
