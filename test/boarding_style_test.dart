import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pj_trip/components/ui/custom_text_field.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_travel.dart';
import 'package:pj_trip/store/map_sdk.dart';

void _expectContrast(Color text, Color paper) {
  final a = text.computeLuminance();
  final b = paper.computeLuminance();
  final ratio = (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
  expect(ratio, greaterThanOrEqualTo(4.5), reason: '$text on $paper');
}

void main() {
  testWidgets(
    '여행지 검색 안내와 입력 줄이 지우기 버튼 유무에 관계없이 양쪽 아이콘과 정렬된다',
    (tester) async {
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [mapRetryProvider(true).overrideWith((_) => () async {})],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('ko'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const ScreenTravelHook(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final center = tester.getCenter(find.byIcon(CupertinoIcons.search)).dy;
      final centered = closeTo(center, 1);
      final hint = find.text('어디로 떠나시나요?');
      expect(
        tester.getCenter(find.byIcon(CupertinoIcons.chevron_back)).dy,
        centered,
      );
      expect(tester.getCenter(hint).dy, centered);

      final field = find.byType(TextField);
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(tester.getCenter(hint).dy, centered);
      await tester.enterText(field, '런던');
      await tester.pumpAndSettle();
      final clear = find.byIcon(CupertinoIcons.xmark_circle_fill);
      expect(tester.getCenter(clear).dy, centered);
      final input = tester.state<EditableTextState>(find.byType(EditableText));
      final editable = input.renderEditable;
      final lineCenter = editable.localToGlobal(
        Offset(0, editable.preferredLineHeight / 2),
      );
      expect(lineCenter.dy, centered);
      await tester.tap(clear);
      await tester.pumpAndSettle();
      expect(tester.getCenter(hint).dy, centered);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('지도 검색창의 긴 안내만 폭에 맞추고 입력 글자와 읽기 정보는 유지한다', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final semantics = tester.ensureSemantics();
    const hint = 'Where do you want to go?';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Builder(
              builder: (context) => SizedBox(
                width: 212,
                height: CustomTextField.floatingHeight(context),
                child: CustomTextField(
                  controller: controller,
                  hintText: hint,
                  isFilled: false,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final label = find.text(hint);
    expect(
      tester.renderObject<RenderParagraph>(label).didExceedMaxLines,
      isFalse,
    );
    final field = find.byType(TextField);
    expect(
      tester.getRect(label).right,
      lessThanOrEqualTo(tester.getRect(field).right),
    );
    expect(tester.getCenter(label).dy, closeTo(tester.getCenter(field).dy, 2));
    expect(find.bySemanticsLabel(hint), findsOneWidget);
    semantics.dispose();
    await tester.enterText(field, 'Seoul');
    await tester.pumpAndSettle();
    final input = tester.state<EditableTextState>(find.byType(EditableText));
    expect(
      input.renderEditable.textScaler.scale(input.widget.style.fontSize!),
      32,
    );
    final editable = input.renderEditable;
    final bounds = tester.getRect(field);
    final top = editable.localToGlobal(Offset.zero).dy;
    expect(top, greaterThanOrEqualTo(bounds.top));
    expect(
      top + editable.preferredLineHeight,
      lessThanOrEqualTo(bounds.bottom),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('영어 큰 글자에서 기간 라벨은 한 줄에 두고 조절부만 아래에 배치한다', (tester) async {
    int? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: SizedBox(
              width: 280,
              child: TripDaysStepper(
                dayCount: 30,
                onChanged: (n) => selected = n,
              ),
            ),
          ),
        ),
      ),
    );
    final label = tester.getRect(find.text('Duration'));
    final minus = find.byIcon(Icons.remove_rounded);
    expect(label.height, lessThan(50));
    expect(tester.getRect(minus).top, greaterThanOrEqualTo(label.bottom));
    expect(
      tester.getCenter(minus).dy,
      closeTo(tester.getCenter(find.byIcon(Icons.add_rounded)).dy, 0.5),
    );
    await tester.tap(minus);
    expect(selected, 29);
    expect(tester.takeException(), isNull);
  });

  for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
    final colors = theme.extension<AppColors>()!;
    final mode = theme.brightness.name;
    test('$mode · 작은 글씨와 버튼의 명암비를 유지한다', () {
      for (final paper in [
        colors.bg,
        colors.ticket,
        colors.bgDeep,
        colors.coralWeak,
      ]) {
        for (final text in [colors.ink, colors.inkSub, colors.inkMuted]) {
          _expectContrast(text, paper);
        }
      }
      _expectContrast(colors.coralText, colors.bg);
      _expectContrast(colors.coralText, colors.ticket);
      _expectContrast(colors.coralText, colors.coralWeak);
      for (final button in [
        AppButtonStyles.primary(colors),
        AppButtonStyles.weak(colors),
        AppButtonStyles.weakSmall(colors),
        AppButtonStyles.danger(colors),
      ]) {
        _expectContrast(
          button.foregroundColor!.resolve({})!,
          button.backgroundColor!.resolve({})!,
        );
      }
      _expectContrast(
        theme.snackBarTheme.actionTextColor!,
        theme.snackBarTheme.backgroundColor!,
      );
    });
    test('$mode · 모든 탑승권 색 띠에서 제목과 바코드가 읽힌다', () {
      final headers = theme.brightness == Brightness.dark
          ? AppPalette.ticketHeadersDark
          : AppPalette.ticketHeadersLight;
      for (final header in headers) {
        for (final color in colors.ticketHeader(header).colors) {
          _expectContrast(colors.onInk, color);
        }
      }
    });
  }
}
