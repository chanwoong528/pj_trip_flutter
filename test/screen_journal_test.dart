import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/components/ui/photo/photo_file_image.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_journal.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:pj_trip/store/pods_travel.dart';

class _JournalRepo implements TravelRepository {
  bool visited = false;
  String? cover;
  String journal = '';
  String? mood;
  ModelTravel get travel => ModelTravel(
    id: 1,
    travelName: '서울 산책',
    placeName: '서울',
    lat: 37.57,
    lng: 127.01,
    trips: [
      const ModelTrip(
        id: 9,
        travelId: 1,
        tripOrder: 1,
        tripName: '',
        journal: '첫째 날',
      ),
      ModelTrip(
        id: 20,
        travelId: 1,
        tripOrder: 2,
        tripName: '',
        coverPhotoId: cover,
        journal: journal,
        mood: mood,
        places: [
          ModelPlace(
            id: 30,
            tripId: 20,
            placeOrder: 0,
            provider: PlaceProvider.unlinked,
            userLabel: '서울숲',
            visited: visited,
          ),
        ],
      ),
    ],
  );

  @override
  Future<ModelTravel?> getTravel(int travelId) async => travel;

  @override
  Future<void> setVisited({
    required int tripId,
    required int placeId,
    required bool visited,
  }) async {
    expect((tripId, placeId), (20, 30));
    this.visited = visited;
  }

  @override
  Future<void> saveJournal({
    required int tripId,
    required String journal,
    required String? mood,
  }) async {
    expect(tripId, 20);
    this.journal = journal;
    this.mood = mood;
  }

  @override
  Future<void> setDayCover({
    required int tripId,
    required String? photoId,
  }) async {
    expect(tripId, 20);
    cover = photoId;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_JournalRepo> _show(WidgetTester tester, {bool narrow = false}) async {
  final repo = _JournalRepo();
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = narrow
      ? const Size(320, 568)
      : const Size(390, 940);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        travelRepositoryProvider.overrideWith((_) => repo),
        photoDirectoryProvider.overrideWith(
          (_) => Completer<Directory>().future,
        ),
        dayPhotosProvider(9).overrideWith((_) async => []),
        dayPhotosProvider(20).overrideWith(
          (_) async => [
            for (final n in [1, 2])
              ModelPhoto(
                id: 'p$n',
                tripId: 20,
                filePath: '$n.jpg',
                sortOrder: n,
                createdAt: '',
              ),
          ],
        ),
        for (final id in [9, 20]) ...[
          dayPhotoDraftsProvider(id).overrideWith((_) async => []),
          dayUnsavedPhotosProvider(id).overrideWith((_) async => []),
        ],
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        locale: Locale(narrow ? 'en' : 'ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (ctx, child) => MediaQuery(
          data: MediaQuery.of(
            ctx,
          ).copyWith(textScaler: TextScaler.linear(narrow ? 1.65 : 1)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (ctx) => TextButton(
              onPressed: () => openTravelJournal(ctx, repo.travel, tripId: 20),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('지정 일차에 방문과 기분, 글을 저장하고 다른 날을 넘겨 봐도 유지한다', (tester) async {
    final repo = await _show(tester);
    await tester.tap(find.text('서울숲'));
    await tester.pumpAndSettle();
    expect(repo.visited, isTrue);
    expect(find.text('다녀온 곳 1곳'), findsOneWidget);
    await tester.tap(find.text('일기 쓰기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('행복해요'));
    await tester.enterText(find.byType(TextField), '바람이 좋았다');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect((repo.mood, repo.journal), ('happy', '바람이 좋았다'));
    await tester.fling(find.byType(PageView), const Offset(350, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('첫째 날'), findsOneWidget);
    await tester.tap(find.text('DAY 02'));
    await tester.pumpAndSettle();
    expect(find.text('바람이 좋았다'), findsOneWidget);
    expect(find.text('다녀온 곳 1곳'), findsOneWidget);
  });
  testWidgets('같은 날 사진 중 선택한 대표 사진만 표지에 표시한다', (tester) async {
    final repo = await _show(tester);
    String cover() => tester
        .widgetList<PhotoFileImage>(find.byType(PhotoFileImage))
        .singleWhere((p) => p.decodeWidth == 1080)
        .relativePath;
    expect(cover(), '1.jpg');
    await tester.tap(find.byTooltip('대표 사진 고르기'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cover-p2')));
    await tester.pumpAndSettle();
    expect(repo.cover, 'p2');
    expect(cover(), '2.jpg');
  });
  testWidgets('작은 화면의 큰 글씨에서도 사진과 방문 표시까지 스크롤할 수 있다', (tester) async {
    await _show(tester, narrow: true);
    await tester.ensureVisible(find.text('서울숲'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  test('열려 있던 일기의 저장이 다른 여행에 적용되지 않는다', () async {
    final repo = _JournalRepo();
    final scope = ProviderContainer(
      overrides: [travelRepositoryProvider.overrideWith((_) => repo)],
    );
    addTearDown(scope.dispose);
    final state = scope.read(currentTravelProvider.notifier)
      ..select(repo.travel);
    state.select(
      const ModelTravel(
        id: 5,
        travelName: '다른 여행',
        placeName: '',
        lat: 0,
        lng: 0,
      ),
    );
    await expectLater(state.saveJournal(20, '잘못된 변경', null), throwsStateError);
    expect(repo.journal, isEmpty);
  });
}
