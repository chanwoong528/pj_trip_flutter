import 'package:sqflite/sqflite.dart';

import 'package:pj_trip/db/photo_repository.dart';

import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/geo_bounds.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_category.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/utils/date_key.dart';
import 'package:pj_trip/utils/geo.dart';

const int minTripDays = 1;
const int maxTripDays = 30;

const String _backupFormat = 'pj_trip_backup';

/// v1: 장소에 상호·주소·좌표가 들어 있던 형식(가져오기만 지원).
/// v2: 장소 ID·사용자 입력·사용자 핀만 담는 형식.
const int _legacyBackupVersion = 1;
const int _backupVersion = 2;

const _moods = {'happy', 'calm', 'excited', 'tired', 'wistful'};

/// 사진 백업을 복원할 때 새로 만든 파일만 등록한다. 경로는 외부 입력에서 받지 않는다.
typedef RestoredPhoto = ({String id, String createdAt, bool cover});

typedef _BackupDay = ({
  String journal,
  String? mood,
  List<Map<String, Object?>> places,
});

typedef _BackupTravel = ({
  Map<String, Object?> values,
  List<_BackupDay> days,
  int? modifiedAtSeconds,
});

/// 여행지(도시) 정보는 Nominatim(OpenStreetMap)에서 왔다.
const List<String> _backupAttribution = ['© OpenStreetMap contributors (ODbL)'];

final RegExp _visitTimePattern = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

/// 시각을 편집하거나 되돌리려던 일차가 그 사이 바뀌었다.
class StaleDayTimes implements Exception {
  const StaleDayTimes();
}

/// 동선을 계산한 뒤 일차, 장소 순서, 방문 시각 또는 위치 연결이 바뀌었다.
class StaleDayRoute implements Exception {
  const StaleDayRoute();
}

/// 여행·일차·장소에 대한 모든 DB 접근을 담당한다. 화면은 DB를 직접 만지지 않는다.
class TravelRepository {
  TravelRepository(this._database, {PhotoRepository? photos})
    : photos = photos ?? PhotoRepository(_database);

  final PhotoRepository photos;

  final Database _database;

  // ---------------------------------------------------------------- 조회

  Future<List<ModelTravel>> getTravels() => _readTravels();

  Future<ModelTravel?> getTravel(int travelId) async {
    return (await _readTravels(travelId: travelId)).firstOrNull;
  }

  /// 여행과 일차, 장소를 같은 시점에 읽는다. 일정 편집 중에는 해당 여행만 다시 읽는다.
  Future<List<ModelTravel>> _readTravels({
    int? travelId,
    Map<int, List<ModelPhoto>>? confirmedPhotos,
  }) async {
    final args = travelId == null ? null : [travelId];
    final (travelRows, tripRows, placeRows) = await _database.transaction((
      txn,
    ) async {
      final travels = await txn.query(
        'travel',
        where: travelId == null ? null : 'id = ?',
        whereArgs: args,
        orderBy: 'id DESC',
      );
      final trips = await txn.query(
        'trip',
        where: travelId == null ? null : 'travelId = ?',
        whereArgs: args,
        orderBy: 'tripOrder ASC, id ASC',
      );
      final places = await txn.query(
        'place',
        where: travelId == null
            ? null
            : 'tripId IN (SELECT id FROM trip WHERE travelId = ?)',
        whereArgs: args,
        orderBy: 'placeOrder ASC, id ASC',
      );
      if (confirmedPhotos != null) {
        final rows = await txn.query(
          'photo',
          orderBy: 'trip_id, sort_order, id',
        );
        for (final row in rows) {
          final photo = ModelPhoto.fromMap(row);
          (confirmedPhotos[photo.tripId] ??= []).add(photo);
        }
      }
      return (travels, trips, places);
    });

    final placesByTripId = <int, List<ModelPlace>>{};
    for (final row in placeRows) {
      final place = ModelPlace.fromMap(row);
      placesByTripId.putIfAbsent(place.tripId, () => []).add(place);
    }

    final tripsByTravelId = <int, List<ModelTrip>>{};
    for (final row in tripRows) {
      final trip = ModelTrip.fromMap(
        row,
        places: placesByTripId[row['id']] ?? const [],
      );
      tripsByTravelId.putIfAbsent(trip.travelId, () => []).add(trip);
    }

    return travelRows
        .map(
          (row) => ModelTravel.fromMap(
            row,
            trips: tripsByTravelId[row['id']] ?? const [],
          ),
        )
        .toList();
  }

  // ---------------------------------------------------------------- 여행

