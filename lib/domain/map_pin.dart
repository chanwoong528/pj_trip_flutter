import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';

/// 이 지도에 그려도 되는 공급자인지.
///
/// 카카오 응답 좌표는 카카오 지도에만, 구글 좌표는 구글 지도에만 그린다(타사 지도에 넘기지 않는다).
/// 사용자 핀은 어느 지도에나 그릴 수 있다.
bool canDrawOnMap(PlaceProvider provider, {required bool isKakaoMap}) {
  return switch (provider) {
    PlaceProvider.pin => true,
    PlaceProvider.kakao => isKakaoMap,
    PlaceProvider.google => !isKakaoMap,
    PlaceProvider.unlinked => false,
  };
}

/// [view]를 이 지도에 그릴 때의 좌표. 공급자와 지도가 맞지 않거나 좌표가 없으면 null.
GeoPoint? drawablePointOf(PlaceView view, {required bool isKakaoMap}) {
  if (!canDrawOnMap(view.place.provider, isKakaoMap: isKakaoMap)) return null;
  return view.mapPoint;
}

/// 지도에 그릴 번호 마커 하나. 좌표가 없는 장소는 만들지 않는다.
class MapPin {
  const MapPin({
    required this.id,
    required this.order,
    required this.point,
    required this.title,
  });

  /// 장소 행 id.
  final int id;

  /// 일차 안에서의 원래 번호(1부터). 앞 장소의 좌표가 없어도 번호는 당기지 않는다.
  final int order;
  final GeoPoint point;
  final String title;
}

/// 이 지도에 그릴 수 있는 좌표가 있는 장소만 [MapPin]으로 바꾼다. 번호는 원래 순서를 따른다.
List<MapPin> mapPinsOf(
  List<PlaceView> views,
  String Function(int order) placeLabel, {
  required bool isKakaoMap,
}) {
  return [
    for (final view in views)
      if (drawablePointOf(view, isKakaoMap: isKakaoMap) case final point?)
        MapPin(
          id: view.place.id,
          order: view.order,
          point: point,
          title: view.displayTitle(placeLabel),
        ),
  ];
}

/// 경로선 구간. 번호가 연속된 핀끼리만 잇는다.
/// 예: 1, 2, (3 없음), 4, 5 → [1, 2], [4, 5]. 점이 하나뿐인 구간은 뺀다.
List<List<MapPin>> routeSegmentsOf(List<MapPin> pins) {
  final segments = <List<MapPin>>[];
  var current = <MapPin>[];
  for (final pin in pins) {
    final isConsecutive =
        current.isNotEmpty && current.last.order + 1 == pin.order;
    if (!isConsecutive && current.isNotEmpty) {
      segments.add(current);
      current = <MapPin>[];
    }
    current.add(pin);
  }
  if (current.isNotEmpty) segments.add(current);
  return segments.where((segment) => segment.length >= 2).toList();
}

/// 핀 목록이 "지도를 다시 그려야 할 만큼" 바뀌었는지 비교하기 위한 키.
String pinsDrawKey(List<MapPin> pins) {
  return pins
      .map(
        (pin) =>
            '${pin.id}:${pin.order}:${pin.point.lat}:${pin.point.lng}:${pin.title}',
      )
      .join(',');
}
