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

/// 사진·초안·장소가 바뀐 뒤 다시 읽어야 하는 provider를 무효화한다.
///
/// 장소를 다른 일차로 옮기면 두 일차가 함께 바뀌므로 일차 하나가 아니라 family 전체를
/// 무효화한다. [invalidate]에는 `ref.invalidate`나 `container.invalidate`를 넘긴다.
void invalidatePhotoProviders(void Function(ProviderOrFamily) invalidate) {
  invalidate(dayPhotosProvider);
  invalidate(dayPhotoDraftsProvider);
  invalidate(dayUnsavedPhotosProvider);
  invalidate(photoUsageProvider);
}
