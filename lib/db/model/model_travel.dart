import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/geo_bounds.dart';
import 'package:pj_trip/utils/date_key.dart';
import 'package:pj_trip/utils/geo.dart' as geo;

class ModelTravel {
  const ModelTravel({
    required this.id,
    required this.travelName,
    required this.placeName,
    required this.lat,
    required this.lng,
    this.bounds,
    this.startDate,
    this.trips = const [],
  });

  final int id;
  final String travelName;

  /// 여행지(도시·국가) 이름.
  final String placeName;
  final double lat;
  final double lng;
  final GeoBounds? bounds;

  /// 여행 시작일. 정하지 않았으면 null.
  final DateTime? startDate;
  final List<ModelTrip> trips;

  bool get isInKorea => geo.isInKorea(lat, lng);

  /// [tripOrder]일차의 날짜. 시작일이 없으면 null.
  DateTime? dateOfTrip(int tripOrder) {
    final start = startDate;
    if (start == null) return null;
    return DateTime(start.year, start.month, start.day + tripOrder - 1);
  }

  factory ModelTravel.fromMap(
    Map<String, dynamic> map, {
    List<ModelTrip> trips = const [],
  }) {
    final lowLatitude = map['boundsLowLatitude'] as num?;
    final lowLongitude = map['boundsLowLongitude'] as num?;
    final highLatitude = map['boundsHighLatitude'] as num?;
    final highLongitude = map['boundsHighLongitude'] as num?;
    final hasBounds =
        lowLatitude != null &&
        lowLongitude != null &&
        highLatitude != null &&
        highLongitude != null;

    return ModelTravel(
      id: map['id'] as int,
      travelName: map['travelName'] as String? ?? '',
      placeName: map['placeName'] as String? ?? '',
      lat: (map['lat'] as num).toDouble(),
      lng: (map['lng'] as num).toDouble(),
      bounds: hasBounds
          ? GeoBounds(
              lowLatitude: lowLatitude.toDouble(),
              lowLongitude: lowLongitude.toDouble(),
              highLatitude: highLatitude.toDouble(),
              highLongitude: highLongitude.toDouble(),
            )
          : null,
      startDate: parseDateKey(map['startDate'] as String?),
      trips: trips,
    );
  }

  ModelTravel copyWith({List<ModelTrip>? trips}) {
    return ModelTravel(
      id: id,
      travelName: travelName,
      placeName: placeName,
      lat: lat,
      lng: lng,
      bounds: bounds,
      startDate: startDate,
      trips: trips ?? this.trips,
    );
  }

  Map<String, dynamic> toBackupJson() => {
    'travelName': travelName,
    'placeName': placeName,
    'lat': lat,
    'lng': lng,
    'bounds': bounds?.toJson(),
    'startDate': toDateKey(startDate),
    'trips': trips.map((trip) => trip.toBackupJson()).toList(),
  };
}
