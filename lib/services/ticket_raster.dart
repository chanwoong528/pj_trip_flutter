import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

typedef RenderedCard = ({ui.Image image, Uint8List png});

/// 360pt 티켓을 1080px 무손실 PNG로 바꾼다. 호출자가 image를 해제한다.
Future<RenderedCard> renderTicketBitmap(
  int Function(Canvas canvas) draw,
) async {
  const scale = 3;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(scale.toDouble());
  final height = draw(canvas);
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(360 * scale, height * scale);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('PNG encoding failed');
      return (
        image: image,
        png: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
    } catch (_) {
      image.dispose();
      rethrow;
    }
  } finally {
    picture.dispose();
  }
}

/// 긴 한글 이름은 줄바꿈 후 크기를 줄이고, 매우 긴 검색어만 말줄임한다.
double paintTicketText(
  Canvas canvas,
  String text,
  double x,
  double y,
  double width,
  TextStyle style, {
  int lines = 1,
  double maxHeight = 26,
  TextAlign align = TextAlign.left,
}) {
  final painter = TextPainter(
    textDirection: TextDirection.ltr,
    textAlign: align,
    maxLines: lines,
    ellipsis: '…',
  );
  try {
    final label = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    for (double size = style.fontSize!; size >= 10; size--) {
      painter.text = TextSpan(
        text: label,
        style: style.copyWith(fontSize: size),
      );
      painter.layout(minWidth: width, maxWidth: width);
      if (!painter.didExceedMaxLines && painter.height <= maxHeight) break;
    }
    final top = y - painter.height / 2;
    painter.paint(canvas, Offset(x, top));
    return top;
  } finally {
    painter.dispose();
  }
}
