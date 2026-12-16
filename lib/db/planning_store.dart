import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/day_plan.dart';
import 'package:pj_trip/domain/geo_bounds.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/services/course_reader.dart';
import 'package:pj_trip/utils/date_key.dart';
import 'package:sqflite/sqflite.dart';

/// DB가 연결되지 않은 독립적인 미리보기에서는 임시저장 UI를 표시하지 않는다.
final planningStoreProvider = Provider<PlanningStore?>((ref) => null);

/// 원문, 검색 응답, 사진, 사용자 위치는 표현하지 않는다. 확인한 장소만 보관한다.
Map<String, Object?> _stop(CourseStop s) => {
  ...s.place.toLinkColumns(),
  'userLabel': s.place.userLabel,
  if (s.fallbackName != null) 'fallback': s.fallbackName,
  if (s.time != null) 'time': s.time,
  if (s.estimated) 'estimated': true,
  if (!s.plan.isEmpty) 'plan': s.plan.toJson(),
};

CourseStop _readStop(Map<String, dynamic> row) {
  final place = ModelPlace.fromMap({...row, 'id': 0, 'tripId': 0});
  if (place.provider == PlaceProvider.pin) {
    final pin = place.pin;
    if (pin == null ||
        !GeoPoint.isValid(pin.lat, pin.lng) ||
        place.pinSource == null) {
      throw const FormatException('Invalid draft pin.');
    }
  } else if (place.pin != null || place.pinSource != null) {
    throw const FormatException('Unexpected pin.');
  }
  return CourseStop(
    NewPlace.fromSaved(place),
    time: row['time'] as String?,
    fallbackName: row['fallback'] as String?,
    estimated: row['estimated'] == true,
    plan: StopPlan.fromJson(row['plan'] as Map<String, dynamic>? ?? const {}),
  );
}

class TripDraft {
  const TripDraft({
    required this.key,
    required this.name,
    required this.days,
    this.destination,
    this.date,
    this.course,
    this.held = false,
    this.unreadable = false,
  });
  final String key, name;
  final int days;
  final DateTime? date;
  final PlaceCandidate? destination;
  final TravelCourse? course;
  final bool held, unreadable;

  bool get meaningful =>
      destination != null || course != null || name.trim().isNotEmpty;
  String encode() {
    final city = destination;
    final selected = course;
    // 도시 중심은 대표 도시/Nominatim/기존 여행으로 한정한다.
    if (city?.provider != null) {
      throw const FormatException('Unexpected destination.');
    }
    return jsonEncode({
      'name': name,
      'days': days,
      'date': toDateKey(date),
      'held': held,
      if (city != null)
        'city': {
          'name': city.title,
          'lat': city.lat,
          'lng': city.lng,
          if (city.bounds != null) 'bounds': city.bounds!.toJson(),
        },
      if (selected != null)
        'course': {
          'title': selected.title,
          'city': selected.city,
          'days': [
            for (final d in selected.days)
              {
                'number': d.number,
                'stops': d.stops.map(_stop).toList(),
                if (!d.schedule.isEmpty)
                  'schedule': d.schedule.toBackup(d.indices),
              },
          ],
        },
    });
  }

  factory TripDraft.decode(String key, String encoded) {
    final data = jsonDecode(encoded) as Map<String, dynamic>;
    final city = data['city'] as Map<String, dynamic>?;
    final course = data['course'] as Map<String, dynamic>?;
    final days = data['days'] as int;
    if (days < 1 || days > 30) throw const FormatException('Invalid duration.');
    final destination = city == null
        ? null
        : PlaceCandidate(
            title: city['name'] as String,
            address: '',
            lat: (city['lat'] as num).toDouble(),
            lng: (city['lng'] as num).toDouble(),
            bounds: GeoBounds.fromJson(city['bounds'] as Map<String, dynamic>?),
          );
    if (destination != null &&
        !GeoPoint.isValid(destination.lat, destination.lng)) {
      throw const FormatException('Invalid destination.');
    }
    return TripDraft(
      key: key,
      name: data['name'] as String,
      days: days,
      date: parseDateKey(data['date'] as String?),
      held: data['held'] == true,
      destination: destination,
      course: course == null
          ? null
          : TravelCourse(
              title: course['title'] as String,
              city: course['city'] as String,
              localCity: destination,
              days: [
                for (final d
                    in (course['days'] as List).cast<Map<String, dynamic>>())
                  CourseDay(
                    d['number'] as int,
                    (d['stops'] as List).cast<Map<String, dynamic>>().map(
                      _readStop,
                    ),
                    timing: DayPlan.fromBackup(
                      d['schedule'] as Map<String, dynamic>?,
                      List.generate((d['stops'] as List).length, (i) => i),
                    ),
                  ),
              ],
            ),
    );
  }
}

class Wishlist {
  const Wishlist._(this.revision, this.stops, this._unreadable);
  final int revision;
  final List<CourseStop> stops;
  final List<Object?> _unreadable;
  int get unreadableCount => _unreadable.length;
}

class StaleDraft implements Exception {
  const StaleDraft();
}

