import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as path_lib;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/services/photo_platform.dart';
import 'package:pj_trip/utils/safe_log.dart';

/// 사진 ID의 바이트 수(16바이트 = 32자리 16진수).
const _photoIdBytes = 16;
const _byteRange = 256;
const _hexRadix = 16;
const _hexDigitsPerByte = 2;

/// Android 피커 복구 정보는 한 행(id=1)만 둔다.
const _pickerRowId = 1;

const _photosFolder = 'photos';
const _pendingFolder = 'photos/pending';
const _reviewCopySuffix = '.review.jpg';
const _cameraHintKey = 'cameraHint';

/// 앱이 가진 사진의 개수와 바이트.
typedef PhotoUsage = ({int count, int bytes});

/// 여러 장을 처리한 결과. [total] 중 [succeeded]장이 성공했다.
typedef PhotoBatchResult = ({int succeeded, int total});

/// 공유 직전에 일차에서 빠졌거나 사본 파일을 찾을 수 없는 사진.
class PhotoShareUnavailable implements Exception {
  const PhotoShareUnavailable(this.photoId);

  final String photoId;
}

/// 일차 사진(확정 사진·초안)과 그 파일을 다룬다. 화면은 DB를 직접 만지지 않는다.
///
/// 파일 경로는 모두 앱 문서 폴더 기준 상대 경로다. 테스트는 [directory]를 바꿔 끼운다.
class PhotoRepository {
  PhotoRepository(
    this._database, {
    this.directory = getApplicationDocumentsDirectory,
    this.platform = const PhotoPlatform(),
  });

  final Database _database;
  final Future<Directory> Function() directory;
  final PhotoPlatform platform;
  static final _random = Random.secure();
  bool _picking = false;

  // ---------------------------------------------------------------- 파일

  Future<File> file(String relativePath) async =>
      File(path_lib.join((await directory()).path, relativePath));

  /// DB가 더는 가리키지 않는 파일만 정리한다. 이미 저장한 일정 변경은 유지하고
  /// 지금 지울 수 없는 파일은 다음 실행의 고아 파일 정리에서 다시 처리한다.
  Future<void> removeFiles(Iterable<String> relativePaths) async {
    if (relativePaths.isEmpty) return;
    final Directory base;
    try {
      base = await directory();
    } catch (error) {
      logErrorSafely('Photo directory unavailable during cleanup', error);
      return;
    }
    for (final relativePath in relativePaths) {
      try {
        final target = File(path_lib.join(base.path, relativePath));
        if (await target.exists()) await target.delete();
      } on FileSystemException catch (error) {
        logErrorSafely('Failed to remove an unused photo', error);
      }
    }
  }

  // ---------------------------------------------------------------- 조회

  /// 그 일차의 모든 사진(추가 순서). 예전에 장소가 붙은 사진도 함께 보여 준다.
  Future<List<ModelPhoto>> photos(int tripId) async {
    return readPhotos(_database, tripId: tripId);
  }

  // 장소를 다른 날로 옮기면 표시하지 않고, 실행 취소하면 다시 보인다.
  static const _withPlace = '''SELECT f.id, f.trip_id, f.file_path,
    f.sort_order, f.created_at, p.id AS taggedPlace
    FROM photo f LEFT JOIN photo_label x ON f.id = x.photoId
    LEFT JOIN place p ON p.id = x.placeId AND p.tripId = f.trip_id''';

  static Future<List<ModelPhoto>> readPhotos(
    DatabaseExecutor db, {
    int? tripId,
  }) async {
    final rows = await db.rawQuery(
      '$_withPlace ${tripId == null ? '' : 'WHERE f.trip_id = ?'} '
      'ORDER BY f.trip_id, f.sort_order, f.id',
      [if (tripId != null) tripId],
    );
    return rows.map(ModelPhoto.fromMap).toList();
  }

