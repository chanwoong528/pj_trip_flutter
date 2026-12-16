import 'package:geolocator/geolocator.dart';
import 'package:pj_trip/domain/geo_point.dart';

enum TripLocationError { disabled, denied, blocked, unavailable }

/// 여행 모드에서 사용자가 누를 때만 한 번 호출한다. 스트림·저장·외부 요청 없음.
Future<GeoPoint> locateOnce() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw TripLocationError.disabled;
    }
    var status = await Geolocator.checkPermission();
    if (status == LocationPermission.denied) {
      status = await Geolocator.requestPermission();
    }
    if (status == LocationPermission.deniedForever) {
      throw TripLocationError.blocked;
    }
    if (status != LocationPermission.whileInUse &&
        status != LocationPermission.always) {
      throw TripLocationError.denied;
    }
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 12),
      ),
    );
    if (!GeoPoint.isValid(p.latitude, p.longitude)) {
      throw TripLocationError.unavailable;
    }
    return GeoPoint(p.latitude, p.longitude);
  } on TripLocationError {
    rethrow;
  } catch (_) {
    throw TripLocationError.unavailable;
  }
}
