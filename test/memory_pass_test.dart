import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/db/photo_repository.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/l10n/gen/app_localizations_ko.dart';
import 'package:pj_trip/screens/screen_memory_pass.dart';
import 'package:pj_trip/services/course_reader.dart';
import 'package:pj_trip/services/memory_pass.dart';
import 'package:pj_trip/store/journal_memories.dart';
import 'package:pj_trip/store/pods_photo.dart';

class _UnavailablePhoto implements PhotoRepository {
  @override
  Future<List<File>> filesForShare(
    int tripId,
    List<ModelPhoto> selected,
  ) async {
    throw PhotoShareUnavailable(selected.single.id);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _memory = JournalMemory(
  travel: ModelTravel(
    id: 3,
    travelName: '비공개 이름',
    placeName: '부산',
    lat: 35.1,
    lng: 129,
    startDate: DateTime(2025, 4, 20),
    modifiedAt: DateTime(2026, 11, 2),
  ),
  date: DateTime(2025, 4, 22),
  photos: const [],
  trip: const ModelTrip(
    id: 1,
    travelId: 3,
    tripName: '비공개 제목',
    tripOrder: 3,
    journal: '비공개 일기',
    mood: 'calm',
    places: [
      ModelPlace(
        id: 1,
        tripId: 1,
        placeOrder: 1,
        userLabel: '부산역',
        provider: PlaceProvider.kakao,
        providerPlaceId: '123',
        userQuery: '비공개 검색',
        visitTime: '13:30',
        memo: '비공개 비밀번호',
        visited: true,
      ),
      ModelPlace(
        id: 2,
        tripId: 1,
        placeOrder: 2,
        userLabel: '방문하지 않은 집',
        provider: PlaceProvider.unlinked,
      ),
      ModelPlace(
        id: 3,
        tripId: 1,
        placeOrder: 3,
        userLabel: '나만 아는 식당',
        provider: PlaceProvider.unlinked,
        visited: true,
      ),
    ],
  ),
);
void main() {
  final l = AppLocalizationsKo();
  test('추억 티켓을 받은 사람은 고른 방문지만 새 하루로 가져올 수 있다', () {
    final course = visitedCourse(_memory, {1, 2, 7}, l);
    final pass = MemoryPass(
      course: course,
      l10n: l,
      date: _memory.date,
      note: '티켓에만 표시',
    );
    final text = pass.courseText(guide: true);
    expect(text, contains('부산역 https://map.kakao.com/link/to/123'));
    expect(text, contains(l.courseGuideLine));
    for (final token in [
      '13:30',
      '2025',
      '2026',
      '비공개',
      '티켓에만',
      '방문하지 않은',
      '식당',
      'calm',
    ]) {
      expect(text, isNot(contains(token)));
    }
    expect(pass.courseText(), isNot(contains(l.courseGuideLine)));
    expect(course.trips.single.journal, isEmpty);
    expect(course.trips.single.places.single.userQuery, isNull);
    final received = readSharedCourse(text);
    expect(received.days.single.number, 1);
    expect(received.stops.single.place.providerPlaceId, '123');
    expect(received.stops.single.time, isNull);
  });

  testWidgets('사진을 못 읽으면 다른 사진으로 보내지 않고 사진 없이 만들기를 직접 고를 수 있다', (t) async {
    final page = JournalMemory(
      travel: _memory.travel,
      trip: _memory.trip,
      date: _memory.date,
      photos: const [
        ModelPhoto(
          id: 'deleted',
          tripId: 1,
          filePath: 'photos/missing.jpg',
          sortOrder: 1,
          createdAt: '',
        ),
      ],
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          photoRepositoryProvider.overrideWith((_) => _UnavailablePhoto()),
          photoDirectoryProvider.overrideWith(
            (_) => Completer<Directory>().future,
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ScreenMemoryPass(memory: page),
        ),
      ),
    );
    await t.pumpAndSettle();
    final button = find.byKey(const ValueKey('memory-share'));
    expect(t.widget<PrimaryButton>(button).onPressed, isNull);
    expect(find.text(l.memoryPassPhotoFailed), findsOneWidget);
    final noPhoto = find.text(l.memoryPassNoPhoto);
    await t.ensureVisible(noPhoto);
    await t.pumpAndSettle();
    await t.tap(noPhoto);
    await t.pumpAndSettle();
    expect(t.widget<PrimaryButton>(button).onPressed, isNotNull);
    expect(find.text(l.memoryPassPhotoFailed), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('사진 유무와 관계없이 1080px PNG를 새로 만들고 원본 파일을 변경하지 않는다', (t) async {
    final course = visitedCourse(_memory, {1, 3}, l);
    await t.runAsync(() async {
      final file = File('assets/images/seoul.jpg');
      final bytes = await file.readAsBytes();
      final photo = await loadPassPhoto(file);
      try {
        for (final image in [null, photo]) {
          final pass = MemoryPass(
            course: course,
            l10n: l,
            photo: image,
            date: _memory.date,
            note: '하루 여행',
          );
          final rendered = await pass.render();
          try {
            expect(rendered.image.width, 1080);
            expect(rendered.image.height, pass.height * 3);
            expect(rendered.png.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
            final codec = await ui.instantiateImageCodec(rendered.png);
            final decoded = (await codec.getNextFrame()).image;
            expect(decoded.width, 1080);
            decoded.dispose();
            codec.dispose();
          } finally {
            rendered.image.dispose();
          }
        }
      } finally {
        photo.dispose();
      }
      expect(await file.readAsBytes(), orderedEquals(bytes));
    });
  });

  testWidgets('추억 티켓은 날짜와 글을 기본으로 빼며 장소를 해제하면 복사할 글도 바뀐다', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    String? clipboard;
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard = call.arguments['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.5)),
            child: child!,
          ),
          home: ScreenMemoryPass(memory: _memory),
        ),
      ),
    );
    await t.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    MemoryPass pass() =>
        (t
                    .widget<CustomPaint>(
                      find.byKey(const ValueKey('memory-preview')),
                    )
                    .painter!
                as MemoryPassPainter)
            .pass;
    expect(pass().date, isNull);
    expect(pass().note, isEmpty);
    expect(find.textContaining('비공개'), findsNothing);
    expect(find.text(l.memoryPassCopy), findsNothing);
    await tap(find.text(l.memoryPassDate));
    expect(pass().date, _memory.date);
    await tap(find.byKey(const ValueKey('memory-place-3')));
    await tap(find.text(l.memoryPassAttach));
    expect(pass().stops.single.userLabel, '부산역');
    await tap(find.text(l.memoryPassCopy));
    expect(clipboard, pass().courseText());
    expect(clipboard, isNot(contains('나만 아는 식당')));
    expect(clipboard, isNot(contains('2025')));
    await tap(find.byKey(const ValueKey('memory-place-1')));
    expect(pass().stops, isEmpty);
    expect(find.text(l.memoryPassCopy), findsNothing);
    expect(t.takeException(), isNull);
  });
}
