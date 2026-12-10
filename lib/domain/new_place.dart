import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';

/// 장소를 일정에 저장할 때 Repository에 넘기는 값.
///
/// API 후보를 통째로 받지 않는다. 공급자 ID, 사용자 입력, 사용자 핀만 담는다.
class NewPlace {
  const NewPlace._({
    required this.provider,
    this.providerPlaceId,
    this.userQuery,
    this.userLabel,
    this.pin,
    this.pinSource,
  });

  /// 검색 결과에서 고른 장소. 후보의 상호·주소·좌표는 버리고 ID와 검색어만 남긴다.
  /// [userLabel]은 사용자가 빈칸에 직접 쓴 이름이다.
  factory NewPlace.fromCandidate(
    PlaceCandidate candidate, {
    String? userLabel,
  }) {
    final provider = candidate.provider;
    final placeId = candidate.providerPlaceId;
    final isLinkable =
        (provider == PlaceProvider.kakao || provider == PlaceProvider.google) &&
        placeId != null &&
        placeId.isNotEmpty;
    if (!isLinkable) {
      throw ArgumentError.value(
        candidate.provider,
        'candidate',
        'Only Kakao or Google results with an id can be saved.',
      );
    }

    return NewPlace._(
      provider: provider!,
      providerPlaceId: placeId,
      // 구글 장소는 place ID만으로 다시 찾으므로 검색어를 남기지 않는다.
      userQuery: provider == PlaceProvider.kakao
          ? _nonEmpty(candidate.userQuery)
          : null,
      userLabel: _nonEmpty(userLabel),
    );
  }

  /// "직접 핀 찍기" 화면에서 사용자가 탭한 좌표와 직접 쓴 이름.
  factory NewPlace.manualPin({
    required double lat,
    required double lng,
    String? userLabel,
  }) {
    if (!GeoPoint.isValid(lat, lng)) {
      throw ArgumentError('Invalid pin coordinate: $lat, $lng');
    }
    return NewPlace._(
      provider: PlaceProvider.pin,
      userLabel: _nonEmpty(userLabel),
      pin: GeoPoint(lat, lng),
      pinSource: PinSource.manualPin,
    );
  }

  final PlaceProvider provider;
  final String? providerPlaceId;
  final String? userQuery;
  final String? userLabel;
  final GeoPoint? pin;
  final PinSource? pinSource;

  /// place 테이블에 넣을 열. 허용된 필드만 들어간다.
  Map<String, Object?> toLinkColumns() => {
    'provider': provider.dbValue,
    'providerPlaceId': providerPlaceId,
    'userQuery': userQuery,
    'pinLat': pin?.lat,
    'pinLng': pin?.lng,
    'pinSource': pinSource?.dbValue,
  };
}

String? _nonEmpty(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return trimmed;
}
