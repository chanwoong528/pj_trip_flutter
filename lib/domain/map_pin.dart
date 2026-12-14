import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_category.dart';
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

/// 지도에 그릴 마커 하나(분류 아이콘 + 순서 번호). 좌표가 없는 장소는 만들지 않는다.
class MapPin {
  const MapPin({
    required this.id,
    required this.order,
    required this.point,
    required this.title,
    this.category = PlaceCategory.etc,
    this.showsPinIcon = false,
    this.previousDayOrder,
  });

  /// 장소 행 id.
  final int id;

  /// 일차 안에서의 원래 번호(1부터). 앞 장소의 좌표가 없어도 번호는 당기지 않는다.
  final int order;
  final GeoPoint point;
  final String title;

  /// 목록과 같은 분류(사용자 분류 → 실시간 카카오 분류 → 기타).
  final PlaceCategory category;

  /// 분류를 고르지 않은 직접 핀은 분류 대신 핀 아이콘을 쓴다.
  final bool showsPinIcon;

  /// 바로 앞 일차의 마지막 장소를 "어제" 마커로 그릴 때 그 일차 번호. 오늘 장소면 null.
  final int? previousDayOrder;

  bool get isPreviousDay => previousDayOrder != null;

  MapPin _asPreviousDay(int dayOrder) {
    return MapPin(
      id: id,
      order: order,
      point: point,
      title: title,
      category: category,
      showsPinIcon: showsPinIcon,
      previousDayOrder: dayOrder,
    );
  }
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
          category: view.displayCategory,
          showsPinIcon: view.showsPinIcon,
        ),
  ];
}

/// 바로 앞 일차의 마지막 장소(어제 핀)와 그 장소의 [PlaceView].
typedef PreviousDayPin = ({MapPin pin, PlaceView view});

/// 바로 앞 일차에서 이 지도에 그릴 수 있는 마지막 장소를 고른다.
///
/// [viewsFromLast]는 그 일차의 장소를 **뒤에서부터** 준다. 필요한 만큼만 읽으므로,
/// 화면은 장소를 하나씩 해석(watch)하는 지연 목록을 넘겨 불필요한 조회를 줄일 수 있다.
/// - 그릴 수 있는 좌표가 있는 첫 장소를 고른다.
/// - 그보다 뒤 장소가 아직 찾는 중이면 null(나중에 더 뒤 장소로 바뀌어 튀지 않게 기다린다).
/// - 그릴 장소가 없으면 null(더 앞 일차는 찾지 않는다).
PreviousDayPin? previousDayLastPinOf(
  Iterable<PlaceView> viewsFromLast,
  String Function(int order) placeLabel, {
  required bool isKakaoMap,
  required int dayOrder,
}) {
  for (final view in viewsFromLast) {
    final pin = mapPinsOf(
      [view],
      placeLabel,
      isKakaoMap: isKakaoMap,
    ).firstOrNull;
    if (pin != null) return (pin: pin._asPreviousDay(dayOrder), view: view);
    if (view.status == PlaceStatus.loading) return null;
  }
  return null;
}

/// 일차 기본 카메라에 담을 점들.
/// 오늘 핀이 있으면 오늘 핀 + 어제 핀, 없으면 어제 핀 + 여행지 중심, 둘 다 없으면 빈 목록.
List<GeoPoint> tripCameraPointsOf(
  List<MapPin> pins, {
  MapPin? previousDayPin,
  required GeoPoint travelCenter,
}) {
  if (pins.isNotEmpty) {
    return [for (final pin in pins) pin.point, ?previousDayPin?.point];
  }
  if (previousDayPin == null) return [];
  return [previousDayPin.point, travelCenter];
}

/// 어제 핀에서 오늘 첫 핀까지 잇는 선의 두 점. 둘 중 하나라도 없으면 null.
List<GeoPoint>? previousDayBridgeOf(List<MapPin> pins, MapPin? previousDayPin) {
  final firstPin = pins.firstOrNull;
  if (firstPin == null || previousDayPin == null) return null;
  return [previousDayPin.point, firstPin.point];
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
/// 어제 핀([previousDayPin])도 넣어, 앞 일차 마지막 장소가 바뀌면 다시 그린다.
String pinsDrawKey(List<MapPin> pins, {MapPin? previousDayPin}) {
  return [...pins, ?previousDayPin]
      .map(
        (pin) =>
            '${pin.id}:${pin.order}:${pin.point.lat}:${pin.point.lng}:'
            '${pin.title}:${pin.category.dbValue}:${pin.showsPinIcon}:'
            '${pin.previousDayOrder}',
      )
      .join(',');
}
