import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_category.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';

/// 화면에 보여 줄 장소 상태.
enum PlaceStatus {
  loading,
  ready,
  offline,
  notFound,
  quotaExceeded,
  nameOnly,
  unlinked,
  failed,
}

/// 화면이 보는 장소: 저장값([place]) + 방금 다시 찾은 값([resolution]).
class PlaceView {
  const PlaceView({required this.place, required this.order, this.resolution});

  final ModelPlace place;

  /// 일차 안에서의 번호(1부터). 마커 번호와 "장소 N"에 쓴다.
  final int order;

  /// 아직 찾는 중이면 null.
  final PlaceResolution? resolution;

  ResolvedPlace? get _resolved => switch (resolution) {
    Resolved(:final place) => place,
    _ => null,
  };

  /// 공급자에서 방금 받은 상호. 저장하지 않는다.
  String? get liveTitle => _nonEmpty(_resolved?.title);

  /// 공급자에서 방금 받은 주소. 저장하지 않는다.
  String? get liveAddress => _nonEmpty(_resolved?.address);

  /// 카카오에서 방금 받은 분류를 바꾼 값. 저장하지 않는다.
  PlaceCategory? get liveCategory => _resolved?.category;

  /// 보여 줄 분류: 사용자 분류 → 실시간 카카오 분류 → 기타.
  PlaceCategory get displayCategory =>
      place.userCategory ?? liveCategory ?? PlaceCategory.etc;

  /// 사용자가 분류를 고르지 않았다(자동 분류를 보여 준다).
  bool get isCategoryAutomatic => place.userCategory == null;

  /// 사용자 분류가 없는 직접 핀은 분류 아이콘 대신 핀 아이콘을 쓴다.
  bool get showsPinIcon =>
      isCategoryAutomatic && place.provider == PlaceProvider.pin;

  /// 사용자 이름 → 실시간 상호 → 사용자가 친 검색어 → "장소 N".
  /// 실시간 상호는 화면 표시에만 쓰고 저장하지 않는다.
  String displayTitle(String Function(int order) placeLabel) {
    return place.userLabel ?? liveTitle ?? place.userQuery ?? placeLabel(order);
  }

  /// 지도에 그릴 좌표: 사용자 핀 → 실시간 좌표 → 허용된 캐시 좌표.
  GeoPoint? get mapPoint => place.pin ?? resolution?.point;

  PlaceStatus get status {
    if (place.provider == PlaceProvider.unlinked) {
      return place.userLabel == null
          ? PlaceStatus.unlinked
          : PlaceStatus.nameOnly;
    }
    return switch (resolution) {
      null => PlaceStatus.loading,
      Resolved() || LocalOnly() => PlaceStatus.ready,
      Unlinked() => PlaceStatus.unlinked,
      NotFound() => PlaceStatus.notFound,
      Offline() => PlaceStatus.offline,
      QuotaExceeded() => PlaceStatus.quotaExceeded,
      LookupFailed() => PlaceStatus.failed,
    };
  }

  /// 위치를 다시 연결하라고 안내해야 하는 상태.
  bool get needsRelink =>
      status == PlaceStatus.nameOnly ||
      status == PlaceStatus.unlinked ||
      status == PlaceStatus.notFound;
}

String? _nonEmpty(String? value) {
  if (value == null || value.isEmpty) return null;
  return value;
}
