import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart' as kakao;

import 'package:pj_trip/components/ui/marker_icon.dart';
import 'package:pj_trip/domain/map_pin.dart';
import 'package:pj_trip/domain/map_view_model.dart';

const Size _placeMarkerSize = Size(MarkerIcon.size, MarkerIcon.size);
const Size _searchedMarkerSize = Size(36, 36);
const double _routeLineWidth = 5;
const int _cameraAnimationMillis = 300;

// 번호 마커는 원의 중심이, 핀 마커는 아래 끝이 좌표에 오도록 한다.
const kakao.KPoint _centerAnchor = kakao.KPoint(0.5, 0.5);
const kakao.KPoint _bottomAnchor = kakao.KPoint(0.5, 1.0);

class MapKakaoHook extends HookWidget {
  const MapKakaoHook({
    super.key,
    required this.camera,
    this.pins = const [],
    this.searchedMarker,
    this.onLongPressMap,
    this.onTapMap,
  });

  final MapCamera camera;
  final List<MapPin> pins;
  final SearchedMarker? searchedMarker;
  final void Function(double lat, double lng)? onLongPressMap;
  final void Function(double lat, double lng)? onTapMap;

  @override
  Widget build(BuildContext context) {
    final mapController = useState<kakao.KakaoMapController?>(null);
    // 지금 지도에 그려져 있는 것들. 다시 그릴 때 먼저 지운다.
    final drawnPois = useRef(<kakao.Poi>[]);
    final drawnRoutes = useRef(<kakao.Polyline>[]);
    // 비동기 그리기가 겹치지 않도록 앞선 작업 뒤에 이어 붙인다.
    final drawQueue = useRef<Future<void>>(Future.value());

    Future<void> clearOverlays(kakao.KakaoMapController controller) async {
      for (final poi in drawnPois.value) {
        await controller.labelLayer.removePoi(poi);
      }
      drawnPois.value = [];

      for (final route in drawnRoutes.value) {
        await controller.shapeLayer.removePolylineShape(route);
      }
      drawnRoutes.value = [];
    }

    /// 이전 일차의 마커가 남지 않도록 매번 전부 지우고 다시 그린다.
    Future<void> redrawOverlays(kakao.KakaoMapController controller) async {
      try {
        await clearOverlays(controller);

        for (final pin in pins) {
          if (!context.mounted) return;
          final icon = await kakao.KImage.fromWidget(
            MarkerIcon(number: pin.order),
            _placeMarkerSize,
            context: context,
          );
          drawnPois.value.add(
            await controller.labelLayer.addPoi(
              kakao.LatLng(pin.point.lat, pin.point.lng),
              style: kakao.PoiStyle(icon: icon, anchor: _centerAnchor),
            ),
          );
        }

        // 좌표가 연속된 구간만 잇는다. 점이 하나뿐인 구간은 선이 없다.
        for (final segment in routeSegmentsOf(pins)) {
          drawnRoutes.value.add(
            await controller.shapeLayer.addPolylineShape(
              kakao.MapPoint([
                for (final pin in segment)
                  kakao.LatLng(pin.point.lat, pin.point.lng),
              ]),
              kakao.PolylineStyle(Colors.blue, _routeLineWidth),
              kakao.PolylineCap.round,
            ),
          );
        }

        final marker = searchedMarker;
        if (marker != null && context.mounted) {
          final pinIcon = await kakao.KImage.fromWidget(
            const Icon(Icons.location_on, color: Colors.red, size: 36),
            _searchedMarkerSize,
            context: context,
          );
          drawnPois.value.add(
            await controller.labelLayer.addPoi(
              kakao.LatLng(marker.lat, marker.lng),
              style: kakao.PoiStyle(icon: pinIcon, anchor: _bottomAnchor),
            ),
          );
        }
      } catch (error) {
        debugPrint('Failed to draw Kakao map overlays: $error');
      }
    }

    useEffect(() {
      final controller = mapController.value;
      if (controller != null) {
        drawQueue.value = drawQueue.value.then(
          (_) => redrawOverlays(controller),
        );
      }
      return null;
    }, [mapController.value, pinsDrawKey(pins), searchedMarker]);

    useEffect(() {
      mapController.value?.moveCamera(
        kakao.CameraUpdate.newCenterPosition(
          kakao.LatLng(camera.lat, camera.lng),
          zoomLevel: camera.zoom.round(),
        ),
        animation: const kakao.CameraAnimation(_cameraAnimationMillis),
      );
      return null;
    }, [mapController.value, camera]);

    return kakao.KakaoMap(
      option: kakao.KakaoMapOption(
        position: kakao.LatLng(camera.lat, camera.lng),
        zoomLevel: camera.zoom.round(),
      ),
      onMapReady: (controller) => mapController.value = controller,
      onMapError: (error) => debugPrint('Kakao map error: $error'),
      onTerrainLongClick: (point, position) =>
          onLongPressMap?.call(position.latitude, position.longitude),
      onTerrainClick: onTapMap == null
          ? null
          : (point, position) =>
                onTapMap?.call(position.latitude, position.longitude),
    );
  }
}
