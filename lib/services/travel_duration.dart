import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pj_trip/config/app_config.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/trip_pace.dart';
import 'package:pj_trip/utils/geo.dart';

class DurationLookupFailed implements Exception {
  const DurationLookupFailed({this.limited = false});
  final bool limited;
}

/// API를 호출할 수 있는 경우만 버튼을 표시한다. 응답은 시간표 검토 화면 안에서만
/// 사용하며, 위치 해석 결과를 제3자 서비스로 전달하거나 경로 자체를 저장하지 않는다.
class TravelDuration {
  TravelDuration({
    http.Client? client,
    this.kakaoKey = AppConfig.kakaoMobilityKey,
    this.googleKey = AppConfig.googleRoutesKey,
  }) : _client = client ?? http.Client();
  final http.Client _client;
  final String kakaoKey;
  final String googleKey;

  void close() => _client.close();

  bool supports(
    ModelPlace from,
    ModelPlace to,
    TravelMode mode, {
    required bool domestic,
  }) {
    bool supported(ModelPlace place) {
      final pin = place.pin;
      if (place.provider == PlaceProvider.pin && pin != null) {
        return GeoPoint.isValid(pin.lat, pin.lng) &&
            isInKorea(pin.lat, pin.lng) == domestic;
      }
      return !domestic &&
          place.provider == PlaceProvider.google &&
          (place.providerPlaceId ?? '').isNotEmpty;
    }

    return supported(from) &&
        supported(to) &&
        (domestic
            ? mode == TravelMode.drive && kakaoKey.trim().isNotEmpty
            : googleKey.trim().isNotEmpty);
  }

  static String _pair(GeoPoint pin) => '${pin.lng},${pin.lat}';
  static Map<String, Object> _waypoint(ModelPlace p) =>
      p.provider == PlaceProvider.google
      ? {'placeId': p.providerPlaceId!}
      : {
          'location': {
            'latLng': {'latitude': p.pin!.lat, 'longitude': p.pin!.lng},
          },
        };

  Future<TravelLeg> lookup(
    ModelPlace from,
    ModelPlace to,
    TravelMode mode, {
    required bool domestic,
  }) async {
    if (!supports(from, to, mode, domestic: domestic)) {
      throw const DurationLookupFailed();
    }
    final request = domestic
        ? http.Request(
            'GET',
            Uri.https('apis-navi.kakaomobility.com', '/v1/directions', {
              'origin': _pair(from.pin!),
              'destination': _pair(to.pin!),
              'summary': 'true',
            }),
          )
        : http.Request(
            'POST',
            Uri.https('routes.googleapis.com', '/directions/v2:computeRoutes'),
          );
    request.followRedirects = false;
    request.headers['Content-Type'] = 'application/json';
    if (domestic) {
      request.headers['Authorization'] = 'KakaoAK $kakaoKey';
    } else {
      request.headers['X-Goog-Api-Key'] = googleKey;
      request.headers['X-Goog-FieldMask'] = 'routes.duration';
      request.body = jsonEncode({
        'origin': _waypoint(from),
        'destination': _waypoint(to),
        'travelMode': mode.name.toUpperCase(),
        if (mode == TravelMode.drive) 'routingPreference': 'TRAFFIC_AWARE',
      });
    }
    try {
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw DurationLookupFailed(limited: response.statusCode == 429);
      }
      final body = jsonDecode(utf8.decode(response.bodyBytes)) as Map;
      final route = (body['routes'] as List).first as Map;
      double? seconds;
      if (domestic) {
        if (route['result_code'] != 0) throw const DurationLookupFailed();
        seconds = ((route['summary'] as Map)['duration'] as num).toDouble();
      } else {
        final value = route['duration'];
        if (value is String && value.endsWith('s')) {
          seconds = double.tryParse(value.substring(0, value.length - 1));
        }
      }
      if (seconds == null ||
          !seconds.isFinite ||
          seconds <= 0 ||
          seconds > 1439 * 60) {
        throw const DurationLookupFailed();
      }
      return TravelLeg(
        mode,
        (seconds / 60).ceil(),
        domestic ? DurationSource.kakao : DurationSource.google,
      );
    } on DurationLookupFailed {
      rethrow;
    } catch (_) {
      throw const DurationLookupFailed();
    }
  }
}
