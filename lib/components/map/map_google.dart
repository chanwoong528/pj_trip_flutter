import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google_maps;
import 'package:widget_to_marker/widget_to_marker.dart';

import 'package:pj_trip/components/ui/marker_icon.dart';
import 'package:pj_trip/components/ui/place_category_badge.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/domain/map_pin.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/domain/map_view_model.dart';
import 'package:pj_trip/utils/safe_log.dart';

const String _searchedMarkerId = 'searched_marker';
const String _routePolylineId = 'route';
const int _routePolylineWidth = 3;

/// 선택 일차 경로선: ink 점선(6, 6).
const double _routeDashLength = 6;
final List<google_maps.PatternItem> _routePattern = [
  google_maps.PatternItem.dash(_routeDashLength),
  google_maps.PatternItem.gap(_routeDashLength),
];

/// 앞 일차 마지막 장소 → 오늘 첫 장소: 오늘 경로선보다 얇고 옅은 점선(2, 8).
const String _bridgePolylineId = 'previous_day_bridge';
const int _bridgePolylineWidth = 2;
const double _bridgeLineOpacity = 0.3;
const double _bridgeDotLength = 2;
const double _bridgeGapLength = 8;
final List<google_maps.PatternItem> _bridgePattern = [
  google_maps.PatternItem.dash(_bridgeDotLength),
  google_maps.PatternItem.gap(_bridgeGapLength),
];

class MapGoogleHook extends HookWidget {
  const MapGoogleHook({
    super.key,
    required this.camera,
    this.pins = const [],
    this.searchedMarker,
    this.onLongPressMap,
    this.onTapMap,
    this.previousDayPin,
    this.onTapPin,
  });

  final MapCamera camera;
  final List<MapPin> pins;
  final SearchedMarker? searchedMarker;
  final void Function(double lat, double lng)? onLongPressMap;
  final void Function(double lat, double lng)? onTapMap;

  /// 바로 앞 일차의 마지막 장소. 점선 테두리 "어제" 마커로 그리고 오늘 첫 핀과 옅은 점선으로 잇는다.
  final MapPin? previousDayPin;

  /// 장소 마커(어제 핀 포함)를 눌렀을 때. 기본 InfoWindow 대신 화면이 시트를 띄운다.
  final ValueChanged<MapPin>? onTapPin;

