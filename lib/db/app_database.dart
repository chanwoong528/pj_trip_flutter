import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/utils/safe_log.dart';

/// 로컬 SQLite 열기 + 스키마 버전 관리.
///
/// 스키마를 바꿀 때는
/// 1. [schemaVersion]을 1 올리고
/// 2. `_migrateToV{N}` 함수를 추가한 뒤
/// 3. [_onUpgrade]에 `if (oldVersion < N)` 분기를 추가한다.
/// 기존 마이그레이션 함수는 이미 배포된 기기에서 실행됐으므로 수정하지 않는다.
abstract final class AppDatabase {
  static const String _fileName = 'pj_trip_v3.db';
  static const int schemaVersion = 13;

  static OpenDatabaseOptions get openOptions => OpenDatabaseOptions(
    version: schemaVersion,
    onConfigure: (db) async {
      await db.execute("PRAGMA foreign_keys = ON");
    },
    onCreate: _onCreate,
    onUpgrade: _onUpgrade,
  );

  static Future<Database> open() async {
    final path = join(await getDatabasesPath(), _fileName);
    return openWith(databaseFactory, path);
  }

  /// [path]의 DB를 열고 필요한 마이그레이션을 적용한 뒤, 빈 페이지가 있으면 VACUUM한다.
  ///
  /// 마이그레이션으로 지운 상호·주소·좌표가 파일의 빈 페이지에 남지 않게 하기 위해서다.
  /// 업그레이드 여부 대신 `PRAGMA freelist_count`를 보므로, 버전 관리 도입 전 DB(onCreate 경로)와
  /// VACUUM 전에 앱이 꺼진 경우도 다음 실행에서 다시 정리된다.
  /// VACUUM은 트랜잭션 안에서 실행할 수 없어서 onUpgrade가 아니라 open 직후에 한다.
  static Future<Database> openWith(DatabaseFactory factory, String path) async {
    final database = await factory.openDatabase(path, options: openOptions);
    await vacuumIfNeeded(database);
    return database;
  }

  /// 빈 페이지가 있으면 VACUUM한다. 실패해도 앱은 계속 쓰고 다음 실행에서 다시 시도한다.
  static Future<void> vacuumIfNeeded(Database database) async {
    try {
      final rows = await database.rawQuery('PRAGMA freelist_count');
      final freePageCount = rows.first.values.first as int? ?? 0;
      if (freePageCount == 0) return;
      await database.execute('VACUUM');
    } catch (error) {
      logErrorSafely('VACUUM failed', error);
    }
  }

  /// 새 설치, 그리고 버전 관리 도입 전(user_version = 0)에 만들어진 DB에서 호출된다.
  /// 후자는 테이블이 이미 있으므로 V1은 `IF NOT EXISTS`로 건너뛰고 이후 마이그레이션만 적용된다.
  static Future<void> _onCreate(Database database, int version) async {
    await _createV1(database);
    await _onUpgrade(database, 1, version);
  }