/// 여행 생성 중인 초안과 기존 여행의 후보를 구분한다. 후보 목록에서 한
/// 항목을 일정에 복사해도 사용자 요청 없이 원본 후보를 없애지 않는다.
class PlanningStore {
  const PlanningStore(this._db);
  final Database _db;
  static String newKey() => 'new-${DateTime.now().microsecondsSinceEpoch}';
  static String _wish(int id) => 'wish-$id';
  Future<List<TripDraft>> drafts({bool includeUnreadable = false}) async {
    final rows = await _db.query(
      'planning_draft',
      where: 'travelId IS NULL',
      orderBy: 'revision DESC',
    );
    final results = <TripDraft>[];
    for (final row in rows) {
      try {
        results.add(
          TripDraft.decode(row['name'] as String, row['content'] as String),
        );
      } catch (error) {
        if (error is! FormatException &&
            error is! TypeError &&
            error is! ArgumentError) {
          rethrow;
        }
        if (includeUnreadable) {
          results.add(
            TripDraft(
              key: row['name'] as String,
              name: '',
              days: 1,
              unreadable: true,
            ),
          );
        }
      }
    }
    return results;
  }

  Future<void> write(TripDraft draft) async {
    if (!draft.key.startsWith('new-') || !draft.meaningful) return;
    await _db.insert('planning_draft', {
      'name': draft.key,
      'content': draft.encode(),
      'revision': DateTime.now().microsecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> discard(String key) async {
    await _db.delete(
      'planning_draft',
      where: 'name=? AND travelId IS NULL',
      whereArgs: [key],
    );
  }

  Future<Wishlist> _read(DatabaseExecutor db, int id) async {
    final rows = await db.query(
      'planning_draft',
      where: 'name=? AND travelId=?',
      whereArgs: [_wish(id), id],
    );
    if (rows.isEmpty) return const Wishlist._(0, [], []);
    final raw = rows.single['content'] as String;
    final good = <CourseStop>[];
    final extra = <Object?>[];
    // 읽을 수 없는 항목 하나가 다른 후보까지 숨기지 않게 한다.
    // 순서 변경과 후보 추가 때도 사용자가 정리할 때까지 원본을 보존한다.
    try {
      final data = jsonDecode(raw);
      if (data is! List) throw const FormatException('Invalid saved list');
      for (final entry in data) {
        try {
          good.add(_readStop(entry as Map<String, dynamic>));
        } catch (error) {
          if (error is! FormatException &&
              error is! TypeError &&
              error is! ArgumentError) {
            rethrow;
          }
          extra.add(entry);
        }
      }
    } on FormatException {
      extra.add(raw);
    }
    return Wishlist._(
      rows.single['revision'] as int,
      List.unmodifiable(good),
      List.unmodifiable(extra),
    );
  }

  Future<Wishlist> wishlist(int travelId) => _read(_db, travelId);

  Future<Wishlist> replace(
    int id,
    Wishlist previous,
    Iterable<CourseStop> updated, {
    bool removeUnreadable = false,
  }) {
    final entries = List<CourseStop>.unmodifiable(updated);
    return _db.transaction((txn) async {
      final current = await _read(txn, id);
      if (current.revision != previous.revision) {
        throw const StaleDraft();
      }
      return _writeList(
        txn,
        id,
        entries,
        previous.revision + 1,
        removeUnreadable ? const [] : current._unreadable,
      );
    });
  }

  /// 새 여행 만들기와 같은 트랜잭션에서만 호출한다.
  static Future<void> carryOver(
    Transaction txn,
    int newTravelId,
    TravelCourse course,
  ) async {
    await _writeList(txn, newTravelId, course.stops.toList(), 1, const []);
  }

  static Future<Wishlist> _writeList(
    Transaction txn,
    int id,
    List<CourseStop> entries,
    int revision,
    List<Object?> unreadable,
  ) async {
    if (entries.length > maxCourseStops) throw CourseInputError.tooMany;
    await txn.insert('planning_draft', {
      'name': _wish(id),
      'travelId': id,
      'revision': revision,
      'content': jsonEncode([...entries.map(_stop), ...unreadable]),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    return Wishlist._(revision, List.unmodifiable(entries), unreadable);
  }

  Future<Wishlist> add(int id, Iterable<CourseStop> stops) => _db.transaction((
    txn,
  ) async {
    final current = await _read(txn, id);
    final all = [...current.stops];
    for (final stop in stops) {
      if (!all.any((other) => sameCandidate(other, stop))) all.add(stop);
    }
    if (all.length == current.stops.length) return current;
    return _writeList(txn, id, all, current.revision + 1, current._unreadable);
  });

  static bool sameCandidate(CourseStop a, CourseStop b) =>
      a.time == b.time &&
      a.place.provider == b.place.provider &&
      samePlace(a, b);

  static bool samePlace(CourseStop a, CourseStop b) {
    final p = a.place, q = b.place;
    if (!a.linked || !b.linked) {
      return a.name.trim().toLowerCase() == b.name.trim().toLowerCase();
    }
    if (p.provider != q.provider) return false;
    if (p.providerPlaceId != null) {
      return p.providerPlaceId == q.providerPlaceId;
    }
    if (p.pin != null) return p.pin == q.pin;
    return a.name.trim().toLowerCase() == b.name.trim().toLowerCase();
  }
}
