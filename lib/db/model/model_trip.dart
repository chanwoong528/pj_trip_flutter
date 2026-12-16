import 'package:pj_trip/db/model/model_place.dart';

/// 여행의 하루(일차).
class ModelTrip {
  const ModelTrip({
    required this.id,
    required this.travelId,
    required this.tripName,
    required this.tripOrder,
    this.places = const [],
    this.journal = '',
    this.mood,
    this.coverPhotoId,
  });

  final int id;
  final int travelId;
  final String tripName;

  /// 1부터 시작하는 일차 번호.
  final int tripOrder;
  final List<ModelPlace> places;

  /// 일차별 개인 기록. 일정 공유 문구에는 넣지 않는다.
  final String journal;
  final String? mood;

  /// 이 일차의 확정 사진 중 직접 고른 표지. 기기 안에서만 유효하다.
  final String? coverPhotoId;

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
      journal: map['journal'] as String? ?? '',
      mood: map['mood'] as String?,
      coverPhotoId: map['coverPhotoId'] as String?,
    );
  }

  ModelTrip copyWith({List<ModelPlace>? places}) {
    return ModelTrip(
      id: id,
      travelId: travelId,
      tripName: tripName,
      tripOrder: tripOrder,
      places: places ?? this.places,
      journal: journal,
      mood: mood,
      coverPhotoId: coverPhotoId,
    );
  }

  ModelTrip withVisitTimes(
    Map<int, String?> times, {
    Map<int, bool> locks = const {},
  }) => copyWith(
    places: [
      for (final place in places)
        if (times.containsKey(place.id) || locks.containsKey(place.id))
          place.withVisitTime(
            times.containsKey(place.id) ? times[place.id] : place.visitTime,
            locked: locks[place.id],
          )
        else
          place,
    ],
  );

  Map<String, dynamic> toBackupJson() => {
    'tripName': tripName,
    'tripOrder': tripOrder,
    if (journal.isNotEmpty) 'journal': journal,
    if (mood != null) 'mood': mood,
    'places': places.map((place) => place.toBackupJson()).toList(),
  };
}
