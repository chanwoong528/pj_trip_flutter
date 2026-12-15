import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/db/photo_repository.dart';
import 'package:pj_trip/store/pods_travel.dart';

part 'pods_photo.g.dart';

@Riverpod(keepAlive: true)
PhotoRepository photoRepository(Ref ref) {
  return PhotoRepository(ref.watch(databaseProvider));
}

/// 사진 파일의 기준 폴더(앱 문서 폴더). 썸네일이 파일 경로를 바로 만들 수 있게 한 번만 읽는다.
@Riverpod(keepAlive: true)
Future<Directory> photoDirectory(Ref ref) {
  return ref.watch(photoRepositoryProvider).directory();
}

/// 일차의 확정 사진(표시 순서대로).
@riverpod
Future<List<ModelPhoto>> dayPhotos(Ref ref, int tripId) {
  return ref.watch(photoRepositoryProvider).photos(tripId);
}

/// 회상 목록에는 확정 사진의 정보만 한 번에 읽는다. 사진 파일과 초안은 읽지 않는다.
final journalPhotosProvider =
    FutureProvider.autoDispose<Map<int, List<ModelPhoto>>>((ref) async {
      final grouped = <int, List<ModelPhoto>>{};
      try {
        final db = ref.watch(databaseProvider);
        final rows = await db.query(
          'photo',
          columns: ['id', 'trip_id', 'file_path', 'sort_order', 'created_at'],
          orderBy: 'trip_id, sort_order, id',
        );
        for (final row in rows) {
          final photo = ModelPhoto.fromMap(row);
          (grouped[photo.tripId] ??= []).add(photo);
        }
      } on UnimplementedError {
        // DB를 연결하지 않고 여행 목록만 제공하는 화면에서도 글과 방문 기록은 볼 수 있다.
        return const {};
      }
      return grouped;
    });

/// 일차의 고르는 중인 초안.
@riverpod
Future<List<ModelPhotoDraft>> dayPhotoDrafts(Ref ref, int tripId) {
  return ref.watch(photoRepositoryProvider).drafts(tripId);
}

/// 일차의 사진첩에 없는 원본.
@riverpod
Future<List<ModelPhotoDraft>> dayUnsavedPhotos(Ref ref, int tripId) {
  return ref.watch(photoRepositoryProvider).unsaved(tripId);
}

/// 데이터 화면의 "앱에 저장된 사진 N장 · 32MB".
@riverpod
Future<PhotoUsage> photoUsage(Ref ref) {
  return ref.watch(photoRepositoryProvider).usage();
}

/// 사진·초안이 바뀌거나 일차·여행을 삭제한 뒤 사진 목록과 용량을 다시 읽는다.
///
/// [invalidate]에는 `ref.invalidate`나 `container.invalidate`를 넘긴다.
void invalidatePhotoProviders(void Function(ProviderOrFamily) invalidate) {
  invalidate(dayPhotosProvider);
  invalidate(journalPhotosProvider);
  invalidate(dayPhotoDraftsProvider);
  invalidate(dayUnsavedPhotosProvider);
  invalidate(photoUsageProvider);
}
