import 'package:flutter/material.dart';

import 'package:pj_trip/components/map/map_google.dart';
import 'package:pj_trip/components/map/map_kakao.dart';
import 'package:pj_trip/domain/map_pin.dart';
import 'package:pj_trip/domain/map_view_model.dart';

/// 지역에 맞는 지도(한국: 카카오, 그 외: 구글)를 고른다.
/// 두 지도는 같은 입력(카메라·핀·임시 마커)을 받아 같은 모습으로 그린다.
class TripMap extends StatelessWidget {
  const TripMap({
    super.key,
    required this.isKorea,
    required this.camera,
    this.pins = const [],
    this.searchedMarker,
    this.onLongPressMap,
    this.onTapMap,
    this.previousDayPin,
    this.onTapPin,
  });

  final bool isKorea;

  /// 처음 위치이자, 값이 바뀔 때마다 지도가 따라 이동하는 카메라.
  final MapCamera camera;

  /// 번호 마커로 그릴 핀(원래 순서). 경로선은 번호가 연속된 핀끼리만 잇는다.
  final List<MapPin> pins;
  final SearchedMarker? searchedMarker;

  /// 지도의 한 지점을 길게 눌렀을 때 (위도, 경도).
  final void Function(double lat, double lng)? onLongPressMap;

  /// 지도의 빈 곳을 탭했을 때 (위도, 경도).
  final void Function(double lat, double lng)? onTapMap;

  /// 바로 앞 일차의 마지막 장소. 점선 테두리 "어제" 마커로 그리고 오늘 첫 핀과 옅은 선으로 잇는다.
  final MapPin? previousDayPin;

  /// 장소 마커(어제 핀 포함)를 눌렀을 때.
  final ValueChanged<MapPin>? onTapPin;

  @override
  Widget build(BuildContext context) {
    if (isKorea) {
      return MapKakaoHook(
        camera: camera,
        pins: pins,
        searchedMarker: searchedMarker,
        onLongPressMap: onLongPressMap,
        onTapMap: onTapMap,
        previousDayPin: previousDayPin,
        onTapPin: onTapPin,
      );
    }

    return MapGoogleHook(
      camera: camera,
      pins: pins,
      searchedMarker: searchedMarker,
      onLongPressMap: onLongPressMap,
      onTapMap: onTapMap,
      previousDayPin: previousDayPin,
      onTapPin: onTapPin,
    );
  }
}