  Future<int> createTravel({
    required String travelName,
    required PlaceCandidate destination,
    required int dayCount,
    DateTime? startDate,
  }) {
    _assertValidDayCount(dayCount);

    return _database.transaction((txn) async {
      final travelId = await txn.insert(
        'travel',
        _travelValues(
          travelName: travelName,
          placeName: destination.title,
          lat: destination.lat,
          lng: destination.lng,
          bounds: destination.bounds,
          startDate: startDate,
        ),
      );
      for (int tripOrder = 1; tripOrder <= dayCount; tripOrder++) {
        await txn.insert('trip', _tripValues(travelId, tripOrder));
      }
      return travelId;
    });
  }

  Future<void> updateTravel(
    int travelId, {
    required String travelName,
    required DateTime? startDate,
  }) async {
    await _database.update(
      'travel',
      {'travelName': travelName, 'startDate': toDateKey(startDate)},
      where: 'id = ?',
      whereArgs: [travelId],
    );
  }

  Future<List<String>> _filesBeforeDayDeletion(
    Transaction txn,
    String condition,
    int id,
  ) async {
    final paths = <String>[];
    final enforce =
        Sqflite.firstIntValue(await txn.rawQuery('PRAGMA foreign_keys')) == 1;
    for (final table in ['photo', 'photo_draft']) {
      final rows = await txn.query(
        table,
        columns: ['file_path'],
        where: condition,
        whereArgs: [id],
      );
      paths.addAll(rows.map((row) => row['file_path'] as String));
      if (!enforce) await txn.delete(table, where: condition, whereArgs: [id]);
    }
    if (!enforce) {
      await txn.delete('photo_picker', where: condition, whereArgs: [id]);
    }
    return paths;
  }

  Future<void> deleteTravel(int travelId) async {
    final paths = <String>[];
    await _database.transaction((txn) async {
      paths.addAll(
        await _filesBeforeDayDeletion(
          txn,
          'trip_id IN (SELECT id FROM trip WHERE travelId=?)',
          travelId,
        ),
      );
      await txn.rawDelete(
        'DELETE FROM place WHERE tripId IN (SELECT id FROM trip WHERE travelId = ?)',
        [travelId],
      );
      await txn.delete('trip', where: 'travelId = ?', whereArgs: [travelId]);
      await txn.delete('travel', where: 'id = ?', whereArgs: [travelId]);
    });
    await photos.removeFiles(paths);
  }

  // ---------------------------------------------------------------- 일차

  /// 마지막 일차 뒤에 하루를 추가한다.
  Future<void> addTrip(int travelId) {
    return _database.transaction((txn) async {
      final tripCount = await _countTrips(txn, travelId);
      if (tripCount >= maxTripDays) {
        throw StateError('A travel can have at most $maxTripDays days.');
      }
      await txn.insert('trip', _tripValues(travelId, tripCount + 1));
    });
  }

  /// 줄바꿈 등 작성한 원문을 보존한다. 일기를 비워도 표지 사진은 그대로 둔다.
  Future<void> saveJournal({
    required int tripId,
    required String journal,
    required String? mood,
  }) async {
    if (mood != null && !_moods.contains(mood)) {
      throw ArgumentError('Invalid journal mood.');
    }
    final count = await _database.update(
      'trip',
      {'journal': journal, 'mood': mood},
      where: 'id = ?',
      whereArgs: [tripId],
    );
    if (count != 1) throw StateError('Day not found.');
  }

  /// 확정 사진만 표지로 쓴다. 사진의 소속 확인과 저장을 같은 문장에서 처리한다.
  Future<void> setDayCover({
    required int tripId,
    required String? photoId,
  }) async {
    final count = await _database.update(
      'trip',
      {'coverPhotoId': photoId},
      where: photoId == null
          ? 'id = ?'
          : 'id = ? AND EXISTS (SELECT 1 FROM photo WHERE id = ? AND trip_id = trip.id)',
      whereArgs: [tripId, if (photoId != null) photoId],
    );
    if (count != 1) throw StateError('Day or confirmed photo not found.');
  }

  /// 다른 일차로 옮겨진 장소는 예전에 열어 둔 화면에서 변경할 수 없다.
  Future<void> setVisited({
    required int tripId,
    required int placeId,
    required bool visited,
  }) async {
    final count = await _database.update(
      'place',
      {'visited': visited ? 1 : 0},
      where:
          'id = ? AND tripId = ? AND EXISTS (SELECT 1 FROM trip WHERE id = place.tripId)',
      whereArgs: [placeId, tripId],
    );
    if (count != 1) throw StateError('Place not found in this day.');
  }

