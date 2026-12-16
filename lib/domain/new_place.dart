import 'package:pj_trip/db/model/model_place.dart';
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

  /// 지도 위치를 모르는 일정. 사용자가 확인한 이름만 담고 나중에 같은 행에 연결한다.
  factory NewPlace.nameOnly(String name) {
    final label = _nonEmpty(name);
    if (label == null) throw ArgumentError('A name is required.');
    return NewPlace._(provider: PlaceProvider.unlinked, userLabel: label);
  }

  /// 공유 글의 공식 링크에서 검증한 ID와 받은 이름만 가져온다.
  /// 카카오는 저장한 이름으로 재검색한 뒤 ID가 같은 결과만 연결한다.
  factory NewPlace.sharedId({
    required PlaceProvider provider,
    required String id,
    required String name,
  }) {
    if ((provider != PlaceProvider.kakao && provider != PlaceProvider.google) ||
        _nonEmpty(id) == null ||
        _nonEmpty(name) == null) {
      throw ArgumentError('Invalid linked place.');
    }
    return NewPlace._(
      provider: provider,
      providerPlaceId: id,
      userLabel: name.trim(),
    );
  }

  factory NewPlace.sharedPin(GeoPoint point, String name) {
    if (!GeoPoint.isValid(point.lat, point.lng) || _nonEmpty(name) == null) {
      throw ArgumentError('Invalid shared pin.');
    }
    return NewPlace._(
      provider: PlaceProvider.pin,
      pin: point,
      pinSource: PinSource.sharedPin,
      userLabel: name.trim(),
    );
  }

  NewPlace withName(String name) {
    final label = _nonEmpty(name);
    if (label == null) throw ArgumentError('A name is required.');
    return NewPlace._(
      provider: provider,
      providerPlaceId: providerPlaceId,
      userQuery: userQuery,
      userLabel: label,
      pin: pin,
      pinSource: pinSource,
    );
  }

  /// 내 일정 복사 시 기존 연결과 재검색어를 보존한다.
  factory NewPlace.fromSaved(ModelPlace saved) => NewPlace._(
    provider: saved.provider,
    providerPlaceId: saved.providerPlaceId,
    userQuery: saved.userQuery,
    userLabel: saved.userLabel,
    pin: saved.pin,
    pinSource: saved.pinSource,
  );

  /// 검색 결과에서 고른 장소. 후보의 상호·주소·좌표는 버리고 ID와 사용자가 친 검색어만 남긴다.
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
      // 검색어는 사용자 입력이라 공급자와 상관없이 남긴다. 카카오는 다시 찾기에,
      // 둘 다 사용자가 이름을 정하지 않았을 때 보여 줄 이름으로 쓴다.
      userQuery: _nonEmpty(candidate.userQuery),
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