  static Future<void> _onUpgrade(
    Database database,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) await _migrateToV2(database);
    if (oldVersion < 3) await _migrateToV3(database);
    if (oldVersion < 4) await _migrateToV4(database);
    if (oldVersion < 5) await _migrateToV5(database);
    if (oldVersion < 6) await _migrateToV6(database);
    if (oldVersion < 7) await _migrateToV7(database);
    if (oldVersion < 8) await _migrateToV8(database);
    if (oldVersion < 9) await _migrateToV9(database);
    // v10은 미배포 개발 버전이다. 새 DB에는 해당 객체를 생성하지 않는다.
    if (oldVersion < 11) await _migrateToV11(database);
    if (oldVersion == 10 || oldVersion == 11) await _migrateToV12(database);
    if (oldVersion < 13) await _migrateToV13(database);
  }

  /// 사용자 입력만 보관한다. 장소의 소속이 바뀌어도 체류·영업 정보는 따라간다.
  static Future<void> _migrateToV13(Database db) async {
    await db.execute('''CREATE TABLE IF NOT EXISTS plan_day(
      tripId INTEGER PRIMARY KEY REFERENCES trip(id) ON DELETE CASCADE,
      first INTEGER, end INTEGER, reserve INTEGER NOT NULL DEFAULT 0,
      buffer INTEGER NOT NULL DEFAULT 10)''');
    await db.execute(
      '''CREATE TABLE IF NOT EXISTS plan_stop(
      placeId INTEGER PRIMARY KEY REFERENCES place(id) ON DELETE CASCADE,
      stay INTEGER, open INTEGER, close INTEGER, closed INTEGER NOT NULL DEFAULT 0)''',
    );
    await db.execute('''CREATE TABLE IF NOT EXISTS plan_leg(
      origin INTEGER NOT NULL REFERENCES place(id) ON DELETE CASCADE,
      destination INTEGER NOT NULL REFERENCES place(id) ON DELETE CASCADE,
      mode TEXT NOT NULL, minutes INTEGER,
      PRIMARY KEY(origin, destination))''');
    await db.execute('''CREATE INDEX IF NOT EXISTS idx_plan_leg_end
      ON plan_leg(destination)''');
    // 사진 원본은 계속 그날에 속한다. 장소를 지워도 개인 라벨만 사라진다.
    await db.execute('''CREATE TABLE IF NOT EXISTS photo_label(
      photoId TEXT PRIMARY KEY REFERENCES photo(id) ON DELETE CASCADE,
      placeId INTEGER NOT NULL REFERENCES place(id) ON DELETE CASCADE)''');
    await db.execute('''CREATE INDEX IF NOT EXISTS idx_photo_label_place
      ON photo_label(placeId)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS planning_draft(
      name TEXT PRIMARY KEY, travelId INTEGER REFERENCES travel(id) ON DELETE CASCADE,
      content TEXT NOT NULL, revision INTEGER NOT NULL)''');
  }

  static Future<void> _createV1(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS travel (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        travelName TEXT,
        placeName TEXT,
        lat REAL,
        lng REAL,
        isSponsored INTEGER DEFAULT 0,
        sponsorName TEXT,
        description TEXT,
        placeAddress TEXT,
        navigationUrl TEXT,
        boundsLowLatitude REAL,
        boundsLowLongitude REAL,
        boundsHighLatitude REAL,
        boundsHighLongitude REAL
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS trip (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        travelId INTEGER,
        tripName TEXT,
        tripOrder INTEGER
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS place (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tripId INTEGER,
        placeOrder INTEGER,
        placeName TEXT,
        lat REAL,
        lng REAL,
        placeAddress TEXT,
        navigationUrl TEXT
      )
    ''');
  }

  /// V2: 여행 시작일, 장소 메모·방문 시각 추가.
  static Future<void> _migrateToV2(Database database) async {
    await database.execute('ALTER TABLE travel ADD COLUMN startDate TEXT');
    await database.execute('ALTER TABLE place ADD COLUMN memo TEXT');
    await database.execute('ALTER TABLE place ADD COLUMN visitTime TEXT');
  }

  /// V3: 장소 테이블을 약관에 맞게 다시 만든다.
  ///
  /// API에서 받은 placeName, placeAddress, lat, lng, navigationUrl은 옮기지 않고 버린다.
  /// 기존 행은 출처를 알 수 없으므로 'unlinked'가 되고, 메모·시각·일차 안 순서만 남는다.
  /// SQLite 3.35 미만은 DROP COLUMN을 지원하지 않아 새 테이블로 복사한 뒤 바꿔 끼운다.
  /// onUpgrade가 이미 트랜잭션 안에서 실행되므로 여기서 트랜잭션을 다시 열지 않는다.
  static Future<void> _migrateToV3(Database database) async {
    await database.execute('''
      CREATE TABLE place_v3 (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tripId INTEGER NOT NULL,
        placeOrder INTEGER NOT NULL,
        provider TEXT NOT NULL,
        providerPlaceId TEXT,
        userQuery TEXT,
        userLabel TEXT,
        pinLat REAL,
        pinLng REAL,
        pinSource TEXT,
        memo TEXT NOT NULL DEFAULT '',
        visitTime TEXT
      )
    ''');

    // 과거 순번은 비어 있거나 겹칠 수 있어서, 일차별 기존 조회 순서(placeOrder, id)대로 0부터 다시 매긴다.
    final oldRows = await database.query(
      'place',
      columns: ['id', 'tripId', 'memo', 'visitTime'],
      orderBy: 'tripId ASC, placeOrder ASC, id ASC',
    );
    final nextOrderByTripId = <int, int>{};
    var skippedOrphanCount = 0;
    for (final row in oldRows) {
      final tripId = row['tripId'] as int?;
      // 일차가 없는 행은 어떤 화면에도 보이지 않던 데이터라 옮기지 않는다.
      if (tripId == null) {
        skippedOrphanCount++;
        continue;
      }
      final placeOrder = nextOrderByTripId[tripId] ?? 0;
      nextOrderByTripId[tripId] = placeOrder + 1;
      await database.insert('place_v3', {
        'id': row['id'],
        'tripId': tripId,
        'placeOrder': placeOrder,
        'provider': PlaceProvider.unlinked.dbValue,
        'memo': row['memo'] as String? ?? '',
        'visitTime': row['visitTime'],
      });
    }
    if (skippedOrphanCount > 0) {
      debugPrint('V3 migration skipped $skippedOrphanCount orphan place rows.');
    }

    await database.execute('DROP TABLE place');
    await database.execute('ALTER TABLE place_v3 RENAME TO place');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS idx_place_trip ON place(tripId, placeOrder)',
    );
  }

  static Future<void> _migrateToV4(Database db) async {
    for (final table in ['photo', 'photo_draft']) {
      const draftFields =
          'source TEXT NOT NULL, is_selected INTEGER NOT NULL DEFAULT 1, gallery_state TEXT NOT NULL,';
      await db.execute('''
        CREATE TABLE $table(
          id TEXT PRIMARY KEY,
          trip_id INTEGER NOT NULL REFERENCES trip(id) ON DELETE CASCADE,
          place_id INTEGER REFERENCES place(id) ON DELETE SET NULL,
          file_path TEXT NOT NULL,
          ${table == 'photo_draft' ? draftFields : ''}
          sort_order INTEGER NOT NULL, created_at TEXT NOT NULL)
      ''');
      await db.execute(
        'CREATE INDEX idx_${table}_trip ON $table(trip_id, sort_order)',
      );
      for (final event in ['INSERT', 'UPDATE']) {
        await db.execute('''
          CREATE TRIGGER validate_${table}_$event BEFORE $event ON $table
          WHEN NEW.place_id IS NOT NULL AND NOT EXISTS
            (SELECT 1 FROM place WHERE id=NEW.place_id AND tripId=NEW.trip_id)
          BEGIN SELECT RAISE(ABORT,'Place belongs to another day'); END
        ''');
      }
    }
    await db.execute(
      '''CREATE TABLE photo_picker(
      id INTEGER PRIMARY KEY, trip_id INTEGER NOT NULL REFERENCES trip(id) ON DELETE CASCADE,
      place_id INTEGER REFERENCES place(id) ON DELETE SET NULL, review INTEGER NOT NULL)''',
    );
    await db.execute('CREATE TABLE photo_setting(key TEXT PRIMARY KEY)');
    await db.execute(
      '''CREATE TRIGGER move_day_photos AFTER UPDATE OF tripId ON place
      BEGIN
        UPDATE photo SET trip_id=NEW.tripId WHERE place_id=NEW.id;
        UPDATE photo_draft SET trip_id=NEW.tripId WHERE place_id=NEW.id;
        UPDATE photo_picker SET trip_id=NEW.tripId WHERE place_id=NEW.id;
      END''',
    );
  }

  /// 사진은 일차에만 속한다(장소 연결 없음).
  /// 예전에 장소가 붙은 사진이 장소를 따라 다른 일차로 옮겨 가지 않도록
  /// 장소 연결을 비우고, 장소 이동·검증 트리거를 없앤다. place_id 칸은 남긴다.
  static Future<void> _migrateToV5(Database db) async {
    await db.execute('DROP TRIGGER IF EXISTS move_day_photos');
    for (final table in ['photo', 'photo_draft']) {
      for (final event in ['INSERT', 'UPDATE']) {
        await db.execute('DROP TRIGGER IF EXISTS validate_${table}_$event');
      }
    }
    for (final table in ['photo', 'photo_draft', 'photo_picker']) {
      await db.execute('UPDATE $table SET place_id = NULL');
    }
  }

  /// V6: 사용자가 고른 장소 분류. 카카오가 준 분류는 저장하지 않는다(화면 표시 전용).
  ///
  /// 열이 이미 있으면 건너뛴다(최신 스키마로 만든 뒤 버전만 낮춘 DB도 안전하게 올라가도록).
  static Future<void> _migrateToV6(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(place)');
    final hasUserCategory = columns.any(
      (column) => column['name'] == 'userCategory',
    );
    if (hasUserCategory) return;
    await db.execute('ALTER TABLE place ADD COLUMN userCategory TEXT');
  }

  /// 공유 일정의 마지막 변경 시각(UTC Unix 초). 과거 여행의 변경 시각은 알 수 없으므로 비워 둔다.
  /// 변경과 같은 트랜잭션에 기록해 저장을 취소하거나 실패하면 시각도 되돌아간다.
  static Future<void> _migrateToV7(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(travel)');
    if (!columns.any((column) => column['name'] == 'modifiedAtSeconds')) {
      await db.execute(
        'ALTER TABLE travel ADD COLUMN modifiedAtSeconds INTEGER',
      );
    }
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_trip_travel ON trip(travelId, tripOrder)',
    );

    const touch =
        "UPDATE travel SET modifiedAtSeconds = CAST(strftime('%s', 'now') AS INTEGER)";
    await db.execute('''
      CREATE TRIGGER IF NOT EXISTS itinerary_header
      AFTER UPDATE OF travelName, startDate ON travel
      WHEN OLD.travelName IS NOT NEW.travelName OR OLD.startDate IS NOT NEW.startDate
      BEGIN
        $touch WHERE id = NEW.id;
      END
    ''');
    for (final (event, row) in [('INSERT', 'NEW'), ('DELETE', 'OLD')]) {
      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS itinerary_trip_$event AFTER $event ON trip
        BEGIN
          $touch WHERE id = $row.travelId;
        END
      ''');
      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS itinerary_place_$event AFTER $event ON place
        BEGIN
          $touch WHERE id = (SELECT travelId FROM trip WHERE id = $row.tripId);
        END
      ''');
    }
    // 일차 순서 변경은 일차 삭제와 함께 일어난다. 장소는 순서·위치·표시 내용이 실제로
    // 달라진 경우만 센다. 화면용 분류, 사진, 공유 횟수는 포함하지 않는다.
    const fields = [
      'tripId',
      'placeOrder',
      'provider',
      'providerPlaceId',
      'userQuery',
      'userLabel',
      'pinLat',
      'pinLng',
      'visitTime',
      'memo',
    ];
    final changed = fields
        .map((field) => 'OLD.$field IS NOT NEW.$field')
        .join(' OR ');
    await db.execute('''
      CREATE TRIGGER IF NOT EXISTS itinerary_place_update AFTER UPDATE ON place
      WHEN $changed
      BEGIN
        $touch WHERE id IN (SELECT travelId FROM trip WHERE id IN (OLD.tripId, NEW.tripId));
      END
    ''');
  }

  /// 개인 기록은 공유 일정의 수정 시각을 갱신하는 V7 트리거에 포함하지 않는다.
  static Future<void> _migrateToV8(Database db) async {
    final tripColumns = await db.rawQuery('PRAGMA table_info(trip)');
    final names = tripColumns.map((column) => column['name']).toSet();
    if (!names.contains('journal')) {
      await db.execute(
        "ALTER TABLE trip ADD COLUMN journal TEXT NOT NULL DEFAULT ''",
      );
    }
    if (!names.contains('mood')) {
      await db.execute('ALTER TABLE trip ADD COLUMN mood TEXT');
    }
    if (!names.contains('coverPhotoId')) {
      await db.execute('ALTER TABLE trip ADD COLUMN coverPhotoId TEXT');
    }
    final placeColumns = await db.rawQuery('PRAGMA table_info(place)');
    if (!placeColumns.any((column) => column['name'] == 'routeLocked')) {
      await db.execute(
        'ALTER TABLE place ADD COLUMN routeLocked INTEGER CHECK (routeLocked IN (0, 1))',
      );
    }
    if (!placeColumns.any((column) => column['name'] == 'visited')) {
      await db.execute(
        'ALTER TABLE place ADD COLUMN visited INTEGER NOT NULL DEFAULT 0 CHECK (visited IN (0, 1))',
      );
    }
    // 외래 키 설정과 관계없이 선택한 사진을 지우면 해당 일차의 표지도 해제한다.
    await db.execute('''
      CREATE TRIGGER IF NOT EXISTS clear_day_cover AFTER DELETE ON photo
      BEGIN
        UPDATE trip SET coverPhotoId = NULL
        WHERE id = OLD.trip_id AND coverPhotoId = OLD.id;
      END
    ''');
  }

  /// 시간표 일괄 조정에서 제외할 장소. 기존 일정의 시각과 동선 고정은 그대로 둔다.
  static Future<void> _migrateToV9(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(place)');
    if (columns.any((column) => column['name'] == 'timeLocked')) return;
    await db.execute('''
      ALTER TABLE place ADD COLUMN timeLocked INTEGER NOT NULL DEFAULT 0
      CHECK (timeLocked = 0 OR (timeLocked = 1 AND visitTime IS NOT NULL))
    ''');
  }

  /// 기존 시각은 직접 지정한 것으로 취급한다. 계산한 시각만 다시 조정할 수 있다.
  static Future<void> _migrateToV11(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(place)');
    if (columns.any((column) => column['name'] == 'timeEstimated')) return;
    await db.execute('''
      ALTER TABLE place ADD COLUMN timeEstimated INTEGER NOT NULL DEFAULT 0
      CHECK (timeEstimated = 0 OR (timeEstimated = 1 AND visitTime IS NOT NULL AND timeLocked = 0))
    ''');
  }

  /// v10·v11 개발 빌드의 제어 정보만 제거한다. 일정, 사진, 일기 테이블은 그대로 둔다.
  static Future<void> _migrateToV12(Database db) async {
    await db.execute('DROP TRIGGER IF EXISTS revoke_travel_share');
    await db.execute('DROP TRIGGER IF EXISTS revoke_day_share');
    await db.execute('DROP TABLE IF EXISTS live_share');
  }
}
