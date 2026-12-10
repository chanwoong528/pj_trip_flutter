import 'package:pj_trip/db/model/model_place.dart';

/// 여행의 하루(일차).
class ModelTrip {
  const ModelTrip({
    required this.id,
    required this.travelId,
    required this.tripName,
    required this.tripOrder,
    this.places = const [],
  });

  final int id;
  final int travelId;
  final String tripName;

  /// 1부터 시작하는 일차 번호.
  final int tripOrder;
  final List<ModelPlace> places;

  factory ModelTrip.fromMap(
    Map<String, dynamic> map, {
    List<ModelPlace> places = const [],
  }) {
    return ModelTrip(
      id: map['id'] as int,
      travelId: map['travelId'] as int,
      tripName: map['tripName'] as String? ?? '',
      tripOrder: (map['tripOrder'] as num?)?.toInt() ?? 1,
      places: places,
    );
  }

  ModelTrip copyWith({List<ModelPlace>? places}) {
    return ModelTrip(
      id: id,
      travelId: travelId,
      tripName: tripName,
      tripOrder: tripOrder,
      places: places ?? this.places,
    );
  }

  Map<String, dynamic> toBackupJson() => {
    'tripName': tripName,
    'tripOrder': tripOrder,
    'places': places.map((place) => place.toBackupJson()).toList(),
  };
}
