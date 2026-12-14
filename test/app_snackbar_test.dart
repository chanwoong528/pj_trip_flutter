import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';

void main() {
  testWidgets('취소 동작이 있는 스낵바도 정해진 시간이 지나면 닫힌다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppSnackBar(
                context,
                '3일차에 담았어요',
                action: SnackBarAction(label: '취소', onPressed: () {}),
              ),
              child: const Text('담기'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('담기'));
    await tester.pumpAndSettle();
    expect(find.text('3일차에 담았어요'), findsOneWidget);

    await tester.pump(appSnackBarDuration);
    await tester.pumpAndSettle();
    expect(find.text('3일차에 담았어요'), findsNothing);
  });
}
