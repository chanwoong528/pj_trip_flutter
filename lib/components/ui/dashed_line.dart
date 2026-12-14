import 'package:flutter/widgets.dart';

/// 가로 또는 세로 점선. 티켓 절취선과 일정 타임라인에 쓴다.
class DashedLinePainter extends CustomPainter {
  const DashedLinePainter({
    required this.color,
    required this.strokeWidth,
    this.dashLength = 6,
    this.gapLength = 5,
    this.axis = Axis.horizontal,
  });

  final Color color;
  final double strokeWidth;
  final double dashLength;
  final double gapLength;
  final Axis axis;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth;
    final isHorizontal = axis == Axis.horizontal;
    final length = isHorizontal ? size.width : size.height;
    final cross = (isHorizontal ? size.height : size.width) / 2;

    for (double start = 0; start < length; start += dashLength + gapLength) {
      final end = (start + dashLength).clamp(0, length).toDouble();
      final from = isHorizontal ? Offset(start, cross) : Offset(cross, start);
      final to = isHorizontal ? Offset(end, cross) : Offset(cross, end);
      canvas.drawLine(from, to, paint);
    }
  }

  @override
  bool shouldRepaint(DashedLinePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.dashLength != dashLength ||
        oldDelegate.gapLength != gapLength ||
        oldDelegate.axis != axis;
  }
}

/// 둥근 사각형 점선 테두리(빈 티켓, 일차 추가 칩).
class DashedBorderPainter extends CustomPainter {
  const DashedBorderPainter({
    required this.color,
    required this.radius,
    this.strokeWidth = 1.5,
    this.dashLength = 5,
    this.gapLength = 4,
  });

  final Color color;
  final double radius;
  final double strokeWidth;
  final double dashLength;
  final double gapLength;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    final inset = strokeWidth / 2;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            inset,
            inset,
            size.width - strokeWidth,
            size.height - strokeWidth,
          ),
          Radius.circular(radius),
        ),
      );

    for (final metric in outline.computeMetrics()) {
      for (
        double start = 0;
        start < metric.length;
        start += dashLength + gapLength
      ) {
        canvas.drawPath(metric.extractPath(start, start + dashLength), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.dashLength != dashLength ||
        oldDelegate.gapLength != gapLength;
  }
}
