import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart' as kakao;

import 'package:pj_trip/components/ui/marker_icon.dart';
import 'package:pj_trip/components/ui/place_category_badge.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/domain/map_pin.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/domain/map_view_model.dart';
import 'package:pj_trip/utils/safe_log.dart';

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
    this.onMapError,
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
  final VoidCallback? onMapError;

  @override
  Widget build(BuildContext context) {
    final mapController = useState<kakao.KakaoMapController?>(null);
    // 지금 지도에 그려져 있는 것들. 다시 그릴 때 먼저 지운다.
    final drawnPois = useMemoized(() => <kakao.Poi>[], [mapController.value]);
    final drawnRoutes = useMemoized(() => <kakao.Polyline>[], [
      mapController.value,
    ]);
    final previousDayBadge = AppLocalizations.of(context).previousDayBadge;
    // 비동기 그리기가 겹치지 않도록 앞선 작업 뒤에 이어 붙인다.
    final drawQueue = useRef<Future<void>>(Future.value());
    // 마커는 그릴 때 콜백을 붙이므로, 다시 그리지 않아도 최신 콜백을 부르도록 참조로 둔다.
    final latestOnTapPin = useRef(onTapPin);
    latestOnTapPin.value = onTapPin;

    Future<void> addPinPoi(
      kakao.KakaoMapController controller,
      MapPin pin,
      bool Function() isCurrent,
    ) async {
      final look = categoryLookFor(
        pin.category,
        showsPinIcon: pin.showsPinIcon,
      );
      final previousDayOrder = pin.previousDayOrder;
      final icon = await kakao.KImage.fromWidget(
        previousDayOrder == null
            ? MarkerIcon(number: pin.order, look: look)
            : MarkerIcon.previousDay(label: previousDayBadge, look: look),
        _placeMarkerSize,
        context: context,
      );
      if (!isCurrent()) return;
      drawnPois.add(
        await controller.labelLayer.addPoi(
          kakao.LatLng(pin.point.lat, pin.point.lng),
          style: kakao.PoiStyle(icon: icon, anchor: _placeMarkerAnchor),
          // rank가 높을수록 위에 그려진다. 어제 핀은 오늘 핀 아래에 깐다.
          rank: pin.isPreviousDay ? _previousDayPinRank : _todayPinRank,
          onClick: () {
            if (isCurrent()) latestOnTapPin.value?.call(pin);
          },
        ),
      );
    }

    Future<void> clearOverlays<T>(
      List<T> overlays,
      Future<void> Function(T) remove,
      bool Function() isCurrent,
    ) async {
      for (var index = overlays.length - 1; index >= 0; index--) {
        if (!isCurrent()) return;
        try {
          await remove(overlays[index]);
          overlays.removeAt(index);
        } catch (error) {
          // 실패한 항목은 다음 갱신에서 다시 지우고, 현재 일차는 계속 그린다.
          logErrorSafely('Failed to remove a Kakao map overlay', error);
        }
      }
    }

    /// 이전 일차의 마커가 남지 않도록 매번 전부 지우고 다시 그린다.
    Future<void> redrawOverlays(
      kakao.KakaoMapController controller,
      bool Function() isCurrent,
    ) async {
      if (!isCurrent()) return;
      try {
        await clearOverlays(
          drawnPois,
          controller.labelLayer.removePoi,
          isCurrent,
        );
        await clearOverlays(
          drawnRoutes,
          controller.shapeLayer.removePolylineShape,
          isCurrent,
        );

        // 어제 핀을 먼저 그려 오늘 핀 아래에 깔리게 한다.
        for (final pin in [?previousDayPin, ...pins]) {
          if (!isCurrent()) return;
          await addPinPoi(controller, pin, isCurrent);
        }

        if (!isCurrent()) return;
        final bridge = previousDayBridgeOf(pins, previousDayPin);
        if (bridge != null) {
          drawnRoutes.add(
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
          if (!isCurrent()) return;
          drawnRoutes.add(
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
        if (marker != null && isCurrent() && context.mounted) {
          final pinIcon = await kakao.KImage.fromWidget(
            const Icon(
              CupertinoIcons.location_solid,
              color: AppPalette.coral,
              size: 36,
            ),
            _searchedMarkerSize,
            context: context,
          );
          if (!isCurrent()) return;
          drawnPois.add(
            await controller.labelLayer.addPoi(
              kakao.LatLng(marker.lat, marker.lng),
              style: kakao.PoiStyle(icon: pinIcon, anchor: _bottomAnchor),
            ),
          );
        }
      } catch (error) {
        logErrorSafely('Failed to draw Kakao map overlays', error);
      }
    }

    useEffect(
      () {
        final controller = mapController.value;
        if (controller == null) return null;
        // 이전 일차나 덜 불러온 핀 목록이 대기 중이면 최신 작업만 그린다.
        var cancelled = false;
        bool isCurrent() => !cancelled && context.mounted;
        drawQueue.value = drawQueue.value.then(
          (_) => redrawOverlays(controller, isCurrent),
        );
        return () => cancelled = true;
      },
      [
        mapController.value,
        pinsDrawKey(pins, previousDayPin: previousDayPin),
        previousDayBadge,
        searchedMarker,
      ],
    );

    Future<void> updateCamera() async {
      try {
        await mapController.value?.moveCamera(
          kakao.CameraUpdate.newCenterPosition(
            kakao.LatLng(camera.lat, camera.lng),
            zoomLevel: camera.zoom.round(),
          ),
          animation: const kakao.CameraAnimation(_cameraAnimationMillis),
        );
      } catch (error) {
        logErrorSafely('Failed to move the Kakao map camera', error);
      }
    }

    useEffect(() {
      updateCamera();
      return null;
    }, [mapController.value, camera]);

    return kakao.KakaoMap(
      option: kakao.KakaoMapOption(
        position: kakao.LatLng(camera.lat, camera.lng),
        zoomLevel: camera.zoom.round(),
      ),
      onMapReady: (controller) {
        if (context.mounted) mapController.value = controller;
      },
      onMapError: (error) {
        logErrorSafely('Kakao map error', error);
        if (context.mounted) onMapError?.call();
      },
      onTerrainLongClick: (point, position) =>
          onLongPressMap?.call(position.latitude, position.longitude),
      onTerrainClick: onTapMap == null
          ? null
          : (point, position) =>
                onTapMap?.call(position.latitude, position.longitude),
    );
  }
}
