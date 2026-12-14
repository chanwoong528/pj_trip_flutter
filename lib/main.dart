import 'package:pj_trip/db/photo_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import 'package:pj_trip/config/app_config.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/google_coord_cache.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_home.dart';
import 'package:pj_trip/screens/screen_map.dart';
import 'package:pj_trip/screens/screen_splash.dart';
import 'package:pj_trip/store/pods_place_view.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:pj_trip/utils/safe_log.dart';

const MethodChannel _iosEnvChannel = MethodChannel('com.moonspace.pj_trip/env');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ScreenSplash(nextScreen: _initializeApp()));
}

Future<Widget> _initializeApp() async {
  await provideGoogleMapsKeyToIOS();
  final database = await AppDatabase.open();
  try {
    await PhotoRepository(database).recover();
  } catch (error) {
    logErrorSafely('Photo picker recovery failed', error);
  }
  final coordCache = await openGoogleCoordCache();
  await KakaoMapSdk.instance.initialize(AppConfig.kakaoNativeAppKey);

  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(database),
      googleCoordCacheProvider.overrideWithValue(coordCache),
    ],
    child: const MyApp(),
  );
}

/// 구글 좌표 캐시를 열고 만료분을 지운다.
/// 캐시 파일을 열지 못하면 메모리 DB로 대신한다(캐시는 없어도 앱이 동작한다).
Future<GoogleCoordCache> openGoogleCoordCache() async {
  try {
    final cache = await GoogleCoordCache.open();
    await cache.purgeExpired();
    return cache;
  } catch (error) {
    logErrorSafely('Failed to open the Google coordinate cache', error);
    return GoogleCoordCache.openWith(databaseFactory, inMemoryDatabasePath);
  }
}

/// iOS의 Google Maps SDK는 네이티브(AppDelegate)에서 키를 받아야 한다.
/// Android는 빌드 시 AndroidManifest에 주입되므로 호출하지 않는다.
Future<void> provideGoogleMapsKeyToIOS() async {
  final isIOS = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  if (!isIOS) return;

  try {
    await _iosEnvChannel.invokeMethod('setEnvData', {
      'googleMapsApiKey': AppConfig.googleMapsApiKeyIos,
    });
  } on PlatformException catch (error) {
    debugPrint('Failed to pass the Google Maps key to iOS: ${error.code}');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      initialRoute: '/',
      routes: {
        '/': (context) => const ScreenHomeHook(),
        '/map': (context) => const ScreenMapHook(),
      },
    );
  }
}
