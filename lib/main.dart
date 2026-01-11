import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

import 'screens/screen_home.dart';
import 'screens/screen_map.dart';
import 'screens/screen_search.dart';
import 'screens/screen_travel.dart';

import 'services/service_location.dart';
import 'db/service_db.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pj_trip/constant/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized(); // runApp 실행 이전이면 필요
  await dotenv.load(fileName: ".env");
  // iOS로 환경변수 전달
  await sendEnvToIOS();

  final database = await ServiceDB.getDatabase();
  await ServiceDB.initTables(database);

  await FlutterNaverMap().init(
    clientId: dotenv.env['NAVER_MAP_CLIENT_KEY'],
    onAuthFailed: (ex) {
      switch (ex) {
        case NQuotaExceededException(:final message):
          debugPrint("사용량 초과 (message: $message)");
          break;
        case NUnauthorizedClientException() ||
            NClientUnspecifiedException() ||
            NAnotherAuthFailedException():
          debugPrint("인증 실패: $ex");
          break;
      }
    },
  );

  ServiceLocation serviceLocation = ServiceLocation();

  try {
    Position position = await serviceLocation.getCurrentPosition();
    debugPrint("position: ${position.latitude}, ${position.longitude}");
  } catch (e) {
    debugPrint("Location permission denied or error: $e");
    // Default to Google Maps when permission denied
  }

  runApp(ProviderScope(child: MyApp()));
}

// iOS로 환경변수 전달하는 함수
Future<void> sendEnvToIOS() async {
  try {
    const platform = MethodChannel('com.moonspace.pj_trip/env');

    final envData = {
      'googleMapsApiKey': dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '',
      'naverMapClientKey': dotenv.env['NAVER_MAP_CLIENT_KEY'] ?? '',
      'naverMapClientSecret': dotenv.env['NAVER_MAP_CLIENT_SECRET'] ?? '',
    };

    await platform.invokeMethod('setEnvData', envData);
    debugPrint('환경변수가 iOS로 전달되었습니다.');
  } catch (e) {
    debugPrint('iOS 환경변수 전달 중 오류: $e');
  }
}

bool isSouthKorea(double latitude, double longitude) {
  return latitude > 33 && latitude < 38.5 && longitude > 124 && longitude < 132;
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trip Scheduler',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark, // Default to Dark Mode as requested
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'), // English
        Locale('ko'), // Korean
      ],
      initialRoute: '/',
      routes: {
        '/': (context) => const ScreenHomeHook(),
        '/map': (context) => const ScreenMapHook(),
        '/search': (context) => const ScreenSearchHook(),
        '/travel': (context) => const ScreenTravelHook(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/search') {
          return PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                ScreenSearchHook(tripId: settings.arguments as int),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return child;
                },
            transitionDuration: Duration.zero,
          );
        }
        return null;
      },
    );
  }
}
