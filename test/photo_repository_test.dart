import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/day_pill_row.dart';
import 'package:pj_trip/components/ui/list/list_places.dart';
import 'package:pj_trip/components/ui/photo/photo_jump.dart';
import 'package:pj_trip/components/ui/photo/photo_day.dart';
import 'package:pj_trip/components/ui/photo/photo_day_footer.dart';
import 'package:pj_trip/components/ui/photo/photo_file_image.dart';
import 'package:pj_trip/components/ui/photo/photo_thumbnails.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/photo_repository.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_photo_review.dart';
import 'package:pj_trip/screens/screen_photo_share.dart';
import 'package:pj_trip/screens/screen_photo_viewer.dart';
import 'package:pj_trip/services/photo_platform.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pj_trip/utils/serial_task_queue.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakePlatform extends PhotoPlatform {
  bool failsGallery = false;
  final galleryPaths = <String>[];
  List<XFile> lostFiles = const [];
  Completer<List<XFile>>? pendingPick;

  @override
  Future<void> compress(File input, File output) async {
    await input.copy(output.path);
  }

  @override
  Future<void> saveOriginal(File file) async {
    if (failsGallery) throw StateError('denied');
    galleryPaths.add(file.path);
  }

  @override
  Future<List<XFile>> pick() async => pendingPick?.future ?? const <XFile>[];

  @override
  Future<List<XFile>> lost() async => lostFiles;
}

ModelPhoto _photo(String id) => ModelPhoto(
  id: id,
  tripId: 1,
  filePath: 'photos/$id.jpg',
  sortOrder: 0,
  createdAt: '',
);

ModelPhotoDraft _draft(
  String id, {
  PhotoGalleryState galleryState = PhotoGalleryState.saved,
}) => ModelPhotoDraft(
  id: id,
  tripId: 1,
  source: PhotoSource.camera,
  filePath: 'photos/pending/$id.jpg',
  selection: PhotoDraftSelection.selected,
  galleryState: galleryState,
  sortOrder: 0,
  createdAt: '',
);

/// DB 없이 메모리로 동작하는 저장소(위젯 테스트는 실제 DB 비동기를 기다리지 못한다).
class _MemoryPhotoRepository extends PhotoRepository {
  _MemoryPhotoRepository(super.database);

  final photoList = <ModelPhoto>[];
  @override
  Future<ModelPhoto> label(ModelPhoto photo, int? placeId) async {
    final i = photoList.indexWhere((p) => p.id == photo.id);
    return photoList[i] = photo.withPlace(placeId);
  }

  final draftList = <ModelPhotoDraft>[];
  final confirmed = <String>[];
  final removedDrafts = <String>[];
  String? missingPhoto;

  @override
  Future<List<ModelPhoto>> photos(int tripId) async =>
      photoList.where((photo) => photo.tripId == tripId).toList();

  @override
  Future<List<File>> filesForShare(
    int tripId,
    List<ModelPhoto> selected,
  ) async {
    final files = <File>[];
    for (final photo in selected) {
      if (photo.id == missingPhoto || photo.tripId != tripId) {
        throw PhotoShareUnavailable(photo.id);
      }
      files.add(File('/test/${photo.filePath}'));
    }
    return files;
  }

  @override
  Future<List<ModelPhotoDraft>> drafts(int tripId) async => draftList
      .where((draft) => draft.selection != PhotoDraftSelection.settled)
      .toList();

  @override
  Future<List<ModelPhotoDraft>> unsaved(int tripId) async =>
      draftList.where((draft) => draft.galleryState.isUnsaved).toList();

  @override
  Future<void> setDraftSelected(String draftId, {required bool isSelected}) {
    final index = draftList.indexWhere((draft) => draft.id == draftId);
    final draft = draftList[index];
    draftList[index] = ModelPhotoDraft.fromMap({
      ...draft.toMap(),
      'is_selected': isSelected ? 1 : 0,
    });
    return Future.value();
  }

  @override
  Future<void> confirm(ModelPhotoDraft draft) async {
    confirmed.add(draft.id);
  }

  @override
  Future<void> markSettled(String draftId) async {}

  @override
  Future<void> discard(ModelPhotoDraft draft) async {
    if (draft.galleryState.isUnsaved) throw StateError('unsaved');
    _removeDraft(draft.id);
  }

  @override
  Future<void> deleteUnsavedOriginal(ModelPhotoDraft draft) async =>
      _removeDraft(draft.id);

  void _removeDraft(String draftId) {
    removedDrafts.add(draftId);
    draftList.removeWhere((draft) => draft.id == draftId);
  }
}

/// DB에 없는 일차 ID(외래 키 위반을 일으킨다).
const _missingTripId = 99;

