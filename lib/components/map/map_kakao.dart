import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart' as kakao;

import 'package:pj_trip/components/ui/marker_icon.dart';
import 'package:pj_trip/components/ui/place_category_badge.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/domain/map_pin.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/domain/map_view_model.dart';

const Size _placeMarkerSize = Size(MarkerIcon.size, MarkerIcon.size);
const Size _searchedMarkerSize = Size(36, 36);

/// 선택 일차 경로선 굵기. 카카오 Polyline은 점선을 지원하지 않아 ink 실선으로 그린다.
// 카카오 iOS SDK는 선 두께를 UInt로 받는다. 소수(2.5 등)를 넘기면 네이티브에서 크래시가 난다.
const double _routeLineWidth = 3;

/// 앞 일차 마지막 장소 → 오늘 첫 장소 선. 오늘 경로선보다 얇고 반투명하다(점선 미지원). 정수만.
const double _bridgeLineWidth = 2;
const double _bridgeLineOpacity = 0.3;
const int _cameraAnimationMillis = 300;

// 번호 마커는 원의 중심이, 핀 마커는 아래 끝이 좌표에 오도록 한다.
const kakao.KPoint _placeMarkerAnchor = kakao.KPoint(
  MarkerIcon.anchorX,
  MarkerIcon.anchorY,
);
// 마커가 겹칠 때 그리는 순서. 높을수록 위.
const int _previousDayPinRank = 0;
const int _todayPinRank = 1;

const kakao.KPoint _bottomAnchor = kakao.KPoint(0.5, 1.0);

class MapKakaoHook extends HookWidget {
  const MapKakaoHook({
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

  /// 바로 앞 일차의 마지막 장소. 점선 테두리 "어제" 마커로 그리고 오늘 첫 핀과 옅은 선으로 잇는다.
  final MapPin? previousDayPin;

  /// 장소 마커(어제 핀 포함)를 눌렀을 때.
  final ValueChanged<MapPin>? onTapPin;

  @override
  Widget build(BuildContext context) {
    final mapController = useState<kakao.KakaoMapController?>(null);
    // 지금 지도에 그려져 있는 것들. 다시 그릴 때 먼저 지운다.
    final drawnPois = useRef(<kakao.Poi>[]);
    final drawnRoutes = useRef(<kakao.Polyline>[]);
    // 비동기 그리기가 겹치지 않도록 앞선 작업 뒤에 이어 붙인다.
    final drawQueue = useRef<Future<void>>(Future.value());
    // 마커는 그릴 때 콜백을 붙이므로, 다시 그리지 않아도 최신 콜백을 부르도록 참조로 둔다.
    final latestOnTapPin = useRef(onTapPin);
    latestOnTapPin.value = onTapPin;

    Future<void> addPinPoi(
      kakao.KakaoMapController controller,
      MapPin pin,
    ) async {
      final look = categoryLookFor(
        pin.category,
        showsPinIcon: pin.showsPinIcon,
      );
      final previousDayOrder = pin.previousDayOrder;
      final icon = await kakao.KImage.fromWidget(
        previousDayOrder == null
            ? MarkerIcon(number: pin.order, look: look)
            : MarkerIcon.previousDay(
                label: AppLocalizations.of(context).previousDayBadge,
                look: look,
              ),
        _placeMarkerSize,
        context: context,
      );
      drawnPois.value.add(
        await controller.labelLayer.addPoi(
          kakao.LatLng(pin.point.lat, pin.point.lng),
          style: kakao.PoiStyle(icon: icon, anchor: _placeMarkerAnchor),
          // rank가 높을수록 위에 그려진다. 어제 핀은 오늘 핀 아래에 깐다.
          rank: pin.isPreviousDay ? _previousDayPinRank : _todayPinRank,
          onClick: () => latestOnTapPin.value?.call(pin),
        ),
      );
    }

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

        // 어제 핀을 먼저 그려 오늘 핀 아래에 깔리게 한다.
        for (final pin in [?previousDayPin, ...pins]) {
          if (!context.mounted) return;
          await addPinPoi(controller, pin);
        }

        final bridge = previousDayBridgeOf(pins, previousDayPin);
        if (bridge != null) {
          drawnRoutes.value.add(
            await controller.shapeLayer.addPolylineShape(
              kakao.MapPoint([
                for (final point in bridge) kakao.LatLng(point.lat, point.lng),
              ]),
              kakao.PolylineStyle(
                AppPalette.ink.withValues(alpha: _bridgeLineOpacity),
                _bridgeLineWidth,
              ),
              kakao.PolylineCap.round,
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
              kakao.PolylineStyle(AppPalette.ink, _routeLineWidth),
              kakao.PolylineCap.round,
            ),
          );
        }

        final marker = searchedMarker;
        if (marker != null && context.mounted) {
          final pinIcon = await kakao.KImage.fromWidget(
            const Icon(
              CupertinoIcons.location_solid,
              color: AppPalette.coral,
              size: 36,
            ),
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

    useEffect(
      () {
        final controller = mapController.value;
        if (controller != null) {
          drawQueue.value = drawQueue.value.then(
            (_) => redrawOverlays(controller),
          );
        }
        return null;
      },
      [
        mapController.value,
        pinsDrawKey(pins, previousDayPin: previousDayPin),
        searchedMarker,
      ],
    );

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