  /// [expected]는 편집을 시작할 때의 일차 전체를 표시 순서대로 담는다.
  /// 되돌릴 때도 저장 직후의 목록·시각·고정 여부가 모두 같아야 한다.
  /// [expectedLocks]에서 생략한 장소는 고정하지 않은 것으로 본다.
  /// 고정을 풀어 시각을 고친 뒤 다시 고정했다면 [lockChanges]에 true를 명시한다.
  Future<void> updateDayTimes({
    required int travelId,
    required int tripId,
    required Map<int, String?> expected,
    required Map<int, String?> changes,
    Map<int, bool> expectedLocks = const {},
    Map<int, bool> lockChanges = const {},
  }) async {
    // DB 작업을 기다리는 동안 호출자가 편집 중인 Map을 바꿔도 영향을 받지 않는다.
    final before = Map.of(expected);
    final beforeLocks = Map.of(expectedLocks);
    final ids = {...changes.keys, ...lockChanges.keys};
    if (!ids.every(before.containsKey) ||
        !beforeLocks.keys.every(before.containsKey)) {
      throw ArgumentError('Changed place is missing from the expected day.');
    }
    final updates = <int, ({String? time, bool locked})>{};
    for (final id in ids) {
      final time = changes.containsKey(id)
          ? _parseVisitTime(changes[id])
          : before[id];
      final wasLocked = beforeLocks[id] ?? false;
      final locked = lockChanges[id] ?? wasLocked;
      if (time == before[id] && wasLocked == locked) continue;
      if (wasLocked && !lockChanges.containsKey(id)) {
        throw ArgumentError('Unlock the place before changing its time.');
      }
      if (locked && time == null) {
        throw ArgumentError('Cannot lock an unset visit time.');
      }
      updates[id] = (time: time, locked: locked);
    }

    await _database.transaction((txn) async {
      final day = await txn.rawQuery(
        'SELECT 1 FROM trip JOIN travel ON travel.id = trip.travelId '
        'WHERE travel.id = ? AND trip.id = ?',
        [travelId, tripId],
      );
      if (day.isEmpty) throw const StaleDayTimes();

      final rows = await txn.query(
        'place',
        columns: ['id', 'visitTime', 'timeLocked'],
        where: 'tripId = ?',
        whereArgs: [tripId],
        orderBy: 'placeOrder ASC, id ASC',
      );
      if (rows.length != before.length) throw const StaleDayTimes();
      for (final (index, entry) in before.entries.indexed) {
        final row = rows[index];
        if (row['id'] != entry.key ||
            row['visitTime'] != entry.value ||
            (row['timeLocked'] == 1) != (beforeLocks[entry.key] ?? false)) {
          throw const StaleDayTimes();
        }
      }
      if (updates.isEmpty) return;

      // 한 UPDATE로 묶어 기존 수정 시각 트리거가 모든 행에 같은 시각을 쓰게 한다.
      // 시각과 고정을 함께 바꿔야 새 시각 고정과 그 되돌리기도 한 번에 적용할 수 있다.
      final cases = updates.keys.map((id) => 'WHEN $id THEN ?').join(' ');
      final lockCases = updates.entries
          .map(
            (entry) => 'WHEN ${entry.key} THEN ${entry.value.locked ? 1 : 0}',
          )
          .join(' ');
      final count = await txn.rawUpdate(
        'UPDATE place SET visitTime = CASE id $cases END, '
        'timeLocked = CASE id $lockCases END '
        'WHERE tripId = ? AND id IN (${updates.keys.join(',')})',
        [for (final update in updates.values) update.time, tripId],
      );
      if (count != updates.length) throw const StaleDayTimes();
    });
  }