  Future<ModelPhoto> label(ModelPhoto photo, int? placeId) =>
      _database.transaction((txn) async {
        final rows = await txn.rawQuery(
          '$_withPlace WHERE f.trip_id = ? AND f.id = ?',
          [photo.tripId, photo.id],
        );
        if (rows.isEmpty || rows.single['taggedPlace'] != photo.placeId) {
          throw StateError('Photo or label changed.');
        }
        if (placeId == null) {
          await txn.delete(
            'photo_label',
            where: 'photoId = ?',
            whereArgs: [photo.id],
          );
        } else {
          final place = await txn.query(
            'place',
            columns: ['id'],
            where: 'id = ? AND tripId = ?',
            whereArgs: [placeId, photo.tripId],
          );
          if (place.isEmpty) throw StateError('Place changed days.');
          await txn.insert('photo_label', {
            'photoId': photo.id,
            'placeId': placeId,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
        return photo.withPlace(placeId);
      });

  /// 화면에서 고른 확정 사진만 그 순서대로 넘긴다. 한 장이라도 빠지면
  /// 나머지만 공유하지 않고 사용자가 선택을 바꿀 수 있게 한다.
  Future<List<File>> filesForShare(
    int tripId,
    List<ModelPhoto> selected,
  ) async {
    final current = {
      for (final photo in await photos(tripId)) photo.id: photo.filePath,
    };
    final root = await directory();
    final files = <File>[];
    for (final photo in selected) {
      final path = photo.filePath;
      if (photo.tripId != tripId ||
          current[photo.id] != path ||
          path_lib.dirname(path) != _photosFolder) {
        throw PhotoShareUnavailable(photo.id);
      }
      final copy = File(path_lib.join(root.path, path));
      final stat = await copy.stat();
      if (stat.type != FileSystemEntityType.file || stat.size == 0) {
        throw PhotoShareUnavailable(photo.id);
      }
      files.add(copy);
    }
    return files;
  }

  /// 선택 목록에 보일 초안(선택·해제 상태).
  Future<List<ModelPhotoDraft>> drafts(int tripId) async {
    final rows = await _database.query(
      'photo_draft',
      where: 'trip_id = ? AND is_selected >= ?',
      whereArgs: [tripId, PhotoDraftSelection.unselected.dbValue],
      orderBy: 'sort_order, id',
    );
    return rows.map(ModelPhotoDraft.fromMap).toList();
  }

  /// 사진첩에 저장되지 않아 앱 파일이 유일한 원본인 초안.
  Future<List<ModelPhotoDraft>> unsaved(int tripId) async {
    final rows = await _database.query(
      'photo_draft',
      where: "trip_id = ? AND gallery_state IN ('pending', 'failed')",
      whereArgs: [tripId],
      orderBy: 'sort_order, id',
    );
    return rows.map(ModelPhotoDraft.fromMap).toList();
  }

  /// 일차를 지우면 함께 사라질, 사진첩에 없는 원본 수.
  Future<int> countUnsavedOfTrip(int tripId) =>
      _countUnsaved('trip_id = ?', [tripId]);

  /// 여행을 지우면 함께 사라질, 사진첩에 없는 원본 수.
  Future<int> countUnsavedOfTravel(int travelId) => _countUnsaved(
    'trip_id IN (SELECT id FROM trip WHERE travelId = ?)',
    [travelId],
  );

  Future<int> _countUnsaved(String condition, List<Object?> args) async {
    final count = Sqflite.firstIntValue(
      await _database.rawQuery(
        "SELECT COUNT(*) FROM photo_draft WHERE gallery_state IN ('pending', 'failed') AND $condition",
        args,
      ),
    );
    return count ?? 0;
  }

  Future<PhotoUsage> usage() async {
    final root = await _photosRoot();
    var count = 0;
    var bytes = 0;
    if (await root.exists()) {
      await for (final entity in root.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is! File) continue;
        count++;
        bytes += await entity.length();
      }
    }
    return (count: count, bytes: bytes);
  }

  // ---------------------------------------------------------------- 수정

  Future<void> setDraftSelected(String draftId, {required bool isSelected}) =>
      _updateDraft(draftId, {
        'is_selected':
            (isSelected
                    ? PhotoDraftSelection.selected
                    : PhotoDraftSelection.unselected)
                .dbValue,
      });

  /// 확정에서 빠졌지만 사진첩 저장이 끝나지 않아 원본은 남겨 두는 초안.
  Future<void> markSettled(String draftId) => _updateDraft(draftId, {
    'is_selected': PhotoDraftSelection.settled.dbValue,
  });

  Future<void> _updateDraft(String draftId, Map<String, Object?> values) async {
    await _database.update(
      'photo_draft',
      values,
      where: 'id = ?',
      whereArgs: [draftId],
    );
  }

  // ---------------------------------------------------------------- 초안

  /// [sourcePath]를 `photos/pending/`에 복사하고 초안을 기록한다.
  ///
  /// 카메라 사진은 이어서 사진첩에 저장한다. 복사·기록이 실패해도 방금 찍은 사진이
  /// 사라지지 않도록, 카메라 캐시 파일로 사진첩 저장을 한 번 시도한 뒤 오류를 던진다.
  Future<ModelPhotoDraft> stage(
    int tripId,
    String sourcePath, {
    required PhotoSource source,
  }) async {
    final isCamera = source == PhotoSource.camera;
    final id = _newPhotoId();
    final now = DateTime.now();
    final draft = ModelPhotoDraft(
      id: id,
      tripId: tripId,
      source: source,
      filePath: '$_pendingFolder/$id${path_lib.extension(sourcePath)}',
      selection: PhotoDraftSelection.selected,
      galleryState: isCamera
          ? PhotoGalleryState.pending
          : PhotoGalleryState.notNeeded,
      sortOrder: now.microsecondsSinceEpoch,
      createdAt: now.toUtc().toIso8601String(),
    );
    try {
      final target = await file(draft.filePath);
      await target.parent.create(recursive: true);
      await File(sourcePath).copy(target.path);
      await _database.insert('photo_draft', draft.toMap());
    } catch (_) {
      if (isCamera) await _saveCameraCacheToGallery(sourcePath);
      await removeFiles([draft.filePath]);
      rethrow;
    }
    if (!isCamera) return draft;

    await _deleteCameraCache(sourcePath);
    await saveGallery(draft);
    return draft;
  }

  Future<void> _saveCameraCacheToGallery(String cachePath) async {
    try {
      await platform.saveOriginal(File(cachePath));
    } catch (error) {
      logErrorSafely('Failed to save the camera cache to the gallery', error);
    }
  }

  Future<void> _deleteCameraCache(String cachePath) async {
    try {
      await File(cachePath).delete();
    } on FileSystemException {
      // 카메라 캐시일 뿐이라 지우지 못해도 된다.
    }
  }

  Future<bool> get needsCameraHint async => (await _database.query(
    'photo_setting',
    where: 'key = ?',
    whereArgs: [_cameraHintKey],
  )).isEmpty;

  Future<void> acknowledgeCameraHint() async {
    await _database.insert('photo_setting', {
      'key': _cameraHintKey,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  /// 원본을 사진첩에 저장하고 결과를 기록한다.
  ///
  /// 재시도로 저장에 성공하면 큰 원본은 지운다. 아직 고르는 중인 초안은 선택 목록에
  /// 보여 줄 JPEG 사본을 남긴다.
  Future<void> saveGallery(
    ModelPhotoDraft draft, {
    bool isRetry = false,
  }) async {
    final original = await file(draft.filePath);
    final isSettled = draft.selection == PhotoDraftSelection.settled;
    final reviewCopyPath = isRetry && !isSettled
        ? '$_pendingFolder/${draft.id}$_reviewCopySuffix'
        : null;
    if (reviewCopyPath != null) {
      await platform.compress(original, await file(reviewCopyPath));
    }
    try {
      await platform.saveOriginal(original);
    } catch (error) {
      logErrorSafely('Failed to save a photo to the gallery', error);
      if (reviewCopyPath != null) await removeFiles([reviewCopyPath]);
      await _updateDraft(draft.id, {
        'gallery_state': PhotoGalleryState.failed.name,
      });
      return;
    }
    await _updateDraft(draft.id, {
      'gallery_state': PhotoGalleryState.saved.name,
      'file_path': ?reviewCopyPath,
    });
    if (reviewCopyPath != null) await removeFiles([draft.filePath]);
    if (isSettled) {
      await _deleteDraft(draft.id, reviewCopyPath ?? draft.filePath);
    }
  }

  /// 사진첩에 원본이 있는(또는 필요 없는) 초안만 버린다. 앱 파일만 지운다.
  ///
  /// 사진첩에 없는 원본은 [deleteUnsavedOriginal]로 따로 확인을 받고 지운다.
  Future<void> discard(ModelPhotoDraft draft) async {
    if (draft.galleryState.isUnsaved) {
      throw StateError('An unsaved original needs explicit confirmation.');
    }
    await _deleteDraft(draft.id, draft.filePath);
  }

  /// 사진첩에 없는 원본을 영구히 지운다. 사용자 확인을 받은 뒤에만 부른다.
  Future<void> deleteUnsavedOriginal(ModelPhotoDraft draft) =>
      _deleteDraft(draft.id, draft.filePath);

  Future<void> _deleteDraft(String draftId, String relativePath) async {
    await _database.delete(
      'photo_draft',
      where: 'id = ?',
      whereArgs: [draftId],
    );
    await removeFiles([relativePath]);
  }

  // ---------------------------------------------------------------- 확정

  /// 초안을 긴 변 [photoMaxEdge] JPEG 사본으로 만들어 일차 사진으로 확정한다.
  /// 같은 ID로 다시 불러도 사진이 두 장이 되지 않는다.
  Future<void> confirm(ModelPhotoDraft draft) async {
    if (await _photoExists(draft.id)) return;

    final photoPath = '$_photosFolder/${draft.id}.jpg';
    final target = await file(photoPath);
    final staged = File('${target.path}.tmp.jpg');
    try {
      final source = await file(draft.filePath);
      if (source.path.endsWith(_reviewCopySuffix)) {
        await source.copy(staged.path);
      } else {
        await platform.compress(source, staged);
      }
      await staged.rename(target.path);
      final keepsOriginal = await _database.transaction(
        (txn) => _moveDraftToPhoto(txn, draft.id, photoPath),
      );
      if (!keepsOriginal) await removeFiles([draft.filePath]);
    } catch (_) {
      if (!await _photoExists(draft.id)) await removeFiles([photoPath]);
      rethrow;
    } finally {
      if (await staged.exists()) await staged.delete();
    }
  }

  /// 초안을 사진 행으로 옮긴다. 사진첩에 아직 없는 원본이면 초안을 남기고 true를 돌려준다.
  Future<bool> _moveDraftToPhoto(
    Transaction txn,
    String draftId,
    String photoPath,
  ) async {
    final freshDraft = ModelPhotoDraft.fromMap(
      (await txn.query(
        'photo_draft',
        where: 'id = ?',
        whereArgs: [draftId],
      )).single,
    );
    await txn.insert('photo', {
      'id': freshDraft.id,
      'trip_id': freshDraft.tripId,
      'sort_order': freshDraft.sortOrder,
      'created_at': freshDraft.createdAt,
      'file_path': photoPath,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);

    final keepsOriginal = freshDraft.galleryState.isUnsaved;
    if (keepsOriginal) {
      await txn.update(
        'photo_draft',
        {'is_selected': PhotoDraftSelection.settled.dbValue},
        where: 'id = ?',
        whereArgs: [draftId],
      );
    } else {
      await txn.delete('photo_draft', where: 'id = ?', whereArgs: [draftId]);
    }
    return keepsOriginal;
  }

  Future<bool> _photoExists(String photoId) async => (await _database.query(
    'photo',
    columns: ['id'],
    where: 'id = ?',
    whereArgs: [photoId],
  )).isNotEmpty;

  /// 선택 목록의 [N일차에 K장 넣기]. 선택한 초안만 확정하고, 해제한 초안은 정리한다.
  ///
  /// 해제한 초안 중 사진첩에 없는 원본은 지우지 않고 남겨 둔다(재시도 대상).
  Future<PhotoBatchResult> commitReview(List<ModelPhotoDraft> drafts) async {
    var succeeded = 0;
    var total = 0;
    for (final draft in drafts) {
      if (draft.isSelected) {
        total++;
        try {
          await confirm(draft);
          succeeded++;
        } catch (error) {
          logErrorSafely('Failed to confirm a photo', error);
        }
      } else if (draft.galleryState.isUnsaved) {
        await markSettled(draft.id);
      } else {
        await discard(draft);
      }
    }
    return (succeeded: succeeded, total: total);
  }

  Future<void> remove(ModelPhoto photo) async {
    await _database.delete('photo', where: 'id = ?', whereArgs: [photo.id]);
    await removeFiles([photo.filePath]);
  }

  // ---------------------------------------------------------------- 가져오기

  /// 시스템 피커로 고른 사진을 넣는다. [review]면 초안으로만 남긴다.
  ///
  /// Android가 피커 도중 앱을 종료해도 [recover]가 원래 일차에 붙이도록 대상을 먼저 기록한다.
  Future<PhotoBatchResult> pick(int tripId, {bool review = false}) async {
    // 피커의 복구 기록은 하나다. 다른 화면의 두 번째 요청이 원래 일차를 덮어쓰지 않게 한다.
    if (_picking) return (succeeded: 0, total: 0);
    _picking = true;
    try {
      await _database.insert('photo_picker', {
        'id': _pickerRowId,
        'trip_id': tripId,
        'review': review ? 1 : 0,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      final files = await platform.pick();
      return await _import(
        files.map((picked) => picked.path),
        tripId,
        review: review,
      );
    } finally {
      try {
        await _clearPicker();
      } finally {
        _picking = false;
      }
    }
  }

  /// 시작할 때 파일 정리 오류 때문에 이전 실행에서 고른 사진을 놓치지 않게 복구부터 한다.
  Future<void> recover() async {
    try {
      await _recoverLostPick();
    } finally {
      await _clearPicker();
    }
    await _removeSettledSavedDrafts();
    await _removeOrphanFiles();
  }

  Future<void> _removeOrphanFiles() async {
    final root = await _photosRoot();
    if (!await root.exists()) return;

    final knownPaths = <String>{};
    for (final table in ['photo', 'photo_draft']) {
      final rows = await _database.query(table, columns: ['file_path']);
      knownPaths.addAll(rows.map((row) => row['file_path'] as String));
    }
    await for (final entity in root.list(recursive: true, followLinks: false)) {
      final relativePath = path_lib.relative(
        entity.path,
        from: root.parent.path,
      );
      if (entity is File && !knownPaths.contains(relativePath)) {
        await entity.delete();
      }
    }
  }

  Future<void> _removeSettledSavedDrafts() async {
    final rows = await _database.query(
      'photo_draft',
      where: 'gallery_state = ? AND is_selected = ?',
      whereArgs: [
        PhotoGalleryState.saved.name,
        PhotoDraftSelection.settled.dbValue,
      ],
    );
    for (final draft in rows.map(ModelPhotoDraft.fromMap)) {
      await discard(draft);
    }
  }

  Future<void> _recoverLostPick() async {
    final rows = await _database.query('photo_picker');
    if (rows.isEmpty) return;

    final pickerRow = rows.single;
    final lostFiles = await platform.lost();
    await _import(
      lostFiles.map((lost) => lost.path),
      pickerRow['trip_id'] as int,
      review: pickerRow['review'] == 1,
    );
  }

  Future<void> _clearPicker() async {
    await _database.delete('photo_picker');
  }

  /// 한 장씩 처리한다. 한 장이 실패(디코드 불가 등)하면 그 장만 건너뛴다.
  Future<PhotoBatchResult> _import(
    Iterable<String> sourcePaths,
    int tripId, {
    required bool review,
  }) async {
    var succeeded = 0;
    var total = 0;
    for (final sourcePath in sourcePaths) {
      total++;
      try {
        final draft = await stage(
          tripId,
          sourcePath,
          source: PhotoSource.picker,
        );
        if (!review) await confirm(draft);
        succeeded++;
      } catch (error) {
        logErrorSafely('Failed to import a photo', error);
      }
    }
    return (succeeded: succeeded, total: total);
  }

  Future<Directory> _photosRoot() async =>
      Directory(path_lib.join((await directory()).path, _photosFolder));

  String _newPhotoId() => List.generate(
    _photoIdBytes,
    (_) => _random
        .nextInt(_byteRange)
        .toRadixString(_hexRadix)
        .padLeft(_hexDigitsPerByte, '0'),
  ).join();
}
