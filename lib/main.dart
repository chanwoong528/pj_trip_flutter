import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart';
import 'package:sqflite/sqflite.dart';

import 'package:pj_trip/config/app_config.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/google_coord_cache.dart';
import 'package:pj_trip/db/photo_repository.dart';
import 'package:pj_trip/db/planning_store.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/launch_record.dart';
import 'package:pj_trip/screens/screen_home.dart';
import 'package:pj_trip/screens/screen_map.dart';
import 'package:pj_trip/screens/screen_splash.dart';
import 'package:pj_trip/store/map_sdk.dart';
import 'package:pj_trip/store/pods_place_view.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:pj_trip/utils/safe_log.dart';

const MethodChannel _iosEnvChannel = MethodChannel('com.moonspace.pj_trip/env');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ScreenSplash(
      loadNextScreen: initializeApp,
      launchRecord: FileLaunchRecord(),
    ),
  );
}

/// 앱을 시작할 준비를 하고 첫 화면을 돌려준다.
///
/// 로컬 DB를 열지 못하는 것만 치명적이다(예외를 그대로 던져 스플래시가 [다시 시도]를 보여 준다).
/// 사진 복구·좌표 캐시·지도 SDK는 서로 기다리지 않는다. 지도 초기화는 실패해도
/// 저장된 일정을 열 수 있고, 해당 지역 지도가 필요한 화면에서 다시 시도할 수 있다.
/// 의존성은 테스트에서 바꿔 끼울 수 있게 인자로 받는다.
Future<Widget> initializeApp({
  Future<Database> Function() openDatabase = AppDatabase.open,
  Future<GoogleCoordCache> Function() openCoordCache = openGoogleCoordCache,
  InitializeMap initializeKakaoMap = initializeKakaoMapSdk,
  InitializeMap initializeGoogleMap = provideGoogleMapsKeyToIOS,
}) async {
  final database = await openDatabase();

  Future<void> recoverPhotos() async {
    try {
      await PhotoRepository(database).recover();
    } catch (error) {
      logErrorSafely('Photo picker recovery failed', error);
    }
  }

  Future<GoogleCoordCache> loadCache() async {
    try {
      return await openCoordCache();
    } catch (error) {
      logErrorSafely('Failed to open the Google coordinate cache', error);
      return const GoogleCoordCache.disabled();
    }
  }

  final (coordCache, kakaoRetry, googleRetry, _) = await (
    loadCache(),
    initializeMapOrRetry(initializeKakaoMap),
    initializeMapOrRetry(initializeGoogleMap),
    recoverPhotos(),
  ).wait;

  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(database),
      planningStoreProvider.overrideWithValue(PlanningStore(database)),
      googleCoordCacheProvider.overrideWithValue(coordCache),
      mapRetryProvider(true).overrideWith((_) => kakaoRetry),
      mapRetryProvider(false).overrideWith((_) => googleRetry),
    ],
    child: const MyApp(),
  );
}

Future<void> initializeKakaoMapSdk() {
  if (AppConfig.kakaoNativeAppKey.trim().isEmpty) {
    throw StateError('Kakao Maps key not configured');
  }
  return KakaoMapSdk.instance.initialize(AppConfig.kakaoNativeAppKey);
}

/// 구글 좌표 캐시를 열고 만료분을 지운다. 실패하면 세션 캐시만 쓴다.
Future<GoogleCoordCache> openGoogleCoordCache() async {
  final cache = await GoogleCoordCache.open();
  try {
    await cache.purgeExpired();
    return cache;
  } catch (_) {
    await cache.close();
    rethrow;
  }
}

/// iOS의 Google Maps SDK는 네이티브(AppDelegate)에서 키를 받아야 한다.
/// Android는 빌드 시 AndroidManifest에 주입되므로 호출하지 않는다.
Future<void> provideGoogleMapsKeyToIOS() async {
  final isIOS = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  if (!isIOS) return;

  if (AppConfig.googleMapsApiKeyIos.trim().isEmpty) {
    throw StateError('Google Maps key not configured');
  }
  await _iosEnvChannel.invokeMethod('setEnvData', {
    'googleMapsApiKey': AppConfig.googleMapsApiKeyIos,
  });
}

class MyApp extends HookConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    useOnAppLifecycleStateChange((_, current) async {
      if (current != AppLifecycleState.resumed) return;
      // 며칠 동안 앱을 종료하지 않고 여행을 이어갈 때도 만료된 좌표를 정리한다.
      try {
        await ref.read(googleCoordCacheProvider).purgeExpired();
      } catch (error) {
        logErrorSafely('Failed to purge expired Google coordinates', error);
      }
    });
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      initialRoute: '/',
      routes: {
        '/': (context) => const ScreenHomeHook(),
        '/map': (context) => const ScreenMapHook(),
      },
    );
  }
}
