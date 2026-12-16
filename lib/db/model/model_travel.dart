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
    this.modifiedAt,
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

  /// 마지막으로 일정을 편집한 시각. 기록이 없는 이전 여행은 null이다.
  final DateTime? modifiedAt;
  final List<ModelTrip> trips;

  bool get isInKorea => geo.isInKorea(lat, lng);

  /// [tripOrder]일차의 날짜. 시작일이 없으면 null.
  DateTime? dateOfTrip(int tripOrder) {
    final start = startDate;
    if (start == null) return null;
    return DateTime(start.year, start.month, start.day + tripOrder - 1);
  }

  /// 시작일로부터 지난 달력 일수. 시작 전에는 음수, 당일에는 0이다.
  int? daysSinceStart(DateTime date) {
    final start = startDate;
    if (start == null) return null;
    // 서머타임이 바뀌는 날에도 달력 날짜 사이의 일수를 센다.
    final startDay = DateTime.utc(start.year, start.month, start.day);
    final day = DateTime.utc(date.year, date.month, date.day);
    return day.difference(startDay).inDays;
  }

  /// 해당 날짜가 일정에 들어 있으면 그 일차의 탭 인덱스를 돌려준다.
  int? dayIndexOn(DateTime date) {
    final index = daysSinceStart(date);
    return index != null && index >= 0 && index < trips.length ? index : null;
  }

  factory ModelTravel.fromMap(
    Map<String, dynamic> map, {
    List<ModelTrip> trips = const [],
  }) {
    final modifiedAtSeconds = map['modifiedAtSeconds'] as int?;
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
      modifiedAt: modifiedAtSeconds == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              modifiedAtSeconds * Duration.millisecondsPerSecond,
            ),
      trips: trips,
    );
  }

  ModelTravel copyWith({List<ModelTrip>? trips, DateTime? modifiedAt}) {
    return ModelTravel(
      id: id,
      travelName: travelName,
      placeName: placeName,
      lat: lat,
      lng: lng,
      bounds: bounds,
      startDate: startDate,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      trips: trips ?? this.trips,
    );
  }

  /// 공유창에 새 시각과 고정을 반영한다. 고정만 바꾸면 공유 일정의 수정 시각을 유지한다.
  ModelTravel withDayTimes(
    int tripId,
    Map<int, String?> changes, {
    Map<int, bool> locks = const {},
    Set<int>? estimates,
  }) => copyWith(
    modifiedAt: changes.isEmpty ? modifiedAt : DateTime.now(),
    trips: [
      for (final trip in trips)
        if (trip.id == tripId)
          trip.withVisitTimes(changes, locks: locks, estimates: estimates)
        else
          trip,
    ],
  );

  Map<String, dynamic> toBackupJson() => {
    'travelName': travelName,
    'placeName': placeName,
    'lat': lat,
    'lng': lng,
    'bounds': bounds?.toJson(),
    'startDate': toDateKey(startDate),
    if (modifiedAt != null)
      'modifiedAtSeconds':
          modifiedAt!.millisecondsSinceEpoch ~/ Duration.millisecondsPerSecond,
    'trips': trips.map((trip) => trip.toBackupJson()).toList(),
  };
}
