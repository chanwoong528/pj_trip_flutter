import 'package:pj_trip/domain/geo_point.dart';

class GeoBounds {
  const GeoBounds({
    required this.lowLatitude,
    required this.lowLongitude,
    required this.highLatitude,
    required this.highLongitude,
  });

  final double lowLatitude;
  final double lowLongitude;
  final double highLatitude;
  final double highLongitude;

  /// 날짜 변경선을 가로지를 때는 서쪽 경도가 더 클 수 있다.
  bool get isValid =>
      GeoPoint.isValid(lowLatitude, lowLongitude) &&
      GeoPoint.isValid(highLatitude, highLongitude) &&
      lowLatitude <= highLatitude;

  Map<String, dynamic> toJson() => {
    'lowLatitude': lowLatitude,
    'lowLongitude': lowLongitude,
    'highLatitude': highLatitude,
    'highLongitude': highLongitude,
  };

  static GeoBounds? fromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    return GeoBounds(
      lowLatitude: (json['lowLatitude'] as num).toDouble(),
      lowLongitude: (json['lowLongitude'] as num).toDouble(),
      highLatitude: (json['highLatitude'] as num).toDouble(),
      highLongitude: (json['highLongitude'] as num).toDouble(),
    );
  }
}
