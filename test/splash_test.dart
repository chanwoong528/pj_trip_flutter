import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/l10n/gen/app_localizations_en.dart';
import 'package:pj_trip/screens/launch_record.dart';
import 'package:pj_trip/screens/screen_splash.dart';
import 'package:pj_trip/screens/screen_startup_failure.dart';

class _FakeLaunchRecord implements LaunchRecord {
  _FakeLaunchRecord({required this.isFirst});

  bool isFirst;
  int markCount = 0;

  @override
  Future<bool> isFirstLaunch() async => isFirst;

  @override
  Future<void> markLaunched() async {
    markCount += 1;
    isFirst = false;
  }
}

const _home = ColoredBox(key: ValueKey('home'), color: AppPalette.paper);
final _splash = find.byType(CustomPaint);
final _homeFinder = find.byKey(_home.key!);

Widget _buildSplash({
  required Future<Widget> Function() load,
  required LaunchRecord record,
  bool disableAnimations = false,
  Key? key,
}) {
  return MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: ScreenSplash(key: key, loadNextScreen: load, launchRecord: record),
  );
}

Duration _total(SplashTiming timing) => timing.flightWithHold + timing.fade;

/// 애니메이션은 정확히 끝 시각이 아니라 그 다음 프레임에 완료 상태가 된다.
const _frame = Duration(milliseconds: 16);

void main() {
  testWidgets('splash waits for startup and honors reduced motion', (
    tester,
  ) async {
    for (final skip in [false, true]) {
      final ready = Completer<Widget>();
      await tester.pumpWidget(
        _buildSplash(
          key: ValueKey(skip),
          load: () => ready.future,
          record: _FakeLaunchRecord(isFirst: true),
          disableAnimations: skip,
        ),
      );
      expect(_splash, findsOneWidget);
      if (!skip) {
        await tester.pump();
        await tester.pump(SplashTiming.full.flightWithHold);
        expect(_splash, findsOneWidget);
      }
      ready.complete(_home);
      await tester.pump();
      await tester.pump();
      if (!skip) {
        expect(_splash, findsOneWidget);
      }
      await tester.pumpAndSettle();
      expect(_splash, findsNothing);
      expect(_homeFinder, findsOneWidget);
    }
  });

  testWidgets('first launch plays the full flight and records the launch', (
    tester,
  ) async {
    final record = _FakeLaunchRecord(isFirst: true);
    await tester.pumpWidget(
      _buildSplash(load: () async => _home, record: record),
    );
    await tester.pump();
    await tester.pump(_total(SplashTiming.short));
    expect(_splash, findsOneWidget, reason: 'full flight is still running');

    await tester.pumpAndSettle();
    expect(_splash, findsNothing);
    expect(_homeFinder, findsOneWidget);
    expect(record.markCount, 1);
  });

  testWidgets('later launches use the short splash', (tester) async {
    final record = _FakeLaunchRecord(isFirst: false);
    await tester.pumpWidget(
      _buildSplash(load: () async => _home, record: record),
    );
    await tester.pump();
    await tester.pump(SplashTiming.short.flightWithHold + _frame);
    await tester.pump();
    await tester.pump(SplashTiming.short.fade + _frame);
    expect(_splash, findsNothing);
    expect(_homeFinder, findsOneWidget);
    expect(
      _total(SplashTiming.short),
      lessThan(const Duration(milliseconds: 700)),
    );
  });

  testWidgets('later launches move on as soon as slow startup finishes', (
    tester,
  ) async {
    final ready = Completer<Widget>();
    await tester.pumpWidget(
      _buildSplash(
        load: () => ready.future,
        record: _FakeLaunchRecord(isFirst: false),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(_splash, findsOneWidget);

    ready.complete(_home);
    await tester.pump();
    await tester.pump();
    // 페이드가 시작되면 다음 화면을 바로 만질 수 있다.
    expect(_splash, findsOneWidget);
    expect(_homeFinder.hitTestable(), findsOneWidget);
    await tester.pump(SplashTiming.short.fade + _frame);
    expect(_splash, findsNothing);
  });

  testWidgets('startup failure shows retry, and a successful retry opens home', (
    tester,
  ) async {
    final record = _FakeLaunchRecord(isFirst: false);
    var attempts = 0;
    Future<Widget> load() async {
      attempts += 1;
      if (attempts < 3) throw StateError('database is locked');
      return _home;
    }

    await tester.pumpWidget(_buildSplash(load: load, record: record));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isA<StateError>());

    final l10n = AppLocalizationsEn();
    expect(find.byType(ScreenStartupFailure), findsOneWidget);
    expect(find.text(l10n.startupFailedTitle), findsOneWidget);
    expect(record.markCount, 0);

    // 두 번째 시도도 실패하면 같은 화면에 남고 버튼은 다시 눌린다.
    await tester.tap(find.text(l10n.startupRetry));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isA<StateError>());
    expect(find.byType(ScreenStartupFailure), findsOneWidget);

    await tester.tap(find.text(l10n.startupRetry));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ScreenStartupFailure), findsNothing);
    expect(_homeFinder, findsOneWidget);
    expect(attempts, 3);
    expect(record.markCount, 1);
  });

  testWidgets('startup failure screen supports dark mode', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(ScreenStartupFailure(onRetry: () async {}));
    await tester.pumpAndSettle();
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    final context = tester.element(find.byType(Scaffold));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(scaffold.backgroundColor, isNot(AppPalette.paper));
    expect(
      tester.getSize(find.byType(ElevatedButton)).height,
      greaterThanOrEqualTo(AppSizes.touchTarget),
    );
  });
}
