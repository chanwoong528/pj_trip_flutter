import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/travel_course.dart';

/// 날짜와 사용자가 남긴 기록만 사용한다. 미체크를 실제 미방문으로 단정하지 않는다.
class TripRecap {
  TripRecap(
    this.travel,
    DateTime today, {
    Map<int, List<ModelPhoto>> photos = const {},
  }) {
    var full = travel.trips.isNotEmpty;
    var maxCount = 0;
    for (final day in travel.trips) {
      final n = day.places.where((p) => p.visited).length;
      visited += n;
      planned += day.places.length;
      full = full && n > 0 && n == day.places.length;
      final saved = photos[day.id]?.length ?? 0;
      photoCount += saved;
      if (saved > maxCount) {
        mostPhotos = day;
        maxCount = saved;
      }
      if (day.journal.trim().isNotEmpty) entries++;
    }
    final elapsed = travel.daysSinceStart(today);
    final days = travel.trips.length;
    finished =
        days > 0 &&
        ((elapsed != null && elapsed >= days) ||
            (full && (elapsed == null || elapsed >= days - 1)));
  }

  final ModelTravel travel;
  late final bool finished;
  int visited = 0;
  int planned = 0;
  int photoCount = 0;
  int entries = 0;
  ModelTrip? mostPhotos;
  int get unchecked => planned - visited;

  /// 새 일정 편집기로만 보낸다. 이전 여행의 예약과 방문 상태는 이어받지 않는다.
  TravelCourse? remainingCourse(String Function(int) fallbackName) {
    if (!finished || unchecked == 0) return null;
    final days = <CourseDay>[];
    for (final day in travel.trips) {
      final pending = [
        for (final (i, p) in day.places.indexed)
          if (!p.visited)
            CourseStop(
              NewPlace.fromSaved(p),
              fallbackName: fallbackName(i + 1),
            ),
      ];
      if (pending.isNotEmpty) days.add(CourseDay(days.length + 1, pending));
    }
    return TravelCourse(
      title: travel.placeName,
      city: travel.placeName,
      localCity: PlaceCandidate(
        title: travel.placeName,
        address: '',
        lat: travel.lat,
        lng: travel.lng,
        bounds: travel.bounds,
      ),
      days: days,
    );
  }
}
