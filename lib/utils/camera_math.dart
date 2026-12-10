import 'dart:math';

import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/map_view_model.dart';

/// 도시 전체가 보이는 정도의 줌.
const double cityZoom = 11;

/// 장소 하나를 가까이 보는 줌.
const double placeZoom = 15;

const double _minFitZoom = 8;
const double _maxFitZoom = 15;

// 줌 0에서 경도 360도가 256px 타일 하나에 들어간다는 웹 메르카토르 기준의 근사식.
const double _degreesAtZoomZero = 256;

/// 점들이 모두 화면에 들어오는 카메라. 점이 없으면 null.
MapCamera? fitCameraToPoints(List<GeoPoint> points) {
  if (points.isEmpty) return null;

  final latitudes = points.map((point) => point.lat);
  final longitudes = points.map((point) => point.lng);
  final minLat = latitudes.reduce(min);
  final maxLat = latitudes.reduce(max);
  final minLng = longitudes.reduce(min);
  final maxLng = longitudes.reduce(max);

  final widestSpanDegrees = max(maxLat - minLat, maxLng - minLng);
  final zoom = widestSpanDegrees == 0
      ? _maxFitZoom
      : (log(_degreesAtZoomZero / widestSpanDegrees) / ln2 - 1).clamp(
          _minFitZoom,
          _maxFitZoom,
        );

  return MapCamera(
    lat: (minLat + maxLat) / 2,
    lng: (minLng + maxLng) / 2,
    zoom: zoom,
  );
}
