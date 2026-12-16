import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/day_plan.dart';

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
    this.plan = const DayPlan.empty(),
  });

  final int id;
  final int travelId;
  final String tripName;

  /// 1부터 시작하는 일차 번호.
  final int tripOrder;
  final List<ModelPlace> places;
  final DayPlan plan;

  /// 일차별 개인 기록. 일정 공유 문구에는 넣지 않는다.
  final String journal;
  final String? mood;

  /// 이 일차의 확정 사진 중 직접 고른 표지. 기기 안에서만 유효하다.
  final String? coverPhotoId;

  factory ModelTrip.fromMap(
    Map<String, dynamic> map, {
    List<ModelPlace> places = const [],
    DayPlan plan = const DayPlan.empty(),
  }) {
    return ModelTrip(
      id: map['id'] as int,
      travelId: map['travelId'] as int,
      tripName: map['tripName'] as String? ?? '',
      tripOrder: (map['tripOrder'] as num?)?.toInt() ?? 1,
      places: places,
      plan: plan,
      journal: map['journal'] as String? ?? '',
      mood: map['mood'] as String?,
      coverPhotoId: map['coverPhotoId'] as String?,
    );
  }

  ModelTrip copyWith({List<ModelPlace>? places, DayPlan? plan}) {
    return ModelTrip(
      id: id,
      travelId: travelId,
      tripName: tripName,
      tripOrder: tripOrder,
      places: places ?? this.places,
      plan: plan ?? this.plan,
      journal: journal,
      mood: mood,
      coverPhotoId: coverPhotoId,
    );
  }

  ModelTrip withVisitTimes(
    Map<int, String?> times, {
    Map<int, bool> locks = const {},
    Set<int>? estimates,
  }) => copyWith(
    places: [
      for (final place in places)
        if (times.containsKey(place.id) ||
            locks.containsKey(place.id) ||
            estimates != null)
          place.withVisitTime(
            times.containsKey(place.id) ? times[place.id] : place.visitTime,
            locked: locks[place.id],
            estimated: estimates?.contains(place.id),
          )
        else
          place,
    ],
  );

  /// 순서가 달라질 때만 다시 계산해야 하는 시간들을 비운다. 약속과 방문 기록은 유지한다.
  ModelTrip reordered(List<ModelPlace> order) {
    final changed = order.indexed.any((e) => places[e.$1].id != e.$2.id);
    return copyWith(
      places: [
        for (final p in order)
          changed && p.timeEstimated && !p.visited ? p.withVisitTime(null) : p,
      ],
    );
  }

  bool sameRoute(ModelTrip other) {
    if (id != other.id ||
        travelId != other.travelId ||
        tripOrder != other.tripOrder ||
        plan != other.plan ||
        places.length != other.places.length) {
      return false;
    }
    for (final (i, a) in places.indexed) {
      final b = other.places[i];
      if (a.id != b.id ||
          a.tripId != b.tripId ||
          a.visited != b.visited ||
          a.routeLocked != b.routeLocked ||
          a.userCategory != b.userCategory ||
          a.timeLocked != b.timeLocked ||
          a.visitTime != b.visitTime ||
          a.timeEstimated != b.timeEstimated ||
          a.provider != b.provider ||
          a.providerPlaceId != b.providerPlaceId ||
          a.pin != b.pin ||
          a.pinSource != b.pinSource ||
          a.userQuery != b.userQuery) {
        return false;
      }
    }
    return true;
  }

  Map<String, dynamic> toBackupJson() => {
    'tripName': tripName,
    'tripOrder': tripOrder,
    if (journal.isNotEmpty) 'journal': journal,
    if (mood != null) 'mood': mood,
    if (!plan.isEmpty) 'plan': plan.toBackup([for (final p in places) p.id]),
    'places': places.map((place) => place.toBackupJson()).toList(),
  };
}
