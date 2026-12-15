import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_category.dart';
import 'package:pj_trip/domain/place_provider.dart';

/// 공급자에서 방금 받은 표시용 값. 메모리에만 존재하고 디스크에 쓰지 않는다.
class ResolvedPlace {
  const ResolvedPlace({
    this.title,
    this.address,
    this.point,
    this.category,
    required this.fetchedAt,
  });

  final String? title;
  final String? address;
  final GeoPoint? point;

  /// 카카오 분류를 바꾼 앱 분류. 구글은 분류를 요청하지 않으므로 null.
  final PlaceCategory? category;
  final DateTime fetchedAt;
}

/// 저장한 장소를 화면에 보여 주려고 다시 찾은 결과.
sealed class PlaceResolution {
  const PlaceResolution();

  /// 지도에 그릴 수 있는 좌표(실시간 값 또는 허용된 캐시). 없으면 null.
  GeoPoint? get point => null;
}

/// 공급자에서 찾았다.
class Resolved extends PlaceResolution {
  const Resolved(this.place);

  final ResolvedPlace place;

  @override
  GeoPoint? get point => place.point;
}

/// 조회할 필요가 없는 장소(사용자 핀).
class LocalOnly extends PlaceResolution {
  const LocalOnly();
}

/// 위치가 연결되지 않은 장소(이름만 담았거나 예전 데이터인 경우).
class Unlinked extends PlaceResolution {
  const Unlinked();
}

/// 공급자에서 찾지 못했다(폐업, ID 폐기, 검색 순위 변경).
class NotFound extends PlaceResolution {
  const NotFound();
}

/// 연결이 없어 조회하지 못했다. [cachedPoint]는 허용된 캐시 좌표.
class Offline extends PlaceResolution {
  const Offline({this.cachedPoint});

  final GeoPoint? cachedPoint;

  @override
  GeoPoint? get point => cachedPoint;
}

/// 공급자 호출 한도를 넘었다. 검색 서비스에서 대기 시간 동안 추가 요청을 막는다.
class QuotaExceeded extends PlaceResolution {
  const QuotaExceeded({this.cachedPoint});

  final GeoPoint? cachedPoint;

  @override
  GeoPoint? get point => cachedPoint;
}

/// 그 밖의 이유(키 오류, 서버 오류)로 조회하지 못했다.
class LookupFailed extends PlaceResolution {
  const LookupFailed({this.cachedPoint});

  final GeoPoint? cachedPoint;

  @override
  GeoPoint? get point => cachedPoint;
}

/// 다시 찾기 요청. Riverpod family 키로도 쓰므로 값 비교를 구현한다.
class ResolveRequest {
  const ResolveRequest({
    required this.provider,
    required this.providerPlaceId,
    required this.userQuery,
    required this.userLabel,
    required this.needTitle,
    required this.center,
    required this.languageCode,
  });

  /// 구글 목록·지도는 사용자 이름이나 검색어가 있으면 좌표만 필요하다.
  /// 이름이 없는 예전 장소나 상세 화면에서는 실시간 상호도 확인한다.
  factory ResolveRequest.of(
    ModelPlace place, {
    bool? needTitle,
    required GeoPoint center,
    required String languageCode,
  }) {
    return ResolveRequest(
      provider: place.provider,
      providerPlaceId: place.providerPlaceId,
      userQuery: place.userQuery,
      userLabel: place.userLabel,
      needTitle:
          needTitle ??
          (place.provider == PlaceProvider.google
              ? place.userGivenName == null
              : place.userLabel == null),
      center: place.pin ?? center,
      languageCode: languageCode,
    );
  }

  final PlaceProvider provider;
  final String? providerPlaceId;
  final String? userQuery;
  final String? userLabel;
  final bool needTitle;

  /// 카카오 검색 중심. 사용자 핀이나 여행지(OpenStreetMap) 좌표다.
  final GeoPoint center;
  final String languageCode;

  @override
  bool operator ==(Object other) =>
      other is ResolveRequest &&
      other.provider == provider &&
      other.providerPlaceId == providerPlaceId &&
      other.userQuery == userQuery &&
      other.userLabel == userLabel &&
      other.needTitle == needTitle &&
      other.center == center &&
      other.languageCode == languageCode;

  @override
  int get hashCode => Object.hash(
    provider,
    providerPlaceId,
    userQuery,
    userLabel,
    needTitle,
    center,
    languageCode,
  );
}

abstract interface class PlaceResolver {
  Future<PlaceResolution> resolve(ResolveRequest request);
}

/// 공급자별 resolver로 나눠 보낸다.
class CompositePlaceResolver implements PlaceResolver {
  const CompositePlaceResolver({required this.kakao, required this.google});

  final PlaceResolver kakao;
  final PlaceResolver google;

  @override
  Future<PlaceResolution> resolve(ResolveRequest request) async {
    switch (request.provider) {
      case PlaceProvider.kakao:
        return kakao.resolve(request);
      case PlaceProvider.google:
        return google.resolve(request);
      case PlaceProvider.pin:
        return const LocalOnly();
      case PlaceProvider.unlinked:
        return const Unlinked();
    }
  }
}
