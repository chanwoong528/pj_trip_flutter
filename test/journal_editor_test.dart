import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pj_trip/components/ui/journal_editor.dart';
import 'package:pj_trip/components/ui/photo/photo_day.dart';
import 'package:pj_trip/components/ui/photo/photo_file_image.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/l10n/gen/app_localizations_ko.dart';
import 'package:pj_trip/store/pods_photo.dart';

const _empty = ModelTrip(id: 3, travelId: 1, tripOrder: 3, tripName: '');
const _saved = ModelTrip(
  id: 3,
  travelId: 1,
  tripOrder: 3,
  tripName: '',
  journal: '바다를 보았다.',
  mood: 'happy',
);
const _photo = ModelPhoto(
  id: 'cover',
  tripId: 3,
  filePath: 'photos/cover.jpg',
  sortOrder: 0,
  createdAt: '2026-05-02',
);

Future<void> _open(
  WidgetTester tester, {
  required Future<void> Function(String, String?) onSave,
  ValueChanged<bool>? onResult,
  ModelTrip trip = _empty,
  ModelPhoto? cover,
  bool largeEnglish = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        photoDirectoryProvider.overrideWith(
          (ref) => Completer<Directory>().future,
        ),
      ],
      child: MaterialApp(
        locale: Locale(largeEnglish ? 'en' : 'ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: largeEnglish ? AppTheme.darkTheme : AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(largeEnglish ? 1.7 : 1)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                final result = await showJournalEditor(
                  context,
                  day: PhotoDay(trip: trip, date: DateTime(2026, 5, 2)),
                  onSave: onSave,
                  cover: cover,
                );
                onResult?.call(result);
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  final ko = AppLocalizationsKo();
  final field = find.byType(TextField);
  final save = find.text(ko.save);

  setUpAll(() => initializeDateFormatting('ko'));

  testWidgets('기분을 다시 누르면 해제된다. 공백만 있는 새 글은 저장하지 않는다', (tester) async {
    final writes = <(String, String?)>[];
    bool? result;
    await _open(
      tester,
      cover: _photo,
      onSave: (text, mood) async => writes.add((text, mood)),
      onResult: (value) => result = value,
    );
    expect(find.text(ko.journalPrivate), findsOneWidget);
    expect(
      tester.widget<PhotoFileImage>(find.byType(PhotoFileImage)).relativePath,
      _photo.filePath,
    );
    for (final mood in ['happy', 'calm', 'excited', 'tired', 'wistful']) {
      expect(find.byIcon(journalMoodIcon(mood)), findsOneWidget);
      expect(find.text(journalMoodLabel(ko, mood)), findsOneWidget);
    }
    await tester.enterText(field, '   \n');
    await tester.pump();
    await tester.tap(save);
    expect(writes, isEmpty);
    await tester.tap(find.text(ko.journalMoodCalm));
    await tester.pump();
    await tester.tap(find.text(ko.journalMoodCalm));
    await tester.pump();
    await tester.tap(save);
    expect(writes, isEmpty);
    await tester.tap(find.text(ko.journalMoodExcited));
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(writes, [('', 'excited')]);
    expect(result, isTrue);
  });

  testWidgets('실패해도 수정 내용을 유지하고 재시도 중 중복 저장과 닫기를 막는다', (tester) async {
    final writes = <(String, String?)>[];
    final pending = Completer<void>();
    bool? result;
    await _open(
      tester,
      trip: _saved,
      onResult: (value) => result = value,
      onSave: (text, mood) async {
        writes.add((text, mood));
        if (writes.length == 1) throw StateError('save failed');
        await pending.future;
      },
    );
    expect(tester.widget<TextField>(field).controller!.text, _saved.journal);
    await tester.tap(save);
    expect(writes, isEmpty);
    await tester.tap(find.text(ko.journalMoodWistful));
    await tester.enterText(field, '함께 보낸\n마지막 밤.');
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text(ko.journalSaveFailed), findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, '함께 보낸\n마지막 밤.');
    await tester.tap(save);
    await tester.tap(save);
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(result, isNull);
    expect(writes, [
      ('함께 보낸\n마지막 밤.', 'wistful'),
      ('함께 보낸\n마지막 밤.', 'wistful'),
    ]);
    expect(tester.widget<TextField>(field).readOnly, isTrue);
    pending.complete();
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('수정 후 돌아갈 때 계속 편집 또는 변경 버리기를 고른다', (tester) async {
    bool? result;
    await _open(
      tester,
      onSave: (_, _) async => fail('unexpected save'),
      onResult: (value) => result = value,
    );
    await tester.enterText(field, '언덕 위에서 본 노을');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text(ko.keepEditing));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, '언덕 위에서 본 노을');
    await tester.tap(find.byIcon(CupertinoIcons.xmark));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ko.discardChanges));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('기존 글과 기분을 모두 지울 때는 확인한 뒤 저장한다', (tester) async {
    final writes = <(String, String?)>[];
    await _open(
      tester,
      trip: _saved,
      onSave: (text, mood) async => writes.add((text, mood)),
    );
    await tester.tap(find.text(ko.journalMoodHappy));
    await tester.enterText(field, '');
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text(ko.journalClearTitle), findsOneWidget);
    await tester.tap(find.text(ko.keepEditing));
    await tester.pumpAndSettle();
    expect(writes, isEmpty);
    await tester.tap(save);
    await tester.pumpAndSettle();
    await tester.tap(find.text(ko.delete));
    await tester.pumpAndSettle();
    expect(writes, [('', null)]);
  });

  testWidgets('작은 화면에서 글자를 키우고 키보드를 열어도 긴 글을 저장한다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 600);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);
    String? saved;
    await _open(
      tester,
      largeEnglish: true,
      cover: _photo,
      onSave: (text, _) async {
        saved = text;
      },
    );
    final longText = List.filled(90, 'I walked along the shore.').join('\n');
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    await tester.enterText(field, longText);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, longText);
  });
}