void main() {
  setUpAll(sqfliteFfiInit);
  late Directory dir;
  late Database db;
  late _FakePlatform platform;
  late PhotoRepository repo;
  late TravelRepository travel;
  late File input;
  const place = ModelPlace(
    id: 1,
    tripId: 1,
    placeOrder: 0,
    provider: PlaceProvider.unlinked,
  );
  const day = PhotoDay(
    trip: ModelTrip(
      id: 1,
      travelId: 1,
      tripName: '',
      tripOrder: 1,
      places: [place],
    ),
  );

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('trip_photo_test');
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: AppDatabase.openOptions,
    );
    platform = _FakePlatform();
    repo = PhotoRepository(db, directory: () async => dir, platform: platform);
    travel = TravelRepository(db, photos: repo);
    input = await File('${dir.path}/input.jpg').writeAsBytes([1, 2, 3]);
    await db.insert('travel', {'id': 1});
    for (final id in [1, 2]) {
      await db.insert('trip', {'id': id, 'travelId': 1, 'tripOrder': id});
      await db.insert('place', {
        'id': id,
        'tripId': id,
        'placeOrder': 0,
        'provider': 'unlinked',
      });
    }
  });
  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  Future<ModelPhotoDraft> add() async {
    final draft = await repo.stage(1, input.path, source: PhotoSource.picker);
    await repo.confirm(draft);
    return draft;
  }

  Future<File> cameraShot() async =>
      File('${dir.path}/shot.jpg').writeAsBytes([4, 5, 6]);

  test('v3 data survives schema upgrade', () async {
    final path = '${dir.path}/v3.db';
    final legacy = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE travel(id INTEGER PRIMARY KEY, travelName TEXT, startDate TEXT)',
          );
          await db.execute(
            'CREATE TABLE trip(id INTEGER PRIMARY KEY, travelId INTEGER, tripName TEXT, tripOrder INTEGER)',
          );
          await db.execute(
            '''CREATE TABLE place(id INTEGER PRIMARY KEY, tripId INTEGER, placeOrder INTEGER,
            provider TEXT, providerPlaceId TEXT, userQuery TEXT, userLabel TEXT,
            pinLat REAL, pinLng REAL, pinSource TEXT, memo TEXT, visitTime TEXT)''',
          );
          await db.insert('travel', {'id': 1, 'travelName': 'original'});
          await db.insert('trip', {
            'id': 1,
            'travelId': 1,
            'tripOrder': 1,
            'tripName': 'first',
          });
        },
      ),
    );
    await legacy.close();
    final migrated = await AppDatabase.openWith(databaseFactoryFfi, path);
    try {
      expect((await migrated.query('trip')).single['tripName'], 'first');
      expect(
        (await migrated.query('travel')).single['modifiedAtSeconds'],
        isNull,
      );
      expect(await migrated.query('photo'), isEmpty);
      expect(await migrated.query('photo_draft'), isEmpty);
    } finally {
      await migrated.close();
    }
  });

  test('photos belong to the day only and survive place changes', () async {
    final first = await add();
    final second = await add();
    final pending = await repo.stage(1, input.path, source: PhotoSource.picker);
    expect((await repo.photos(1)).map((photo) => photo.id), [
      first.id,
      second.id,
    ]);
    // 새 사진·초안은 장소를 저장하지 않는다.
    for (final table in ['photo', 'photo_draft']) {
      final rows = await db.query(table, columns: ['place_id']);
      expect(rows.map((row) => row['place_id']), everyElement(isNull));
    }

    await travel.movePlace(1, 2);
    expect(await repo.photos(1), hasLength(2));
    expect((await repo.drafts(1)).single.id, pending.id);
    await travel.deletePlace(1);
    expect(await repo.photos(1), hasLength(2));

    await travel.deleteTrip(1);
    expect(await repo.photos(1), isEmpty);
    expect(await repo.drafts(1), isEmpty);
    expect(await (await repo.file('photos/${first.id}.jpg')).exists(), isFalse);
    expect(await (await repo.file(pending.filePath)).exists(), isFalse);
    await travel.deleteTravel(1);
    expect(await repo.usage(), (count: 0, bytes: 0));
  });

  test('장소 연결은 일차 안에서만 되고 이동이나 삭제로 사진과 방문 상태를 바꾸지 않는다', () async {
    await add();
    final original = (await repo.photos(1)).single;
    await expectLater(repo.label(original, 2), throwsStateError);
    final linked = await repo.label(original, 1);
    expect(linked.placeId, 1);
    expect((await repo.photos(1)).single.placeId, 1);
    expect((await db.query('place', where: 'id=1')).single['visited'], 0);
    await expectLater(repo.label(original, null), throwsStateError);
    final plain = await repo.label(linked, null);
    expect(plain.placeId, isNull);
    await repo.label(plain, 1);
    await travel.movePlace(1, 2);
    expect((await repo.photos(1)).single.placeId, isNull);
    expect(await repo.photos(2), isEmpty);
    await expectLater(repo.label(linked, 1), throwsStateError);
    await travel.movePlace(1, 1);
    expect((await repo.photos(1)).single.placeId, 1);
    await travel.deletePlace(1);
    expect((await repo.photos(1)).single.placeId, isNull);
    expect(await db.query('photo_label'), isEmpty);
    expect(await (await repo.file(original.filePath)).exists(), isTrue);
  });

  test('day photos include legacy photos that still have a place', () async {
    final fresh = await add();
    await db.insert('photo', {
      'id': 'legacy',
      'trip_id': 1,
      'place_id': 1,
      'file_path': 'photos/legacy.jpg',
      'sort_order': 0,
      'created_at': '',
    });
    expect((await repo.photos(1)).map((photo) => photo.id), [
      'legacy',
      fresh.id,
    ]);
  });

  test(
    'sharing resolves confirmed JPEGs in order and rejects stale selections',
    () async {
      await add();
      await add();
      final pending = await repo.stage(
        1,
        input.path,
        source: PhotoSource.picker,
      );
      final selected = await repo.photos(1);
      expect(selected, hasLength(2));
      final files = await repo.filesForShare(1, selected.reversed.toList());
      expect(files.map((file) => file.path), [
        for (final photo in selected.reversed) '${dir.path}/${photo.filePath}',
      ]);
      expect((await repo.drafts(1)).single.id, pending.id);
      final unavailable = throwsA(isA<PhotoShareUnavailable>());
      await expectLater(repo.filesForShare(2, selected), unavailable);
      await db.update(
        'photo',
        {'trip_id': 2},
        where: 'id = ?',
        whereArgs: [selected.first.id],
      );
      await expectLater(repo.filesForShare(1, selected), unavailable);
      expect(await files.last.exists(), isTrue);
    },
  );

  test(
    'a missing or empty file blocks a batch without changing the day',
    () async {
      await add();
      await add();
      final selected = await repo.photos(1);
      final broken = await repo.file(selected.last.filePath);
      final failure = throwsA(
        isA<PhotoShareUnavailable>().having(
          (error) => error.photoId,
          'photoId',
          selected.last.id,
        ),
      );
      await broken.writeAsBytes([]);
      await expectLater(repo.filesForShare(1, selected), failure);
      await broken.delete();
      await expectLater(repo.filesForShare(1, selected), failure);
      expect(await repo.filesForShare(1, [selected.first]), hasLength(1));
      expect(await repo.photos(1), hasLength(2));
    },
  );

  group('A1 discard keeps originals missing from the gallery', () {
    test('discard refuses an unsaved original', () async {
      platform.failsGallery = true;
      final draft = await repo.stage(
        1,
        (await cameraShot()).path,
        source: PhotoSource.camera,
      );
      final unsaved = (await repo.unsaved(1)).single;
      expect(unsaved.galleryState, PhotoGalleryState.failed);
      await expectLater(repo.discard(unsaved), throwsStateError);
      expect(await (await repo.file(draft.filePath)).exists(), isTrue);

      await repo.deleteUnsavedOriginal(unsaved);
      expect(await repo.unsaved(1), isEmpty);
      expect(await (await repo.file(draft.filePath)).exists(), isFalse);
    });

    testWidgets(
      'banner discards saved drafts and asks before deleting unsaved ones',
      (tester) async {
        final memory = _MemoryPhotoRepository(db)
          ..draftList.addAll([
            _draft('saved'),
            _draft('failed', galleryState: PhotoGalleryState.failed),
          ]);
        await tester.pumpWidget(_app(memory, const PhotoDayFooter(day: day)));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();
        expect(memory.removedDrafts, ['saved']);
        expect(find.textContaining('permanently deleted'), findsOneWidget);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(memory.draftList.map((draft) => draft.id), ['failed']);

        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(memory.draftList, isEmpty);
      },
    );
  });

  test('A2 counts unsaved originals for day and travel deletion', () async {
    platform.failsGallery = true;
    await repo.stage(1, (await cameraShot()).path, source: PhotoSource.camera);
    await repo.stage(2, (await cameraShot()).path, source: PhotoSource.camera);
    platform.failsGallery = false;
    await repo.stage(1, (await cameraShot()).path, source: PhotoSource.camera);
    await add();

    expect(await repo.countUnsavedOfTrip(1), 1);
    expect(await repo.countUnsavedOfTrip(2), 1);
    expect(await repo.countUnsavedOfTravel(1), 2);
  });

  group('A3·A9 compression plan', () {
    test('sample size keeps the long edge at or above the target', () {
      expect(PhotoCompressionPlan.sampleSizeFor(1000), 1);
      expect(PhotoCompressionPlan.sampleSizeFor(3199), 1);
      expect(PhotoCompressionPlan.sampleSizeFor(3200), 2);
      expect(PhotoCompressionPlan.sampleSizeFor(12000), 4);
    });

    test('known size targets a 1600 long edge without upscaling', () {
      final large = PhotoCompressionPlan.forSize(4000, 3000);
      expect(large.minWidth, 1200);
      expect(large.minHeight, 1200);
      expect(large.inSampleSize, 2);

      final small = PhotoCompressionPlan.forSize(800, 600);
      expect(small.minWidth, 600);
      expect(small.inSampleSize, 1);
    });

    test('unknown size falls back to min width and height', () {
      expect(PhotoCompressionPlan.fallback.minWidth, photoMaxEdge);
      expect(PhotoCompressionPlan.fallback.minHeight, photoMaxEdge);
      expect(PhotoCompressionPlan.fallback.inSampleSize, 1);
    });
  });

  group('A5 camera shots are never lost', () {
    test('앱 폴더에 접근하지 못해도 촬영 파일을 사진첩에 저장한다', () async {
      final shot = await cameraShot();
      final unavailable = PhotoRepository(
        db,
        directory: () async => throw const FileSystemException(),
        platform: platform,
      );
      await expectLater(
        unavailable.stage(1, shot.path, source: PhotoSource.camera),
        throwsA(isA<FileSystemException>()),
      );
      expect(platform.galleryPaths, [shot.path]);
      expect(await repo.drafts(1), isEmpty);
    });

    test('a staged camera shot is saved to the gallery', () async {
      await repo.stage(
        1,
        (await cameraShot()).path,
        source: PhotoSource.camera,
      );
      expect(platform.galleryPaths, hasLength(1));
      expect(
        (await repo.drafts(1)).single.galleryState,
        PhotoGalleryState.saved,
      );
    });

    test(
      'a failed stage still saves the camera cache to the gallery',
      () async {
        final shot = await cameraShot();
        // 없는 일차라 외래 키가 초안 기록을 거부한다.
        await expectLater(
          repo.stage(_missingTripId, shot.path, source: PhotoSource.camera),
          throwsA(isA<DatabaseException>()),
        );
        expect(platform.galleryPaths, [shot.path]);
        expect(await repo.drafts(_missingTripId), isEmpty);
      },
    );
  });

  group('A6 picker bookkeeping', () {
    test('동시에 다른 일차에서 누른 사진 가져오기는 진행 중인 복구 기록을 덮지 않는다', () async {
      final pending = Completer<List<XFile>>();
      platform.pendingPick = pending;
      final first = repo.pick(1, review: true);
      expect(await repo.pick(2), (succeeded: 0, total: 0));
      final row = (await db.query('photo_picker')).single;
      expect(row['trip_id'], 1);
      expect(row['review'], 1);
      pending.complete([XFile(input.path)]);
      expect(await first, (succeeded: 1, total: 1));
      expect(await db.query('photo_picker'), isEmpty);
      expect(await repo.drafts(1), hasLength(1));
      expect(await repo.drafts(2), isEmpty);
      expect(await repo.pick(2), (succeeded: 1, total: 1));
      expect(await repo.photos(2), hasLength(1));
    });

    test('앱 종료 때 고른 사진은 원래 일차에 복구하고 파일 정리 뒤에도 유지한다', () async {
      await db.insert('photo_picker', {'id': 1, 'trip_id': 2, 'review': 1});
      platform.lostFiles = [XFile(input.path)];
      await repo.recover();
      final draft = (await repo.drafts(2)).single;
      expect(await (await repo.file(draft.filePath)).readAsBytes(), [1, 2, 3]);
      expect(await repo.drafts(1), isEmpty);
      expect(await db.query('photo_picker'), isEmpty);
      await repo.recover();
      expect(await repo.drafts(2), hasLength(1));
    });

    test('사진 정리가 실패해도 삭제한 일차는 다시 나타나지 않고 다음 시작 때 정리한다', () async {
      final draft = await add();
      final photo = await repo.file('photos/${draft.id}.jpg');
      final unavailable = PhotoRepository(
        db,
        directory: () async => throw const FileSystemException(),
        platform: platform,
      );
      await TravelRepository(db, photos: unavailable).deleteTrip(1);
      expect(await db.query('trip', where: 'id = 1'), isEmpty);
      expect(await photo.exists(), isTrue);
      await repo.recover();
      expect(await photo.exists(), isFalse);
    });

    test('a stale picker row does not block importing', () async {
      await db.insert('photo_picker', {'id': 1, 'trip_id': 2, 'review': 0});
      final result = await repo.pick(1);
      expect(result, (succeeded: 0, total: 0));
      expect(await db.query('photo_picker'), isEmpty);
    });

    test('recover always clears the picker row', () async {
      await db.insert('photo_picker', {'id': 1, 'trip_id': 1, 'review': 0});
      await repo.recover();
      expect(await db.query('photo_picker'), isEmpty);
    });
  });

  test('A7 a failed camera task does not block later tasks', () async {
    final queue = SerialTaskQueue(logLabel: 'test');
    final ran = <String>[];
    queue.add(() async => throw StateError('dispose failed'));
    queue.add(() async => ran.add('open'));
    await queue.idle;
    expect(ran, ['open']);
  });

  testWidgets('review starts selected and commits only checked photos', (
    tester,
  ) async {
    final memory = _MemoryPhotoRepository(db)
      ..draftList.addAll([_draft('first'), _draft('second')]);
    await tester.pumpWidget(_app(memory, const ScreenPhotoReview(day: day)));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check), findsNWidgets(2));
    await tester.tap(find.byIcon(Icons.check).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add 1 to day 1'));
    await tester.pumpAndSettle();
    expect(memory.confirmed, ['first']);
  });

  testWidgets('empty day strip has no thumbnails or horizontal list', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        _MemoryPhotoRepository(db),
        const DayPhotoStrip(day: day, photos: []),
      ),
    );
    expect(find.byType(ListView), findsNothing);
    expect(find.byType(Image), findsNothing);
  });

  group('B10·B11 day photo strip in the day panel', () {
    Widget dayPanel(_MemoryPhotoRepository memory, {required bool hasPlace}) {
      return DefaultTabController(
        length: 1,
        child: TabBarView(
          children: [
            ListPlaces(
              footer: const PhotoDayFooter(day: day),
              places: hasPlace
                  ? const [PlaceView(place: place, order: 1)]
                  : const [],
              onTapPlace: (_) => fail('The place row must not open'),
              onReorder: (_, _) {},
              onSearchPlace: () {},
              onManualPin: () {},
            ),
          ],
        ),
      );
    }

    for (final hasPlace in [false, true]) {
      testWidgets(
        'tapping a day thumbnail opens the viewer (place: $hasPlace)',
        (tester) async {
          final memory = _MemoryPhotoRepository(db)
            ..photoList.addAll([_photo('a'), _photo('b')]);
          await tester.pumpWidget(
            _app(memory, dayPanel(memory, hasPlace: hasPlace)),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.bySemanticsLabel('Day 1 photo 2 of 2'));
          await tester.pumpAndSettle();
          expect(find.byType(ScreenPhotoViewer), findsOneWidget);
        },
      );
    }

    testWidgets('place rows show no photo thumbnails', (tester) async {
      final memory = _MemoryPhotoRepository(db)..photoList.add(_photo('a'));
      await tester.pumpWidget(_app(memory, dayPanel(memory, hasPlace: true)));
      await tester.pumpAndSettle();
      // 사진은 일차 사진 줄에만 한 번 보인다.
      final thumbnail = find.bySemanticsLabel('Day 1 photo 1 of 1');
      expect(thumbnail, findsOneWidget);
      expect(
        find.ancestor(of: thumbnail, matching: find.byType(PhotoDayFooter)),
        findsOneWidget,
      );
    });

    testWidgets('strip has a label, screen margin and 72pt rounded tiles', (
      tester,
    ) async {
      final memory = _MemoryPhotoRepository(db)
        ..photoList.addAll([_photo('a'), _photo('b')]);
      await tester.pumpWidget(_app(memory, dayPanel(memory, hasPlace: false)));
      await tester.pumpAndSettle();

      expect(find.text('PHOTOS · 2'), findsOneWidget);
      final firstTile = find.bySemanticsLabel('Day 1 photo 1 of 2');
      expect(tester.getTopLeft(firstTile).dx, AppSpacing.screen);
      expect(
        tester.getSize(firstTile),
        const Size.square(dayPhotoThumbnailSize),
      );
      final clip = tester.widget<ClipRRect>(
        find.descendant(of: firstTile, matching: find.byType(ClipRRect)).first,
      );
      expect(clip.borderRadius, BorderRadius.circular(AppRadius.chip));
    });
  });

  group('day photo sharing', () {
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    setUpAll(() => initializeDateFormatting('ko'));

    void mockShare(
      WidgetTester tester,
      Future<String> Function(MethodCall call) handler,
    ) {
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, handler);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    }

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<_MemoryPhotoRepository> openShare(WidgetTester tester) async {
      final memory = _MemoryPhotoRepository(db)
        ..photoList.addAll([_photo('a'), _photo('b'), _photo('c')])
        ..draftList.add(_draft('pending'));
      await tester.pumpWidget(_app(memory, const PhotoDayFooter(day: day)));
      await tester.pumpAndSettle();
      await tap(tester, find.byTooltip('Share photos'));
      expect(find.byType(ScreenPhotoShare), findsOneWidget);
      expect(find.text('Day 1'), findsOneWidget);
      expect(find.text('Share 3 photos'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsNWidgets(3));
      return memory;
    }

    testWidgets(
      'shares only the checked JPEGs in day order and keeps the selection on cancel',
      (tester) async {
        final calls = <MethodCall>[];
        mockShare(tester, (call) async {
          calls.add(call);
          return '';
        });
        final memory = await openShare(tester);
        await tap(tester, find.bySemanticsLabel('Day 1 photo 2 of 3'));
        await tap(tester, find.bySemanticsLabel('Day 1 photo 1 of 3'));
        await tap(tester, find.bySemanticsLabel('Day 1 photo 1 of 3'));
        expect(calls, isEmpty);
        await tap(tester, find.text('Share 2 photos'));
        expect(calls.single.method, 'share');
        final args = calls.single.arguments as Map;
        expect(args['paths'], ['/test/photos/a.jpg', '/test/photos/c.jpg']);
        expect(args['mimeTypes'], ['image/jpeg', 'image/jpeg']);
        expect(args['text'], isNull);
        expect(args['subject'], isNull);
        expect(args['originWidth'], greaterThan(0));
        expect(args['originHeight'], greaterThan(0));
        expect(find.text('Share 2 photos'), findsOneWidget);
        expect(find.byIcon(Icons.check), findsNWidgets(2));
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(memory.photoList.map((p) => p.id), ['a', 'b', 'c']);
        expect(memory.draftList.single.isSelected, isTrue);
        await tap(tester, find.byTooltip('Share photos'));
        expect(find.text('Share 3 photos'), findsOneWidget);
      },
    );

    testWidgets(
      'none disables sharing, select all restores it and success returns to the day',
      (tester) async {
        final pending = Completer<String>();
        final calls = <MethodCall>[];
        mockShare(tester, (call) {
          calls.add(call);
          return pending.future;
        });
        await openShare(tester);
        await tap(tester, find.text('Deselect all'));
        expect(find.byIcon(Icons.check), findsNothing);
        expect(
          tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
          isNull,
        );
        await tap(tester, find.text('Share 0 photos'));
        expect(calls, isEmpty);
        await tap(tester, find.text('Select all'));
        await tester.tap(find.text('Share 3 photos'));
        await tester.tap(find.text('Share 3 photos'));
        await tester.pump();
        expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
        expect(calls.single.arguments['paths'], hasLength(3));
        pending.complete('shared');
        await tester.pumpAndSettle();
        expect(find.byType(ScreenPhotoShare), findsNothing);
        expect(find.text('PHOTOS · 3'), findsOneWidget);
      },
    );

    testWidgets('a missing photo blocks the entire batch until deselected', (
      tester,
    ) async {
      final calls = <MethodCall>[];
      mockShare(tester, (call) async {
        calls.add(call);
        return '';
      });
      final memory = await openShare(tester);
      memory.missingPhoto = 'c';
      await tap(tester, find.byKey(const ValueKey('a')));
      await tap(tester, find.text('Share 2 photos'));
      expect(find.textContaining('Can’t open photo 3'), findsOneWidget);
      expect(calls, isEmpty);
      await tap(tester, find.byKey(const ValueKey('c')));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Share 1 photo'));
      expect(calls.single.arguments['paths'], ['/test/photos/b.jpg']);
    });

    testWidgets('platform failure keeps the selection available for retry', (
      tester,
    ) async {
      var attempts = 0;
      mockShare(tester, (call) async {
        if (++attempts == 1) throw PlatformException(code: 'failed');
        return 'shared';
      });
      await openShare(tester);
      await tap(tester, find.byKey(const ValueKey('a')));
      await tap(tester, find.text('Share 2 photos'));
      expect(
        find.textContaining('Couldn’t open the share sheet'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.check), findsNWidgets(2));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Share 2 photos'));
      expect(attempts, 2);
      expect(find.byType(ScreenPhotoShare), findsNothing);
    });

    testWidgets(
      'narrow Korean dark mode shows only this day, with a full single photo',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final datedDay = PhotoDay(trip: day.trip, date: DateTime(2026, 6, 12));
        final memory = _MemoryPhotoRepository(db)
          ..photoList.addAll([
            _photo('first'),
            const ModelPhoto(
              id: 'other',
              tripId: 2,
              filePath: 'photos/other.jpg',
              sortOrder: 0,
              createdAt: '',
            ),
          ]);
        await tester.pumpWidget(
          _app(
            memory,
            PhotoDayFooter(day: datedDay, onJournal: () {}),
            locale: const Locale('ko'),
            dark: true,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('PHOTOS · 1'), findsOneWidget);
        expect(find.byTooltip('여행 일기').hitTestable(), findsOneWidget);
        expect(find.byTooltip('사진 넣기').hitTestable(), findsOneWidget);
        await tap(tester, find.byTooltip('사진 공유'));
        expect(find.text('1일차 · 6월 12일'), findsOneWidget);
        expect(find.text('사진 1장 공유하기'), findsOneWidget);
        final preview = tester.widget<PhotoFileImage>(
          find.byType(PhotoFileImage),
        );
        expect(preview.fit, BoxFit.contain);
        expect(preview.relativePath, 'photos/first.jpg');
        await tap(tester, find.bySemanticsLabel('1일차 사진 1/1'));
        expect(find.text('사진 0장 공유하기'), findsOneWidget);
        await tap(tester, find.text('전체 선택'));
        expect(find.text('사진 1장 공유하기'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('the original viewer still shares only the open photo', (
      tester,
    ) async {
      final calls = <MethodCall>[];
      mockShare(tester, (call) async {
        calls.add(call);
        return 'shared';
      });
      final memory = _MemoryPhotoRepository(db)
        ..photoList.addAll([_photo('first'), _photo('second')]);
      await tester.pumpWidget(_app(memory, const PhotoDayFooter(day: day)));
      await tester.pumpAndSettle();
      await tap(tester, find.bySemanticsLabel('Day 1 photo 2 of 2'));
      await tap(tester, find.byTooltip('Share photo'));
      expect(calls.single.arguments['paths'], ['/test/photos/second.jpg']);
      expect(find.byType(ScreenPhotoViewer), findsOneWidget);
    });
  });

  group('UI v4 day panel', () {
    const smallScreen = Size(375, 667);
    const largeTextScale = 1.5;
    const expandedPanelFraction = 0.60;
    const emptyTrip = ModelTrip(id: 1, travelId: 1, tripName: '', tripOrder: 1);
    const emptyDay = PhotoDay(trip: emptyTrip);

    void useScreen(WidgetTester tester, Size size) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    List<PlaceView> manyPlaceViews(int count) => [
      for (var order = 1; order <= count; order++)
        PlaceView(
          place: ModelPlace(
            id: order,
            tripId: 1,
            placeOrder: order - 1,
            provider: PlaceProvider.unlinked,
            userLabel: 'Stop $order',
          ),
          order: order,
        ),
    ];

    /// 지도 화면의 펼친 패널과 같은 구성: 머리, 일차 칩 줄, "사진 N ›", 경계선, 목록.
    Widget expandedPanel({
      required PhotoDay day,
      required List<PlaceView> places,
      required int photoCount,
      required ScrollController controller,
      VoidCallback? onSearchPlace,
      VoidCallback? onManualPin,
    }) {
      return Builder(
        builder: (context) {
          final screenHeight = MediaQuery.sizeOf(context).height;
          return Column(
            children: [
              const Expanded(child: SizedBox.expand()),
              SizedBox(
                height: screenHeight * expandedPanelFraction,
                child: Column(
                  children: [
                    const SizedBox(height: AppSpacing.l),
                    Row(
                      children: [
                        const SizedBox(width: AppSpacing.screen),
                        Expanded(
                          child: Text(
                            'London',
                            style: AppTextStyles.panelTitle,
                          ),
                        ),
                        IconButton(
                          onPressed: () {},
                          icon: const Icon(Icons.expand_more),
                        ),
                      ],
                    ),
                    DayPillRow(
                      trips: [day.trip],
                      selectedIndex: 0,
                      tripLabelOf: (trip) => 'Day ${trip.tripOrder}',
                      tripChipLabelOf: (trip) => 'DAY 0${trip.tripOrder}',
                      onSelected: (_) {},
                      onReselected: () {},
                      onAddDay: () {},
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: PhotoJumpButton(
                        photoCount: photoCount,
                        onPressed: () => scrollToListEnd(controller),
                      ),
                    ),
                    const Divider(height: 1, thickness: 1),
                    Expanded(
                      child: ListPlaces(
                        footer: PhotoDayFooter(day: day),
                        places: places,
                        scrollController: controller,
                        onTapPlace: (_) {},
                        onReorder: (_, _) {},
                        onSearchPlace: onSearchPlace ?? () {},
                        onManualPin: onManualPin ?? () {},
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      );
    }

    Widget withTextScale(double scale, Widget child) {
      return Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child,
        ),
      );
    }

    Finder placeListScrollable() => find
        .descendant(
          of: find.byType(ListPlaces),
          matching: find.byType(Scrollable),
        )
        .first;

    testWidgets(
      'criterion 3: one tap on "Photos N ›" shows the photo section on a 20-place day',
      (tester) async {
        useScreen(tester, smallScreen);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        final memory = _MemoryPhotoRepository(db)
          ..photoList.addAll([for (var i = 0; i < 6; i++) _photo('p$i')]);
        await tester.pumpWidget(
          _app(
            memory,
            expandedPanel(
              day: day,
              places: manyPlaceViews(20),
              photoCount: 6,
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('PHOTOS · 6').hitTestable(), findsNothing);

        await tester.tap(find.text('Photos 6 ›'));
        await tester.pumpAndSettle();

        expect(find.text('PHOTOS · 6').hitTestable(), findsOneWidget);
        expect(find.text('Add photos').hitTestable(), findsOneWidget);
        expect(
          find.bySemanticsLabel('Day 1 photo 1 of 6').hitTestable(),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'criterion 2: empty day with 6 photos and a draft at 1.5x text on a 667pt screen',
      (tester) async {
        useScreen(tester, smallScreen);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        var searchCount = 0;
        var manualPinCount = 0;
        final memory = _MemoryPhotoRepository(db)
          ..photoList.addAll([for (var i = 0; i < 6; i++) _photo('p$i')])
          ..draftList.add(_draft('pending'));
        await tester.pumpWidget(
          _app(
            memory,
            withTextScale(
              largeTextScale,
              expandedPanel(
                day: emptyDay,
                places: const [],
                photoCount: 6,
                controller: controller,
                onSearchPlace: () => searchCount++,
                onManualPin: () => manualPinCount++,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'no overflow');

        for (final label in [
          'Search places',
          'Drop a pin on the map',
          'Add photos',
          'Continue choosing',
          'Discard',
        ]) {
          final target = find.text(label);
          await tester.scrollUntilVisible(
            target,
            40,
            scrollable: placeListScrollable(),
          );
          await tester.pumpAndSettle();
          expect(target.hitTestable(), findsOneWidget, reason: label);
        }
        expect(find.text('1 photo(s) not chosen yet'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Search places'),
          -40,
          scrollable: placeListScrollable(),
        );
        await tester.pumpAndSettle();
        expect(find.text('Search places').hitTestable(), findsOneWidget);
        await tester.tap(find.text('Search places'));
        await tester.scrollUntilVisible(
          find.text('Drop a pin on the map'),
          40,
          scrollable: placeListScrollable(),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Drop a pin on the map').hitTestable(),
          findsOneWidget,
        );
        await tester.tap(find.text('Drop a pin on the map'));
        expect(searchCount, 1);
        expect(manualPinCount, 1);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('empty photo section shows only the header and Add photos', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(_MemoryPhotoRepository(db), const PhotoDayFooter(day: emptyDay)),
      );
      await tester.pumpAndSettle();
      expect(find.text('PHOTOS'), findsOneWidget);
      expect(find.text('Add photos'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.share), findsNothing);
      expect(find.byType(ListView), findsNothing, reason: 'no empty strip');
    });

    testWidgets('recovery state has a sentence and labelled buttons, no ✕', (
      tester,
    ) async {
      final memory = _MemoryPhotoRepository(db)
        ..draftList.addAll([
          _draft('a'),
          _draft('b', galleryState: PhotoGalleryState.failed),
        ]);
      await tester.pumpWidget(_app(memory, const PhotoDayFooter(day: day)));
      await tester.pumpAndSettle();
      expect(find.text('2 photo(s) not chosen yet'), findsOneWidget);
      expect(find.text('1 photo(s) not saved to your library'), findsOneWidget);
      expect(find.text('Continue choosing'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Discard'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.share), findsNothing);
      expect(find.byType(IconButton), findsNothing);
    });

    testWidgets('discarding an unsaved original asks with the shared dialog', (
      tester,
    ) async {
      final memory = _MemoryPhotoRepository(db)
        ..draftList.add(_draft('lost', galleryState: PhotoGalleryState.failed));
      await tester.pumpWidget(_app(memory, const PhotoDayFooter(day: day)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(DialogButtonRow), findsOneWidget);
    });

    testWidgets('review dims unselected photos', (tester) async {
      final memory = _MemoryPhotoRepository(db)
        ..draftList.addAll([_draft('first'), _draft('second')]);
      await tester.pumpWidget(_app(memory, const ScreenPhotoReview(day: day)));
      await tester.pumpAndSettle();
      expect(find.byType(ActionChip), findsNothing);

      await tester.tap(find.byIcon(Icons.check).last);
      await tester.pumpAndSettle();
      final opacities = tester
          .widgetList<Opacity>(find.byType(Opacity))
          .map((widget) => widget.opacity)
          .toList();
      expect(opacities, contains(0.45));
    });

    testWidgets('review has no place button even when the day has places', (
      tester,
    ) async {
      expect(day.trip.places, isNotEmpty);
      final memory = _MemoryPhotoRepository(db)..draftList.add(_draft('only'));
      await tester.pumpWidget(_app(memory, const ScreenPhotoReview(day: day)));
      await tester.pumpAndSettle();
      expect(find.text('Link place'), findsNothing);
      expect(find.byIcon(CupertinoIcons.placemark), findsNothing);
    });

    testWidgets('사진 보기에서 선택한 사진만 연결하고 다시 해제한다', (tester) async {
      final repo = _MemoryPhotoRepository(db)
        ..photoList.addAll([_photo('a'), _photo('b')]);
      await tester.pumpWidget(
        _app(
          repo,
          ScreenPhotoViewer(day: day, photos: repo.photoList, initialIndex: 0),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('photo-tag')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('photo-tag-1')));
      await tester.pumpAndSettle();
      expect(repo.photoList.first.placeId, 1);
      expect(repo.photoList.last.placeId, isNull);
      expect(find.text('Place 1 · Edit'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('photo-tag')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('photo-untag')));
      await tester.pumpAndSettle();
      expect(repo.photoList.first.placeId, isNull);
      expect(find.text('Link a place'), findsOneWidget);
    });

    testWidgets('viewer: day · index title, remove button, no place row', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          _MemoryPhotoRepository(db),
          ScreenPhotoViewer(
            day: day,
            photos: [_photo('a'), _photo('b')],
            initialIndex: 0,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Day 1 · 1/2'), findsOneWidget);
      expect(find.byTooltip('Share photo'), findsOneWidget);
      expect(find.byTooltip('More'), findsNothing);
      expect(find.text('No place'), findsNothing);
      expect(find.text('Place 1'), findsNothing);
      expect(find.byIcon(CupertinoIcons.placemark_fill), findsNothing);

      await tester.tap(find.byTooltip('Remove from day'));
      await tester.pumpAndSettle();
      expect(find.byType(DialogButtonRow), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(PageView), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Day 1 · 2/2'), findsOneWidget);
      expect(find.text('Place 1'), findsNothing);
    });
  });
}

Widget _app(
  PhotoRepository repository,
  Widget home, {
  Locale locale = const Locale('en'),
  bool dark = false,
}) {
  return ProviderScope(
    overrides: [
      photoRepositoryProvider.overrideWithValue(repository),
      photoDirectoryProvider.overrideWith(
        (ref) => Future.value(Directory.systemTemp),
      ),
    ],
    child: MaterialApp(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: home),
    ),
  );
}