  /// 일차와 그 안의 장소를 지우고, 남은 일차 번호를 1부터 다시 매긴다.
  Future<void> deleteTrip(int tripId) async {
    final paths = <String>[];
    await _database.transaction((txn) async {
      paths.addAll(await _filesBeforeDayDeletion(txn, 'trip_id=?', tripId));
      final tripRows = await txn.query(
        'trip',
        where: 'id = ?',
        whereArgs: [tripId],
      );
      if (tripRows.isEmpty) return;

      final travelId = tripRows.first['travelId'] as int;
      final tripCount = await _countTrips(txn, travelId);
      if (tripCount <= minTripDays) {
        throw StateError('A travel must keep at least $minTripDays day.');
      }

      await txn.delete('place', where: 'tripId = ?', whereArgs: [tripId]);
      await txn.delete('trip', where: 'id = ?', whereArgs: [tripId]);

      final remainingTrips = await txn.query(
        'trip',
        columns: ['id'],
        where: 'travelId = ?',
        whereArgs: [travelId],
        orderBy: 'tripOrder ASC, id ASC',
      );
      for (final (index, row) in remainingTrips.indexed) {
        final tripOrder = index + 1;
        await txn.update(
          'trip',
          {'tripOrder': tripOrder, 'tripName': _tripName(tripOrder)},
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
    });
    await photos.removeFiles(paths);
  }

  // ---------------------------------------------------------------- 장소

  /// 장소를 일차 맨 뒤에 추가한다. [NewPlace]가 허용한 필드만 저장된다.
  Future<void> addPlace(int tripId, NewPlace place) {
    return _database.transaction((txn) async {
      await txn.insert('place', {
        'tripId': tripId,
        'placeOrder': await _nextPlaceOrder(txn, tripId),
        ...place.toLinkColumns(),
        'userLabel': place.userLabel,
      });
    });
  }

  /// 저장한 장소의 위치 연결만 바꾼다. 메모·시각·순서·이름은 그대로 둔다.
  /// 새 연결에 사용자 이름이 있으면 그것으로 바꾼다.
  Future<void> relinkPlace(int placeId, NewPlace place) async {
    await _database.update(
      'place',
      {
        ...place.toLinkColumns(),
        if (place.userLabel != null) 'userLabel': place.userLabel,
      },
      where: 'id = ?',
      whereArgs: [placeId],
    );
  }

  Future<void> updatePlaceDetail(
    int placeId, {
    required String memo,
    required String? visitTime,
    required String? userLabel,
  }) async {
    final trimmedLabel = userLabel?.trim() ?? '';
    await _database.update(
      'place',
      {
        'memo': memo,
        'visitTime': _parseVisitTime(visitTime),
        if (visitTime == null) 'timeLocked': 0,
        'userLabel': trimmedLabel.isEmpty ? null : trimmedLabel,
      },
      where: 'id = ?',
      whereArgs: [placeId],
    );
  }

  /// 사용자가 쓴 이름만 바꾼다. 비어 있으면 이름을 지운다(null).
  Future<void> updatePlaceLabel(int placeId, String? userLabel) async {
    final trimmedLabel = userLabel?.trim() ?? '';
    await _database.update(
      'place',
      {'userLabel': trimmedLabel.isEmpty ? null : trimmedLabel},
      where: 'id = ?',
      whereArgs: [placeId],
    );
  }

  /// 사용자가 고른 분류만 저장한다. null이면 자동(카카오 실시간 분류)으로 되돌린다.
  Future<void> updatePlaceCategory(
    int placeId,
    PlaceCategory? userCategory,
  ) async {
    await _database.update(
      'place',
      {'userCategory': userCategory?.dbValue},
      where: 'id = ?',
      whereArgs: [placeId],
    );
  }

  Future<void> deletePlace(int placeId) async {
    await _database.transaction((txn) async {
      if (Sqflite.firstIntValue(await txn.rawQuery('PRAGMA foreign_keys')) !=
          1) {
        for (final table in ['photo', 'photo_draft', 'photo_picker']) {
          await txn.update(
            table,
            {'place_id': null},
            where: 'place_id=?',
            whereArgs: [placeId],
          );
        }
      }
      await txn.delete('place', where: 'id = ?', whereArgs: [placeId]);
    });
  }

  /// 동선 적용과 되돌리기는 [expected]의 장소가 순서와 위치까지 일치할 때만 허용한다.
  /// 일기나 메모 등 그사이에 추가한 기록은 유지한다.
  Future<void> applyDayRoute({
    required int travelId,
    required ModelTrip expected,
    required List<int> orderedIds,
    Map<int, bool?> locks = const {},
  }) async {
    final before = List.of(expected.places);
    final order = List.of(orderedIds);
    final ids = order.toSet();
    if (!ids.containsAll(locks.keys) ||
        order.length != before.length ||
        ids.length != before.length ||
        !before.every((place) => ids.contains(place.id))) {
      throw ArgumentError('A route must include each place exactly once.');
    }

    await _database.transaction((txn) async {
      final day = await txn.rawQuery(
        'SELECT trip.tripOrder FROM trip JOIN travel ON travel.id = trip.travelId '
        'WHERE travel.id = ? AND trip.id = ?',
        [travelId, expected.id],
      );
      if (expected.travelId != travelId ||
          day.isEmpty ||
          (day.single['tripOrder'] ?? 1) != expected.tripOrder) {
        throw const StaleDayRoute();
      }
      final rows = await txn.query(
        'place',
        where: 'tripId = ?',
        whereArgs: [expected.id],
        orderBy: 'placeOrder ASC, id ASC',
      );
      if (rows.length != before.length) throw const StaleDayRoute();
      var changed = false;
      for (final (index, prior) in before.indexed) {
        final place = ModelPlace.fromMap(rows[index]);
        if (place.id != prior.id ||
            place.tripId != prior.tripId ||
            place.visitTime != prior.visitTime ||
            place.routeLocked != prior.routeLocked ||
            place.provider != prior.provider ||
            place.providerPlaceId != prior.providerPlaceId ||
            place.userQuery != prior.userQuery ||
            place.pin != prior.pin ||
            place.pinSource != prior.pinSource) {
          throw const StaleDayRoute();
        }
        if (order[index] != place.id) changed = true;
        if (locks.containsKey(place.id) &&
            locks[place.id] != place.routeLocked) {
          final locked = locks[place.id];
          await txn.update(
            'place',
            {
              'routeLocked': locked == null
                  ? null
                  : locked
                  ? 1
                  : 0,
            },
            where: 'id = ? AND tripId = ?',
            whereArgs: [place.id, expected.id],
          );
        }
      }
      if (changed) await _writePlaceOrder(txn, order, tripId: expected.id);
    });
  }

  /// [placeIdsInOrder] 순서대로 placeOrder를 0부터 다시 매긴다.
  Future<void> reorderPlaces(List<int> placeIdsInOrder) {
    return _database.transaction(
      (txn) => _writePlaceOrder(txn, placeIdsInOrder),
    );
  }

  Future<void> _writePlaceOrder(
    Transaction txn,
    List<int> placeIdsInOrder, {
    int? tripId,
  }) async {
    for (final (index, placeId) in placeIdsInOrder.indexed) {
      final count = await txn.update(
        'place',
        {'placeOrder': index},
        where: tripId == null ? 'id = ?' : 'id = ? AND tripId = ?',
        whereArgs: [placeId, if (tripId != null) tripId],
      );
      if (tripId != null && count != 1) throw const StaleDayRoute();
    }
  }

  /// 장소를 다른 일차의 맨 뒤로 옮긴다.
  Future<void> movePlace(int placeId, int toTripId) {
    return _database.transaction((txn) async {
      await txn.update(
        'place',
        {
          'tripId': toTripId,
          'placeOrder': await _nextPlaceOrder(txn, toTripId),
        },
        where: 'id = ?',
        whereArgs: [placeId],
      );
    });
  }

  /// 장소를 일차 맨 뒤에 추가하고 새 장소의 ID를 돌려준다(방금 담은 장소를 취소할 때 쓴다).
  Future<int> addPlaceReturningId(int tripId, NewPlace place) {
    return _database.transaction((txn) async {
      return txn.insert('place', {
        'tripId': tripId,
        'placeOrder': await _nextPlaceOrder(txn, tripId),
        ...place.toLinkColumns(),
        'userLabel': place.userLabel,
      });
    });
  }

  /// 장소 상세의 변경(이름·메모·방문 시각·일차 이동)을 한 트랜잭션으로 저장한다.
  ///
  /// 일차를 옮기면 새 일차의 맨 뒤로 간다. 옮길 일차가 같은 여행에 없거나 장소가 없으면
  /// [StateError]를 던지고, 그 전에 쓴 내용도 모두 되돌린다.
  Future<void> savePlaceEdit(
    int placeId, {
    required String memo,
    required String? visitTime,
    required String? userLabel,
    required int tripId,
  }) {
    final trimmedLabel = userLabel?.trim() ?? '';
    return _database.transaction((txn) async {
      final placeRows = await txn.query(
        'place',
        columns: ['tripId'],
        where: 'id = ?',
        whereArgs: [placeId],
      );
      if (placeRows.isEmpty) throw StateError('Place not found.');
      final currentTripId = placeRows.first['tripId'] as int;

      await txn.update(
        'place',
        {
          'memo': memo,
          'visitTime': _parseVisitTime(visitTime),
          if (visitTime == null) 'timeLocked': 0,
          'userLabel': trimmedLabel.isEmpty ? null : trimmedLabel,
        },
        where: 'id = ?',
        whereArgs: [placeId],
      );

      if (tripId == currentTripId) return;
      final isSameTravel = await _isTripInSameTravel(
        txn,
        fromTripId: currentTripId,
        toTripId: tripId,
      );
      if (!isSameTravel) throw StateError('Target day is not in this travel.');
      await txn.update(
        'place',
        {'tripId': tripId, 'placeOrder': await _nextPlaceOrder(txn, tripId)},
        where: 'id = ?',
        whereArgs: [placeId],
      );
    });
  }

  // ---------------------------------------------------------------- 백업

  Future<Map<String, dynamic>> exportBackup() async =>
      _backupJson(await getTravels());

  Map<String, dynamic> _backupJson(List<ModelTravel> travels) => {
    'format': _backupFormat,
    'version': _backupVersion,
    'exportedAt': DateTime.now().toIso8601String(),
    'attribution': _backupAttribution,
    'travels': travels.map((travel) => travel.toBackupJson()).toList(),
  };

  /// 시간표와 표지, 확정 사진 목록을 같은 시점에 읽는다. 파일은 일차별 표시 순서다.
  Future<({Map<String, dynamic> backup, List<ModelPhoto> files})>
  exportWithPhotos() async {
    final byDay = <int, List<ModelPhoto>>{};
    final travels = await _readTravels(confirmedPhotos: byDay);
    final backup = _backupJson(travels);
    final files = <ModelPhoto>[];
    for (final (i, travel) in travels.indexed) {
      for (final (j, day) in travel.trips.indexed) {
        final pictures = byDay[day.id] ?? const <ModelPhoto>[];
        final jsonDay =
            backup['travels'][i]['trips'][j] as Map<String, dynamic>;
        jsonDay['photos'] = [
          for (final photo in pictures)
            {
              'createdAt': photo.createdAt,
              if (photo.id == day.coverPhotoId) 'cover': true,
            },
        ];
        files.addAll(pictures);
      }
    }
    return (backup: backup, files: files);
  }

  /// 가져오기 전에 보여줄 요약. DB에는 아무것도 쓰지 않는다.
  /// [importBackup]과 같은 기준으로 형식을 검사하고, 맞지 않으면 [FormatException].
  ///
  /// v1 백업의 장소는 모두 위치 재연결이 필요하므로 [BackupPreview.legacyPlaceCount]로 센다.
  BackupPreview previewBackup(Map<String, dynamic> backup) {
    final travels = _readBackup(backup);
    final isLegacy = backup['version'] == _legacyBackupVersion;
    return BackupPreview(
      travelCount: travels.length,
      legacyPlaceCount: isLegacy
          ? travels
                .expand((travel) => travel.days)
                .fold<int>(0, (count, day) => count + day.places.length)
          : 0,
    );
  }

  /// 검증을 마친 여행을 기존 데이터에 추가한다. 중간에 실패하면 모두 롤백한다.
  Future<int> importBackup(Map<String, dynamic> backup) =>
      importWithPhotos(backup, const {});

  /// 사진 파일을 준비한 뒤 여행, 일차, 장소, 사진, 표지까지 한 번에 커밋한다.
  /// 인덱스는 원 기기의 ID 대신 백업에 기록된 여행과 일차 순서다.
  Future<int> importWithPhotos(
    Map<String, dynamic> backup,
    Map<(int, int), List<RestoredPhoto>> restored,
  ) async {
    final travels = _readBackup(backup);
    await _database.transaction((txn) async {
      for (final (travelIndex, travel) in travels.indexed) {
        final travelId = await txn.insert('travel', travel.values);
        for (final (index, day) in travel.days.indexed) {
          final tripId = await txn.insert('trip', {
            ..._tripValues(travelId, index + 1),
            'journal': day.journal,
            'mood': day.mood,
          });
          for (final (order, place) in day.places.indexed) {
            await txn.insert('place', {
              'tripId': tripId,
              'placeOrder': order,
              ...place,
            });
          }
          final photos = restored[(travelIndex, index)];
          if (photos == null) continue;
          for (final (order, photo) in photos.indexed) {
            if (!_photoIdPattern.hasMatch(photo.id)) {
              throw const FormatException('Invalid restored photo ID.');
            }
            await txn.insert('photo', {
              'id': photo.id,
              'trip_id': tripId,
              'sort_order': order,
              'file_path': 'photos/${photo.id}.jpg',
              'created_at': photo.createdAt,
            });
            if (photo.cover) {
              await txn.update(
                'trip',
                {'coverPhotoId': photo.id},
                where: 'id = ?',
                whereArgs: [tripId],
              );
            }
          }
        }
        // 가져온 시각은 수정 시각이 아니다. 삽입 트리거가 기록한 값 대신 원본을 유지한다.
        await txn.update(
          'travel',
          {'modifiedAtSeconds': travel.modifiedAtSeconds},
          where: 'id = ?',
          whereArgs: [travelId],
        );
      }
    });
    return travels.length;
  }

  static final _photoIdPattern = RegExp(r'^[0-9a-f]{32}$');

  /// 미리보기와 실제 가져오기 모두 같은 검사를 거쳐 저장 가능한 필드만 남긴다.
  List<_BackupTravel> _readBackup(Map<String, dynamic> backup) {
    if (backup['format'] != _backupFormat) {
      throw const FormatException('Not a trip backup file.');
    }
    final version = backup['version'];
    if (version is! int ||
        (version != _legacyBackupVersion && version != _backupVersion)) {
      throw const FormatException('Unsupported backup version.');
    }

    try {
      final travels = (backup['travels'] as List).cast<Map<String, dynamic>>();
      return [
        for (final travel in travels)
          _readBackupTravel(travel, isLegacy: version == _legacyBackupVersion),
      ];
    } on TypeError {
      throw const FormatException('Backup file is corrupted.');
    }
  }

  _BackupTravel _readBackupTravel(
    Map<String, dynamic> travel, {
    required bool isLegacy,
  }) {
    final name = travel['travelName'] as String;
    final trips = (travel['trips'] as List).cast<Map<String, dynamic>>();
    if (name.trim().isEmpty ||
        trips.length < minTripDays ||
        trips.length > maxTripDays) {
      throw const FormatException('Invalid travel name or day count.');
    }

    final lat = (travel['lat'] as num).toDouble();
    final lng = (travel['lng'] as num).toDouble();
    if (!GeoPoint.isValid(lat, lng)) {
      throw const FormatException('Invalid destination.');
    }
    final bounds = GeoBounds.fromJson(
      travel['bounds'] as Map<String, dynamic>?,
    );
    if (bounds != null && !bounds.isValid) {
      throw const FormatException('Invalid destination bounds.');
    }
    final dateKey = travel['startDate'] as String?;
    final startDate = parseDateKey(dateKey);
    // DateTime.tryParse는 2월 30일을 3월로 넘기므로 원본 날짜와 다시 대조한다.
    if (dateKey != null &&
        dateKey.isNotEmpty &&
        toDateKey(startDate) != dateKey) {
      throw const FormatException('Invalid travel date.');
    }

    final modified = travel['modifiedAtSeconds'] as int?;
    if (modified != null &&
        (modified < 0 ||
            modified >=
                DateTime.utc(10000).millisecondsSinceEpoch ~/
                    Duration.millisecondsPerSecond)) {
      throw const FormatException('Invalid itinerary modification time.');
    }
    final isKoreaTravel = isInKorea(lat, lng);
    return (
      modifiedAtSeconds: modified,
      values: _travelValues(
        travelName: name,
        placeName: travel['placeName'] as String? ?? '',
        lat: lat,
        lng: lng,
        bounds: bounds,
        startDate: startDate,
      ),
      days: [
        for (final trip in trips)
          (
            journal: isLegacy ? '' : trip['journal'] as String? ?? '',
            mood: isLegacy ? null : _backupMood(trip['mood'] as String?),
            places: [
              for (final place
                  in (trip['places'] as List).cast<Map<String, dynamic>>())
                {
                  ...(isLegacy
                      ? _legacyBackupPlaceLinkValues()
                      : _backupPlaceLinkValues(
                          place,
                          isKoreaTravel: isKoreaTravel,
                        )),
                  'memo': place['memo'] as String? ?? '',
                  ..._backupTime(place, isLegacy: isLegacy),
                  'userCategory': PlaceCategory.tryParse(
                    place['userCategory'],
                  )?.dbValue,
                  'visited': !isLegacy && (place['visited'] as bool? ?? false)
                      ? 1
                      : 0,
                  if (!isLegacy && place['routeLocked'] != null)
                    'routeLocked': (place['routeLocked'] as bool) ? 1 : 0,
                },
            ],
          ),
      ],
    );
  }

  Map<String, Object?> _backupTime(
    Map<String, dynamic> place, {
    required bool isLegacy,
  }) {
    final time = _parseVisitTime(place['visitTime']);
    final locked = !isLegacy && (place['timeLocked'] as bool? ?? false);
    if (locked && time == null) {
      throw const FormatException('Cannot lock an unset visit time.');
    }
    return {'visitTime': time, if (locked) 'timeLocked': 1};
  }

  String? _backupMood(String? mood) {
    if (mood != null && !_moods.contains(mood)) {
      throw const FormatException('Invalid journal mood.');
    }
    return mood;
  }

  /// v1 장소: 상호·주소·좌표는 API 응답이라 가져오지 않는다.
  Map<String, Object?> _legacyBackupPlaceLinkValues() => {
    'provider': PlaceProvider.unlinked.dbValue,
  };

  /// v2 장소: 허용 필드만 검증해서 가져온다. 잘못된 값이면 [FormatException].
  ///
  /// 여행 지역과 맞지 않는 공급자(해외 여행의 카카오 장소, 국내 여행의 구글 장소)는
  /// 그 지역 지도에 그 좌표를 넘길 수 없으므로 위치 연결을 버리고 'unlinked'로 가져온다.
  /// 사용자 이름·메모·시각은 남긴다.
  Map<String, Object?> _backupPlaceLinkValues(
    Map<String, dynamic> place, {
    required bool isKoreaTravel,
  }) {
    final provider = PlaceProvider.tryParse(place['provider']);
    if (provider == null) {
      throw const FormatException('Unknown place provider.');
    }
    final userLabel = (place['userLabel'] as String?)?.trim();
    final cleanLabel = userLabel == null || userLabel.isEmpty
        ? null
        : userLabel;

    final providerPlaceId = (place['providerPlaceId'] as String?)?.trim();
    final needsPlaceId =
        provider == PlaceProvider.kakao || provider == PlaceProvider.google;
    if (needsPlaceId && (providerPlaceId == null || providerPlaceId.isEmpty)) {
      throw const FormatException('Missing provider place id.');
    }

    final pinLat = (place['pinLat'] as num?)?.toDouble();
    final pinLng = (place['pinLng'] as num?)?.toDouble();
    final rawPinSource = place['pinSource'];
    final pinSource = PinSource.tryParse(rawPinSource);
    // 핀 좌표는 직접 찍은 핀(provider=pin)에만 있을 수 있다.
    final hasAnyPinField =
        pinLat != null || pinLng != null || rawPinSource != null;
    if (provider != PlaceProvider.pin && hasAnyPinField) {
      throw const FormatException('Pin fields on a non-pin place.');
    }
    final hasPin = pinLat != null && pinLng != null;
    final isPinConsistent =
        hasPin == (pinLat != null || pinLng != null) &&
        hasPin == (pinSource != null) &&
        (!hasPin || GeoPoint.isValid(pinLat, pinLng));
    if (!isPinConsistent) throw const FormatException('Invalid pin.');
    if (provider == PlaceProvider.pin && !hasPin) {
      throw const FormatException('Pin place without coordinates.');
    }

    final isProviderOutsideRegion =
        (provider == PlaceProvider.kakao && !isKoreaTravel) ||
        (provider == PlaceProvider.google && isKoreaTravel);
    if (isProviderOutsideRegion) {
      return {
        'provider': PlaceProvider.unlinked.dbValue,
        'userLabel': cleanLabel,
      };
    }

    return {
      'provider': provider.dbValue,
      'providerPlaceId': needsPlaceId ? providerPlaceId : null,
      // 사용자가 친 검색어는 카카오·구글 모두 남긴다(핀은 검색어가 없다).
      'userQuery': provider == PlaceProvider.pin
          ? null
          : place['userQuery'] as String?,
      'userLabel': cleanLabel,
      'pinLat': pinLat,
      'pinLng': pinLng,
      'pinSource': pinSource?.dbValue,
    };
  }

  String? _parseVisitTime(Object? value) {
    if (value == null) return null;
    if (value is! String || !_visitTimePattern.hasMatch(value)) {
      throw const FormatException('Invalid visit time.');
    }
    return value;
  }

  // ---------------------------------------------------------------- 내부

  void _assertValidDayCount(int dayCount) {
    if (dayCount < minTripDays || dayCount > maxTripDays) {
      throw ArgumentError.value(
        dayCount,
        'dayCount',
        'Must be between $minTripDays and $maxTripDays.',
      );
    }
  }

  Map<String, Object?> _travelValues({
    required String travelName,
    required String placeName,
    required double lat,
    required double lng,
    required GeoBounds? bounds,
    required DateTime? startDate,
  }) => {
    'travelName': travelName,
    'placeName': placeName,
    'lat': lat,
    'lng': lng,
    'boundsLowLatitude': bounds?.lowLatitude,
    'boundsLowLongitude': bounds?.lowLongitude,
    'boundsHighLatitude': bounds?.highLatitude,
    'boundsHighLongitude': bounds?.highLongitude,
    'startDate': toDateKey(startDate),
  };

  Map<String, Object?> _tripValues(int travelId, int tripOrder) => {
    'travelId': travelId,
    'tripName': _tripName(tripOrder),
    'tripOrder': tripOrder,
  };

  String _tripName(int tripOrder) => 'Day $tripOrder';

  Future<int> _countTrips(Transaction txn, int travelId) async {
    final rows = await txn.rawQuery(
      'SELECT COUNT(*) FROM trip WHERE travelId = ?',
      [travelId],
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<bool> _isTripInSameTravel(
    Transaction txn, {
    required int fromTripId,
    required int toTripId,
  }) async {
    final rows = await txn.rawQuery(
      'SELECT COUNT(*) FROM trip a JOIN trip b ON a.travelId = b.travelId '
      'WHERE a.id = ? AND b.id = ?',
      [fromTripId, toTripId],
    );
    return (Sqflite.firstIntValue(rows) ?? 0) > 0;
  }

  Future<int> _nextPlaceOrder(Transaction txn, int tripId) async {
    final rows = await txn.rawQuery(
      'SELECT COALESCE(MAX(placeOrder), -1) + 1 FROM place WHERE tripId = ?',
      [tripId],
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }
}

/// 백업을 가져오기 전에 사용자에게 보여줄 요약.
class BackupPreview {
  const BackupPreview({
    required this.travelCount,
    required this.legacyPlaceCount,
    this.photoCount = 0,
  });

  /// 복원할 확정 사진 수. 사진 없는 JSON 백업에서는 0이다.
  final int photoCount;

  /// 추가될 여행 수.
  final int travelCount;

  /// 구버전(v1) 백업이라 위치를 다시 연결해야 하는 장소 수.
  final int legacyPlaceCount;
}
