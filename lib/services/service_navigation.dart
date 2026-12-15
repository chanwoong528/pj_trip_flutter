import 'package:url_launcher/url_launcher.dart';

import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/utils/geo.dart';
import 'package:pj_trip/utils/safe_log.dart';

/// 사용자 좌표(핀)까지의 길찾기 링크. 한국은 카카오맵, 그 외는 구글 지도.
/// API 응답 좌표에는 쓰지 않는다.
Uri buildDirectionsUri({
  required String name,
  required double lat,
  required double lng,
}) {
  if (isInKorea(lat, lng)) {
    return Uri.parse(
      'https://map.kakao.com/link/to/${_kakaoLinkName(name)},$lat,$lng',
    );
  }

  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': '$lat,$lng',
  });
}

/// 사용자 좌표(핀)를 지도에서 보는 링크.
Uri buildPinViewUri({
  required String name,
  required double lat,
  required double lng,
}) {
  if (isInKorea(lat, lng)) {
    return Uri.parse(
      'https://map.kakao.com/link/map/${_kakaoLinkName(name)},$lat,$lng',
    );
  }

  return Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': '$lat,$lng',
  });
}

// 카카오맵 링크는 "이름,위도,경도" 형식이라 이름에 쉼표가 있으면 안 된다.
String _kakaoLinkName(String name) {
  final safeName = name.replaceAll(',', ' ').trim();
  return Uri.encodeComponent(safeName.isEmpty ? '-' : safeName);
}

/// 장소의 공식 링크를 만들 재료. 공급자 ID나 사용자 핀만 쓴다.
/// 카카오 응답 좌표는 외부 지도에 넘기지 않는다.
class PlaceLinkTarget {
  const PlaceLinkTarget({
    required this.provider,
    required this.label,
    this.providerPlaceId,
    this.pin,
  });

  /// 링크 텍스트는 사용자가 쓴 이름, 없으면 [fallbackLabel](l10n "장소" 등)이다.
  /// API 상호는 외부 URL에 넣지 않는다. 카카오 장소 링크에는 ID만 들어간다.
  factory PlaceLinkTarget.ofPlace(
    ModelPlace place, {
    required String fallbackLabel,
  }) {
    return PlaceLinkTarget(
      provider: place.provider,
      label: place.userLabel ?? fallbackLabel,
      providerPlaceId: place.providerPlaceId,
      pin: place.pin,
    );
  }

  /// 아직 저장하지 않은 검색 결과. 저장할 수 없는 후보(주소 미리보기)는 null.
  /// 사용자 이름이 아직 없으므로 링크 텍스트는 [fallbackLabel]이다(API 상호 금지).
  static PlaceLinkTarget? ofCandidate(
    PlaceCandidate candidate, {
    required String fallbackLabel,
  }) {
    if (!candidate.isSavable) return null;
    return PlaceLinkTarget(
      provider: candidate.provider!,
      label: fallbackLabel,
      providerPlaceId: candidate.providerPlaceId,
    );
  }

  final PlaceProvider provider;
  final String label;
  final String? providerPlaceId;
  final GeoPoint? pin;

  String? get _placeId {
    final placeId = providerPlaceId;
    if (placeId == null || placeId.isEmpty) return null;
    return placeId;
  }

  /// 장소를 지도 앱에서 보는 링크. 만들 수 없으면 null.
  Uri? get viewUri {
    switch (provider) {
      case PlaceProvider.kakao:
        final placeId = _placeId;
        if (placeId == null) return null;
        return Uri.https('place.map.kakao.com', '/$placeId');
      case PlaceProvider.google:
        final placeId = _placeId;
        if (placeId == null) return null;
        return Uri.https('www.google.com', '/maps/search/', {
          'api': '1',
          'query': label,
          'query_place_id': placeId,
        });
      case PlaceProvider.pin:
        final point = pin;
        if (point == null) return null;
        return buildPinViewUri(name: label, lat: point.lat, lng: point.lng);
      case PlaceProvider.unlinked:
        return null;
    }
  }

  /// 길찾기 링크. 만들 수 없으면 null.
  Uri? get directionsUri {
    switch (provider) {
      case PlaceProvider.kakao:
        final placeId = _placeId;
        if (placeId == null) return null;
        return Uri.https('map.kakao.com', '/link/to/$placeId');
      case PlaceProvider.google:
        final placeId = _placeId;
        if (placeId == null) return null;
        return Uri.https('www.google.com', '/maps/dir/', {
          'api': '1',
          'destination': label,
          'destination_place_id': placeId,
        });
      case PlaceProvider.pin:
        final point = pin;
        if (point == null) return null;
        return buildDirectionsUri(name: label, lat: point.lat, lng: point.lng);
      case PlaceProvider.unlinked:
        return null;
    }
  }
}

/// 지도 앱(없으면 브라우저)으로 링크를 연다. 열지 못하면 false.
Future<bool> openMapUri(Uri? uri) async {
  if (uri == null) return false;
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (error) {
    logErrorSafely('Failed to open map link', error);
    return false;
  }
}
