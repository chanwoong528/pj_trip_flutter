import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'package:pj_trip/constant/constant.dart';
import 'package:pj_trip/domain/geo_point.dart';

const String _table = 'google_coord';
const int _cacheSchemaVersion = 1;

/// Google Place Details의 `location`만 최대 [kGoogleCoordCacheDays]일 보관하는 캐시.
///
/// - 메인 DB와 다른 파일이며 앱 캐시 디렉터리에 둔다(Android cacheDir, iOS Library/Caches).
///   두 곳 모두 OS 백업 대상이 아니다. 백업 JSON에도 넣지 않는다.
/// - 만료된 값은 읽지 않고, 앱을 시작하거나 다시 열 때 [purgeExpired]로 지운다.
/// - 기한은 새 응답을 받아 [put]할 때만 다시 시작한다. 읽기만으로는 늘어나지 않는다.
class GoogleCoordCache {
  GoogleCoordCache(Database database, {DateTime Function()? now})
    : _database = database,
      _now = now ?? DateTime.now;

  /// 디스크 캐시를 쓸 수 없으면 화면에 쓸 좌표는 세션 캐시에서만 관리한다.
  const GoogleCoordCache.disabled() : _database = null, _now = DateTime.now;

  final Database? _database;
  final DateTime Function() _now;

  static Future<GoogleCoordCache> open() async {
    final directory = await getApplicationCacheDirectory();
    return openWith(
      databaseFactory,
      join(directory.path, kGoogleCoordCacheFileName),
    );
  }

  static Future<GoogleCoordCache> openWith(
    DatabaseFactory factory,
    String path, {
    DateTime Function()? now,
  }) async {
    final database = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _cacheSchemaVersion,
        onCreate: (database, version) => database.execute('''
          CREATE TABLE $_table (
            placeId TEXT PRIMARY KEY,
            lat REAL NOT NULL,
            lng REAL NOT NULL,
            fetchedAt INTEGER NOT NULL,
            expiresAt INTEGER NOT NULL
          )
        '''),
      ),
    );
    return GoogleCoordCache(database, now: now);
  }

  int get _nowMillis => _now().millisecondsSinceEpoch;

  /// 만료되지 않은 좌표. 없거나 만료됐으면 null.
  Future<GeoPoint?> get(String placeId) async {
    if (_database == null) return null;
    final rows = await _database.query(
      _table,
      columns: ['lat', 'lng'],
      where: 'placeId = ? AND expiresAt > ?',
      whereArgs: [placeId, _nowMillis],
    );
    final row = rows.firstOrNull;
    if (row == null) return null;
    final lat = row['lat'];
    final lng = row['lng'];
    if (lat is! num ||
        lng is! num ||
        !GeoPoint.isValid(lat.toDouble(), lng.toDouble())) {
      return null;
    }
    return GeoPoint(lat.toDouble(), lng.toDouble());
  }

  /// 방금 받은 좌표를 저장하고 보관 기한을 새로 시작한다.
  Future<void> put(String placeId, GeoPoint point) async {
    if (_database == null || !GeoPoint.isValid(point.lat, point.lng)) return;
    final fetchedAt = _now();
    final expiresAt = fetchedAt.add(
      const Duration(days: kGoogleCoordCacheDays),
    );
    await _database.insert(_table, {
      'placeId': placeId,
      'lat': point.lat,
      'lng': point.lng,
      'fetchedAt': fetchedAt.millisecondsSinceEpoch,
      'expiresAt': expiresAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// 만료된 행을 지우고 지운 개수를 반환한다.
  Future<int> purgeExpired() async {
    if (_database == null) return 0;
    return _database.delete(
      _table,
      where: 'expiresAt <= ?',
      whereArgs: [_nowMillis],
    );
  }

  Future<void> close() async {
    await _database?.close();
  }
}
