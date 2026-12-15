import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';

/// 확정 사본의 긴 변 최대 픽셀.
const photoMaxEdge = 1600;

/// 확정 사본의 JPEG 품질.
const photoQuality = 85;

/// Android가 원본을 디코드할 때 줄이는 배율(1 = 그대로).
const _noSampling = 1;

/// [FlutterImageCompress.compressAndGetFile]에 넘길 값.
class PhotoCompressionPlan {
  const PhotoCompressionPlan({
    required this.minWidth,
    required this.minHeight,
    required this.inSampleSize,
  });

  final int minWidth;
  final int minHeight;

  /// Android 디코드 배율(2의 거듭제곱). iOS는 무시한다.
  final int inSampleSize;

  /// 원본 크기를 알면 긴 변 [photoMaxEdge]에 맞춘다. 작은 사진은 키우지 않는다.
  ///
  /// 가로·세로 최소값에 모두 짧은 변을 넣어, EXIF 회전으로 축이 바뀌어도 결과가 같다.
  factory PhotoCompressionPlan.forSize(int width, int height) {
    final longEdge = max(width, height);
    final shortEdge = min(width, height);
    final scale = min(1.0, photoMaxEdge / longEdge);
    final targetShortEdge = max(1, (shortEdge * scale).floor());
    return PhotoCompressionPlan(
      minWidth: targetShortEdge,
      minHeight: targetShortEdge,
      inSampleSize: sampleSizeFor(longEdge),
    );
  }

  /// 원본 크기를 읽지 못한 형식(구형 Android의 HEIC, DNG 등)의 대체 방식.
  /// 짧은 변을 [photoMaxEdge] 이하로 맞추고 디코드 배율은 쓰지 않는다.
  static const fallback = PhotoCompressionPlan(
    minWidth: photoMaxEdge,
    minHeight: photoMaxEdge,
    inSampleSize: _noSampling,
  );

  /// 긴 변이 [photoMaxEdge] 이상 남는 가장 큰 2의 거듭제곱.
  static int sampleSizeFor(int longEdge) {
    var sampleSize = _noSampling;
    while (longEdge ~/ (sampleSize * 2) >= photoMaxEdge) {
      sampleSize *= 2;
    }
    return sampleSize;
  }
}

/// 카메라·사진 피커·사진첩·압축 같은 플랫폼 호출. 테스트에서 가짜로 바꾼다.
class PhotoPlatform {
  const PhotoPlatform();

  Future<CameraController> camera() async {
    final options = await availableCameras();
    final lens = options.firstWhere(
      (option) => option.lensDirection == CameraLensDirection.back,
      orElse: () => options.first,
    );
    // high는 720p라 사진첩 원본 화질이 떨어진다. 사진은 기기 최대 해상도로 찍는다.
    final controller = CameraController(
      lens,
      ResolutionPreset.max,
      enableAudio: false,
    );
    try {
      await controller.initialize();
      return controller;
    } catch (_) {
      await controller.dispose();
      rethrow;
    }
  }

  Future<String> capture(CameraController camera) async =>
      (await camera.takePicture()).path;

  Future<List<XFile>> pick() =>
      ImagePicker().pickMultiImage(requestFullMetadata: false);

  Future<List<XFile>> lost() async {
    if (!Platform.isAndroid) return const [];
    final response = await ImagePicker().retrieveLostData();
    final exception = response.exception;
    if (exception != null) throw exception;
    return response.files ?? [];
  }

  Future<void> saveOriginal(File file) async {
    if (!await Gal.requestPermission(toAlbum: false)) {
      throw StateError('Gallery permission denied');
    }
    await Gal.putImage(file.path);
  }

  Future<void> compress(File input, File output) async {
    final plan = await _planFor(input);
    final result = await FlutterImageCompress.compressAndGetFile(
      input.path,
      output.path,
      minWidth: plan.minWidth,
      minHeight: plan.minHeight,
      inSampleSize: plan.inSampleSize,
      quality: photoQuality,
      autoCorrectionAngle: true,
      keepExif: false,
    );
    if (result == null) throw StateError('JPEG compression failed');
  }

  /// 엔진이 디코드하지 못하는 형식이면 크기 계산 없이 [PhotoCompressionPlan.fallback]을 쓴다.
  Future<PhotoCompressionPlan> _planFor(File input) async {
    try {
      final (width, height) = await _readSize(input);
      return PhotoCompressionPlan.forSize(width, height);
    } catch (_) {
      return PhotoCompressionPlan.fallback;
    }
  }

  Future<(int, int)> _readSize(File input) async {
    final buffer = await ui.ImmutableBuffer.fromFilePath(input.path);
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      try {
        return (descriptor.width, descriptor.height);
      } finally {
        descriptor.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }
}
