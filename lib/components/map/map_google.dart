import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google_maps;
import 'package:widget_to_marker/widget_to_marker.dart';

import 'package:pj_trip/components/ui/marker_icon.dart';
import 'package:pj_trip/domain/map_pin.dart';
import 'package:pj_trip/domain/map_view_model.dart';

const String _searchedMarkerId = 'searched_marker';
const String _routePolylineId = 'route';
const int _routePolylineWidth = 5;

class MapGoogleHook extends HookWidget {
  const MapGoogleHook({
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
    final mapController = useState<google_maps.GoogleMapController?>(null);
    final placeMarkers = useState<Set<google_maps.Marker>>({});
    // 비동기 아이콘 생성이 겹쳤을 때 마지막 요청만 반영하기 위한 번호.
    final drawGeneration = useRef(0);

    Future<void> rebuildPlaceMarkers() async {
      final generation = ++drawGeneration.value;
      final markers = <google_maps.Marker>{};

      try {
        for (final pin in pins) {
          markers.add(
            google_maps.Marker(
              markerId: google_maps.MarkerId('trip_place_${pin.id}'),
              position: google_maps.LatLng(pin.point.lat, pin.point.lng),
              icon: await MarkerIcon(number: pin.order).toBitmapDescriptor(),
              // 원형 마커의 중심이 좌표에 오도록 한다(기본값은 아래 끝).
              anchor: const Offset(0.5, 0.5),
              infoWindow: google_maps.InfoWindow(title: pin.title),
            ),
          );
        }
      } catch (error) {
        debugPrint('Failed to build Google map markers: $error');
      }

      final isLatestRequest = generation == drawGeneration.value;
      if (!isLatestRequest || !context.mounted) return;
      placeMarkers.value = markers;
    }

    useEffect(() {
      rebuildPlaceMarkers();
      return null;
    }, [pinsDrawKey(pins)]);

    useEffect(() {
      mapController.value?.animateCamera(
        google_maps.CameraUpdate.newCameraPosition(
          google_maps.CameraPosition(
            target: google_maps.LatLng(camera.lat, camera.lng),
            zoom: camera.zoom,
          ),
        ),
      );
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
          color: Colors.blue,
          width: _routePolylineWidth,
          points: [
            for (final pin in segment)
              google_maps.LatLng(pin.point.lat, pin.point.lng),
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
      onMapCreated: (controller) => mapController.value = controller,
      onLongPress: (latLng) =>
          onLongPressMap?.call(latLng.latitude, latLng.longitude),
      onTap: (latLng) => onTapMap?.call(latLng.latitude, latLng.longitude),
      myLocationButtonEnabled: false,
    );
  }
}
