import 'dart:math' as math;

import 'package:flutter/rendering.dart';

/// 탑승권에 인쇄된 지구본. 절취선과 모서리를 포함한 종이 면 안에만 그린다.
class TicketGlobePainter extends CustomPainter {
  const TicketGlobePainter({
    required this.color,
    required this.paper,
    required this.center,
    required this.radius,
  });

  final Color color;
  final ShapeBorder paper;
  final Alignment center;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = center.alongSize(size);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = color;

    canvas.save();
    canvas.clipPath(paper.getOuterPath(Offset.zero & size));
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(-math.pi / 8);
    canvas.drawCircle(Offset.zero, radius, pen);
    canvas.drawLine(Offset(0, -radius), Offset(0, radius), pen);
    for (final scale in const [0.38, 0.71, 0.92]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: 2 * radius * scale,
          height: 2 * radius,
        ),
        pen,
      );
    }
    for (var i = -3; i <= 3; i++) {
      final y = radius * math.sin(i * math.pi / 8);
      final x = radius * math.cos(i * math.pi / 8);
      canvas.drawLine(Offset(-x, y), Offset(x, y), pen);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(TicketGlobePainter oldDelegate) =>
      color != oldDelegate.color ||
      paper != oldDelegate.paper ||
      center != oldDelegate.center ||
      radius != oldDelegate.radius;
}

/// 절취선 치수: 양 끝 반원 노치와, 그 사이에 실제로 뚫린 굵은 구멍들.
/// 스플래시 탑승권(assets/branding/splash.svg)의 절취선과 같은 문법이다.
class PerforationStyle {
  const PerforationStyle({
    required this.notchRadius,
    required this.holeLength,
    required this.holeThickness,
    required this.holeGap,
  });

  final double notchRadius;

  /// 구멍 하나의 길이(절취선 방향)와 두께(가로지르는 방향).
  final double holeLength;
  final double holeThickness;

  /// 구멍 사이, 그리고 노치와 첫 구멍 사이 간격.
  final double holeGap;
}

/// 홈 여행 카드의 가로 절취선.
const PerforationStyle kTicketPerforation = PerforationStyle(
  notchRadius: 10,
  holeLength: 14,
  holeThickness: 6,
  holeGap: 9,
);

/// 출발 안내 미니 티켓의 세로 절취선.
const PerforationStyle kMiniTicketPerforation = PerforationStyle(
  notchRadius: 5,
  holeLength: 5,
  holeThickness: 2.5,
  holeGap: 4,
);

/// [start]에서 [end]까지 이어지는 절취선의 "뚫린 자리" 경로.
/// 양 끝은 노치 원, 사이는 둥근 구멍을 고르게 놓는다(가로 또는 세로 직선만).
Path perforationCuts({
  required Offset start,
  required Offset end,
  required PerforationStyle style,
}) {
  final cuts = Path()
    ..addOval(Rect.fromCircle(center: start, radius: style.notchRadius))
    ..addOval(Rect.fromCircle(center: end, radius: style.notchRadius));

  final delta = end - start;
  final length = delta.distance;
  if (length == 0) return cuts;

  final direction = delta / length;
  final edgeClearance = style.notchRadius + style.holeGap;
  final usableLength = length - edgeClearance * 2;
  if (usableLength < style.holeLength) return cuts;

  final holeStep = style.holeLength + style.holeGap;
  final holeCount = ((usableLength + style.holeGap) / holeStep).floor();
  final usedLength = holeCount * holeStep - style.holeGap;
  final isHorizontal = direction.dx.abs() >= direction.dy.abs();
  final holeRadius = Radius.circular(style.holeThickness / 2);

  var distance =
      edgeClearance + (usableLength - usedLength) / 2 + style.holeLength / 2;
  for (var index = 0; index < holeCount; index++) {
    final center = start + direction * distance;
    final holeRect = Rect.fromCenter(
      center: center,
      width: isHorizontal ? style.holeLength : style.holeThickness,
      height: isHorizontal ? style.holeThickness : style.holeLength,
    );
    cuts.addRRect(RRect.fromRectAndRadius(holeRect, holeRadius));
    distance += holeStep;
  }
  return cuts;
}

