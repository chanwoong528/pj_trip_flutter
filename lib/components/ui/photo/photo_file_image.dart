import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path_lib;

import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/store/pods_photo.dart';

/// 썸네일을 이 픽셀 폭으로 작게 디코드한다(72pt × 3배 화면).
const photoThumbnailDecodeWidth = 216;

/// 앱 문서 폴더의 사진 파일을 그린다. 기준 폴더는 provider로 한 번만 읽는다.
class PhotoFileImage extends ConsumerWidget {
  /// 정사각형 썸네일. [photoThumbnailDecodeWidth]로 작게 디코드한다.
  const PhotoFileImage.thumbnail({
    super.key,
    required this.relativePath,
    required this.semanticLabel,
    required double this.size,
  }) : fit = BoxFit.cover,
       decodeWidth = photoThumbnailDecodeWidth;

  /// 부모 크기를 채운다(선택 목록 격자 등).
  const PhotoFileImage.cover({
    super.key,
    required this.relativePath,
    required this.semanticLabel,
    required int this.decodeWidth,
  }) : fit = BoxFit.cover,
       size = null;

  /// 원본 비율로 화면에 맞춘다(보기 화면).
  const PhotoFileImage.full({
    super.key,
    required this.relativePath,
    required this.semanticLabel,
  }) : fit = BoxFit.contain,
       size = null,
       decodeWidth = null;

  final String relativePath;
  final String semanticLabel;
  final double? size;
  final BoxFit fit;
  final int? decodeWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final directory = ref.watch(photoDirectoryProvider).valueOrNull;
    if (directory == null) return SizedBox.square(dimension: size);

    return Image.file(
      File(path_lib.join(directory.path, relativePath)),
      semanticLabel: semanticLabel,
      cacheWidth: decodeWidth,
      width: size,
      height: size,
      fit: fit,
      errorBuilder: (context, _, _) => SizedBox.square(
        dimension: size,
        child: Icon(
          CupertinoIcons.photo,
          color: AppColors.of(context).inkMuted,
        ),
      ),
    );
  }
}
