import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/google_coord_cache.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/main.dart';
import 'package:pj_trip/store/map_sdk.dart';
import 'package:pj_trip/store/pods_place_view.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  Future<Database> openTestDatabase() =>
      AppDatabase.openWith(databaseFactoryFfi, inMemoryDatabasePath);
  Future<GoogleCoordCache> openTestCoordCache() =>
      GoogleCoordCache.openWith(databaseFactoryFfi, inMemoryDatabasePath);

  test('Kakao Map SDK failure does not block startup', () async {
    final app = await initializeApp(
      openDatabase: openTestDatabase,
      openCoordCache: openTestCoordCache,
      initializeKakaoMap: () async => throw StateError('kakao init failed'),
      initializeGoogleMap: () async {},
    );
    expect(app, isA<ProviderScope>());
    expect((app as ProviderScope).child, isA<MyApp>());
    final container = ProviderContainer(overrides: app.overrides);
    addTearDown(container.dispose);
    addTearDown(container.read(databaseProvider).close);
    addTearDown(container.read(googleCoordCacheProvider).close);
    expect(container.read(mapRetryProvider(true)), isNotNull);
    expect(container.read(mapRetryProvider(false)), isNull);
  });

  test('좌표 캐시와 구글 지도 준비가 실패해도 여행을 읽고 카카오 지도는 쓸 수 있다', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    final cache = Completer<GoogleCoordCache>();
    final started = Completer<void>();
    final app = initializeApp(
      openDatabase: () async => db,
      openCoordCache: () => cache.future,
      initializeKakaoMap: () async => started.complete(),
      initializeGoogleMap: () async => throw MissingPluginException(),
    );
    await started.future.timeout(const Duration(seconds: 2));
    cache.completeError(StateError('cache unavailable'));
    final scope = await app as ProviderScope;
    final container = ProviderContainer(overrides: scope.overrides);
    addTearDown(container.dispose);
    expect(await container.read(travelListProvider.future), isEmpty);
    expect(container.read(mapRetryProvider(true)), isNull);
    expect(container.read(mapRetryProvider(false)), isNotNull);
    final disabled = container.read(googleCoordCacheProvider);
    await disabled.put('g1', const GeoPoint(1, 2));
    expect(await disabled.get('g1'), isNull);
    expect(await disabled.purgeExpired(), 0);
    await disabled.close();
  });

  testWidgets('앱을 다시 시작하지 않고 돌아와도 만료 좌표만 정리한다', (tester) async {
    var now = DateTime(2026, 8, 1);
    final cache = await GoogleCoordCache.openWith(
      databaseFactoryFfiNoIsolate,
      inMemoryDatabasePath,
      now: () => now,
    );
    addTearDown(cache.close);
    await cache.put('old', const GeoPoint(1, 2));
    now = now.add(const Duration(days: 28));
    await cache.put('fresh', const GeoPoint(3, 4));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          googleCoordCacheProvider.overrideWithValue(cache),
          travelListProvider.overrideWith((_) async => []),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    now = now.add(const Duration(days: 2));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(await cache.purgeExpired(), 0, reason: '복귀 시점에 이미 만료 행을 지웠다');
    expect(await cache.get('fresh'), const GeoPoint(3, 4));
  });

  test(
    'database open failure is fatal so the splash can offer retry',
    () async {
      var kakaoCalled = false;
      await expectLater(
        initializeApp(
          openDatabase: () async => throw StateError('disk I/O error'),
          openCoordCache: openTestCoordCache,
          initializeKakaoMap: () async => kakaoCalled = true,
        ),
        throwsA(isA<StateError>()),
      );
      expect(kakaoCalled, isFalse);
    },
  );
}