/// 티켓 외곽선을 [side]로 그린다. [seamY]가 주어지면 그 가로줄 위의 직선 구간은
/// 빼서, 위·아래 조각이 맞닿는 절취선에 선이 그어지지 않게 한다.
void _paintTicketOutline(
  Canvas canvas,
  Path outline,
  BorderSide side, {
  double? seamY,
}) {
  if (side.style == BorderStyle.none || side.width == 0) return;

  canvas.save();
  if (seamY != null) {
    final seamBand = Rect.fromLTRB(
      outline.getBounds().left - side.width,
      seamY - side.width,
      outline.getBounds().right + side.width,
      seamY + side.width,
    );
    canvas.clipPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(outline.getBounds().inflate(side.width)),
        Path()..addRect(seamBand),
      ),
    );
  }
  canvas.drawPath(outline, side.toPaint());
  canvas.restore();
}

/// 가로 절취선에서 나뉜 티켓 한쪽 조각. 절취선 쪽 가장자리에 노치·구멍의 반이 파인다.
/// 위·아래 조각을 붙이면 구멍이 온전히 뚫린 티켓 한 장이 된다.
class TicketHalfBorder extends ShapeBorder {
  const TicketHalfBorder({
    required this.isSeamAtBottom,
    required this.cornerRadius,
    this.side = BorderSide.none,
    this.style = kTicketPerforation,
  });

  /// true면 위 조각(절취선이 아래), false면 아래 조각(절취선이 위).
  final bool isSeamAtBottom;
  final double cornerRadius;

  /// 외곽선. 절취선 직선 구간에는 그리지 않는다.
  final BorderSide side;
  final PerforationStyle style;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final corner = Radius.circular(cornerRadius);
    final outline = isSeamAtBottom
        ? RRect.fromRectAndCorners(rect, topLeft: corner, topRight: corner)
        : RRect.fromRectAndCorners(
            rect,
            bottomLeft: corner,
            bottomRight: corner,
          );
    final seamY = isSeamAtBottom ? rect.bottom : rect.top;

    return Path.combine(
      PathOperation.difference,
      Path()..addRRect(outline),
      perforationCuts(
        start: Offset(rect.left, seamY),
        end: Offset(rect.right, seamY),
        style: style,
      ),
    );
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    _paintTicketOutline(
      canvas,
      getOuterPath(rect, textDirection: textDirection),
      side,
      seamY: isSeamAtBottom ? rect.bottom : rect.top,
    );
  }

  @override
  ShapeBorder scale(double t) => TicketHalfBorder(
    isSeamAtBottom: isSeamAtBottom,
    cornerRadius: cornerRadius * t,
    side: side.scale(t),
    style: style,
  );

  @override
  bool operator ==(Object other) =>
      other is TicketHalfBorder &&
      other.isSeamAtBottom == isSeamAtBottom &&
      other.cornerRadius == cornerRadius &&
      other.side == side &&
      other.style == style;

  @override
  int get hashCode => Object.hash(isSeamAtBottom, cornerRadius, side, style);
}

/// 오른쪽에 세로 절취선(구멍 뚫림)이 있는 작은 티켓 한 장.
class MiniTicketBorder extends ShapeBorder {
  const MiniTicketBorder({
    required this.cornerRadius,
    required this.stubWidth,
    this.side = BorderSide.none,
    this.style = kMiniTicketPerforation,
  });

  final double cornerRadius;

  /// 오른쪽 끝에서 절취선까지 거리(떼어 내는 조각 폭).
  final double stubWidth;

  /// 외곽선(노치·구멍 둘레 포함).
  final BorderSide side;
  final PerforationStyle style;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final seamX = rect.right - stubWidth;

    return Path.combine(
      PathOperation.difference,
      Path()..addRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(cornerRadius)),
      ),
      perforationCuts(
        start: Offset(seamX, rect.top),
        end: Offset(seamX, rect.bottom),
        style: style,
      ),
    );
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    _paintTicketOutline(
      canvas,
      getOuterPath(rect, textDirection: textDirection),
      side,
    );
  }

  @override
  ShapeBorder scale(double t) => MiniTicketBorder(
    cornerRadius: cornerRadius * t,
    stubWidth: stubWidth * t,
    side: side.scale(t),
    style: style,
  );

  @override
  bool operator ==(Object other) =>
      other is MiniTicketBorder &&
      other.cornerRadius == cornerRadius &&
      other.stubWidth == stubWidth &&
      other.side == side &&
      other.style == style;

  @override
  int get hashCode => Object.hash(cornerRadius, stubWidth, side, style);
}
