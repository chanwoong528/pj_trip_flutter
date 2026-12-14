import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// 카메라가 없는 iOS 시뮬레이터·에뮬레이터에서 촬영 흐름을 시험하기 위한 가짜 카메라.
/// 디버그 빌드에서만 켜진다. 릴리스 빌드에서는 [isEnabled]가 항상 false다.
class DebugFakeCamera {
  const DebugFakeCamera._();

  static bool get isEnabled => kDebugMode;

  static const int _imageWidth = 2400;
  static const int _imageHeight = 1800;
  static const double _labelFontSize = 220;

  static const List<Color> _backgrounds = [
    Color(0xFF1F2A44),
    Color(0xFFE0533D),
    Color(0xFF2E8B6F),
    Color(0xFF7A5AA6),
    Color(0xFFD99A2B),
  ];

  /// [shotNumber]번째 가짜 사진을 PNG로 만들어 임시 폴더에 쓰고 경로를 돌려준다.
  static Future<String> capture(int shotNumber) async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final background = _backgrounds[(shotNumber - 1) % _backgrounds.length];
    canvas.drawRect(
      const ui.Rect.fromLTWH(0, 0, _imageWidth * 1.0, _imageHeight * 1.0),
      ui.Paint()..color = background,
    );

    final label = TextPainter(
      text: TextSpan(
        text: 'TEST #$shotNumber',
        style: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: _labelFontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(
      canvas,
      ui.Offset(
        (_imageWidth - label.width) / 2,
        (_imageHeight - label.height) / 2,
      ),
    );
    label.dispose();

    final picture = recorder.endRecording();
    final image = await picture.toImage(_imageWidth, _imageHeight);
    picture.dispose();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (bytes == null) throw StateError('Failed to encode the fake photo');

    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final file = File(
      '${Directory.systemTemp.path}/fake_shot_${timestamp}_$shotNumber.png',
    );
    await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
    return file.path;
  }
}
