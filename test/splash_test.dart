import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/screens/screen_splash.dart';

void main() {
  testWidgets('splash waits for startup and honors reduced motion', (
    tester,
  ) async {
    const destination = SizedBox(key: ValueKey('home'));
    final splash = find.byType(CustomPaint);
    for (final skip in [false, true]) {
      final ready = Completer<Widget>();
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: skip),
          child: ScreenSplash(key: ValueKey(skip), nextScreen: ready.future),
        ),
      );
      expect(splash, findsOneWidget);
      if (!skip) {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1800));
        expect(splash, findsOneWidget);
      }
      ready.complete(destination);
      await tester.pump();
      await tester.pump();
      if (!skip) {
        expect(splash, findsOneWidget);
      }
      await tester.pumpAndSettle();
      expect(splash, findsNothing);
      expect(find.byKey(destination.key!), findsOneWidget);
    }
  });
}
