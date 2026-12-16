import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/utils/date_key.dart';

export 'package:pj_trip/store/pods_photo.dart' show journalPhotosProvider;

/// 여행의 하루에 실제로 남긴 기록과 그날 확정한 사진.
class JournalMemory {
  const JournalMemory({
    required this.travel,
    required this.trip,
    required this.date,
    required this.photos,
    this.matchingPhotos = const [],
  });

  final ModelTravel travel;
  final ModelTrip trip;
  final DateTime? date;
  final List<ModelPhoto> photos;
  final List<ModelPhoto> matchingPhotos;

  ModelPhoto? get cover {
    if (matchingPhotos.isNotEmpty) return matchingPhotos.first;
    final selected = trip.coverPhotoId;
    if (selected != null) {
      for (final photo in photos) {
        if (photo.id == selected) return photo;
      }
    }
    // 표지를 지웠거나 다른 기기에서 복원한 경우에도 첫 사진을 보여 준다.
    return photos.firstOrNull;
  }
}

/// 날짜가 있으면 최근 일차부터, 없으면 최근에 만든 여행의 마지막 일차부터 보여 준다.
List<JournalMemory> journalMemories(
  List<ModelTravel> travels,
  Map<int, List<ModelPhoto>> photos, {
  String query = '',
}) {
  final result = <JournalMemory>[];
  final term = _normalize(query);
  for (final travel in travels) {
    final matchesTravel =
        term.isEmpty ||
        _normalize(travel.travelName).contains(term) ||
        _normalize(travel.placeName).contains(term);
    for (final trip in travel.trips) {
      final pictures = photos[trip.id] ?? const <ModelPhoto>[];
      final visits = trip.places.where((place) => place.visited);
      if (pictures.isEmpty &&
          trip.journal.trim().isEmpty &&
          (trip.mood?.trim().isEmpty ?? true) &&
          visits.isEmpty) {
        continue;
      }

      final date = travel.dateOfTrip(trip.tripOrder);
      final matchingIds = {
        if (term.isNotEmpty)
          for (final place in trip.places)
            if (_normalize(place.userGivenName ?? '').contains(term)) place.id,
      };
      final selected = [
        for (final p in pictures)
          if (matchingIds.contains(p.placeId)) p,
      ];
      if (!matchesTravel &&
          !_matchesDate(date, term) &&
          !_normalize(trip.journal).contains(term) &&
          selected.isEmpty &&
          !visits.any((place) => matchingIds.contains(place.id))) {
        continue;
      }
      result.add(
        JournalMemory(
          travel: travel,
          trip: trip,
          date: date,
          photos: pictures,
          matchingPhotos: selected,
        ),
      );
    }
  }
  result.sort(_newestFirst);
  return result;
}

/// 검색 중에는 날짜순을 유지한다. 기본 앨범에서는 오늘과 같은 월·일의
/// 오래된 기록도 맨 위에서 찾을 수 있도록 한 번씩만 앞으로 옮긴다.
List<JournalMemory> anniversariesFirst(
  List<JournalMemory> days,
  DateTime today,
) {
  bool anniversary(JournalMemory day) {
    final date = day.date;
    return date != null &&
        date.year < today.year &&
        date.month == today.month &&
        date.day == today.day;
  }

  return [...days.where(anniversary), ...days.where((d) => !anniversary(d))];
}

int _newestFirst(JournalMemory a, JournalMemory b) {
  final first = a.date;
  final second = b.date;
  if (first == null && second != null) return 1;
  if (first != null && second == null) return -1;
  if (first != null && second != null) {
    final byDate = second.compareTo(first);
    if (byDate != 0) return byDate;
  }
  final byTravel = b.travel.id.compareTo(a.travel.id);
  return byTravel != 0
      ? byTravel
      : b.trip.tripOrder.compareTo(a.trip.tripOrder);
}

final _whitespace = RegExp(r'\s+');
String _normalize(String value) =>
    value.toLowerCase().replaceAll(_whitespace, '');

bool _matchesDate(DateTime? date, String term) {
  if (date == null) return false;
  final numeric = term.replaceAll('.', '-').replaceAll('/', '-');
  return toDateKey(date)!.contains(numeric) ||
      '${date.year}-${date.month}-${date.day}'.contains(numeric) ||
      '${date.year}년${date.month}월${date.day}일'.contains(term);
}