  @override
  Widget build(BuildContext context) {
    final mapController = useState<google_maps.GoogleMapController?>(null);
    final placeMarkers = useState<Set<google_maps.Marker>>({});
    // 비동기 아이콘 생성이 겹쳤을 때 마지막 요청만 반영하기 위한 번호.
    final drawGeneration = useRef(0);
    // 마커는 만들 때 콜백을 붙이므로, 다시 만들지 않아도 최신 콜백을 부르도록 참조로 둔다.
    final latestOnTapPin = useRef(onTapPin);
    latestOnTapPin.value = onTapPin;

    // build에서 꺼내 둔다. useEffect 첫 실행(initHook) 안에서는 InheritedWidget을 읽을 수 없고,
    // 아이콘을 만드는 await 사이에 context를 쓰지 않기 위해서이기도 하다.
    final previousDayBadge = AppLocalizations.of(context).previousDayBadge;

    Future<void> rebuildPlaceMarkers() async {
      final generation = ++drawGeneration.value;
      final markers = <google_maps.Marker>{};

      try {
        for (final pin in [?previousDayPin, ...pins]) {
          if (!context.mounted || generation != drawGeneration.value) return;
          final look = categoryLookFor(
            pin.category,
            showsPinIcon: pin.showsPinIcon,
          );
          final previousDayOrder = pin.previousDayOrder;
          final markerIcon = previousDayOrder == null
              ? MarkerIcon(number: pin.order, look: look)
              : MarkerIcon.previousDay(label: previousDayBadge, look: look);
          markers.add(
            google_maps.Marker(
              // 같은 장소가 앞 일차 핀과 겹치지 않도록 id를 나눈다.
              markerId: google_maps.MarkerId(
                pin.isPreviousDay
                    ? 'previous_day_place_${pin.id}'
                    : 'trip_place_${pin.id}',
              ),
              position: google_maps.LatLng(pin.point.lat, pin.point.lng),
              icon: await markerIcon.toBitmapDescriptor(),
              // 원형 마커의 중심이 좌표에 오도록 한다(기본값은 아래 끝).
              anchor: const Offset(MarkerIcon.anchorX, MarkerIcon.anchorY),
              // 어제 핀은 오늘 핀 아래에 깔리게 한다.
              zIndexInt: pin.isPreviousDay ? 0 : 1,
              // 기본 동작(InfoWindow·카메라 이동) 대신 화면의 빠른 동작 시트를 쓴다.
              consumeTapEvents: true,
              onTap: () => latestOnTapPin.value?.call(pin),
            ),
          );
        }
      } catch (error) {
        logErrorSafely('Failed to build Google map markers', error);
      }

      final isLatestRequest = generation == drawGeneration.value;
      if (!isLatestRequest || !context.mounted) return;
      placeMarkers.value = markers;
    }

    useEffect(() {
      rebuildPlaceMarkers();
      return null;
    }, [pinsDrawKey(pins, previousDayPin: previousDayPin), previousDayBadge]);

    Future<void> updateCamera() async {
      try {
        await mapController.value?.animateCamera(
          google_maps.CameraUpdate.newCameraPosition(
            google_maps.CameraPosition(
              target: google_maps.LatLng(camera.lat, camera.lng),
              zoom: camera.zoom,
            ),
          ),
        );
      } catch (error) {
        logErrorSafely('Failed to move the Google map camera', error);
      }
    }

    useEffect(() {
      updateCamera();
      return null;
    }, [mapController.value, camera]);

    final marker = searchedMarker;
    final allMarkers = {
      ...placeMarkers.value,
      if (marker != null)
        google_maps.Marker(
          markerId: const google_maps.MarkerId(_searchedMarkerId),
          position: google_maps.LatLng(marker.lat, marker.lng),
          infoWindow: google_maps.InfoWindow(title: marker.title),
        ),
    };

    // 좌표가 연속된 구간만 잇는다. 점이 하나뿐인 구간은 선이 없다.
    final polylines = {
      for (final (index, segment) in routeSegmentsOf(pins).indexed)
        google_maps.Polyline(
          polylineId: google_maps.PolylineId('${_routePolylineId}_$index'),
          color: AppPalette.ink,
          width: _routePolylineWidth,
          patterns: _routePattern,
          points: [
            for (final pin in segment)
              google_maps.LatLng(pin.point.lat, pin.point.lng),
          ],
        ),
      if (previousDayBridgeOf(pins, previousDayPin) case final bridge?)
        google_maps.Polyline(
          polylineId: const google_maps.PolylineId(_bridgePolylineId),
          color: AppPalette.ink.withValues(alpha: _bridgeLineOpacity),
          width: _bridgePolylineWidth,
          patterns: _bridgePattern,
          points: [
            for (final point in bridge)
              google_maps.LatLng(point.lat, point.lng),
          ],
        ),
    };

    return google_maps.GoogleMap(
      mapType: google_maps.MapType.normal,
      initialCameraPosition: google_maps.CameraPosition(
        target: google_maps.LatLng(camera.lat, camera.lng),
        zoom: camera.zoom,
      ),
      markers: allMarkers,
      polylines: polylines,
      onMapCreated: (controller) {
        if (context.mounted) mapController.value = controller;
      },
      onLongPress: (latLng) =>
          onLongPressMap?.call(latLng.latitude, latLng.longitude),
      onTap: (latLng) => onTapMap?.call(latLng.latitude, latLng.longitude),
      myLocationButtonEnabled: false,
    );
  }
}
