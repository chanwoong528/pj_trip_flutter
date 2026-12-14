import 'package:flutter/painting.dart';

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
  notchRadius: 7,
  holeLength: 6,
  holeThickness: 4,
  holeGap: 5,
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

/// 가로 절취선에서 나뉜 티켓 한쪽 조각. 절취선 쪽 가장자리에 노치·구멍의 반이 파인다.
/// 위·아래 조각을 붙이면 구멍이 온전히 뚫린 티켓 한 장이 된다.
class TicketHalfBorder extends ShapeBorder {
  const TicketHalfBorder({
    required this.isSeamAtBottom,
    required this.cornerRadius,
    this.style = kTicketPerforation,
  });

  /// true면 위 조각(절취선이 아래), false면 아래 조각(절취선이 위).
  final bool isSeamAtBottom;
  final double cornerRadius;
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
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

/// 오른쪽에 세로 절취선(구멍 뚫림)이 있는 작은 티켓 한 장.
class MiniTicketBorder extends ShapeBorder {
  const MiniTicketBorder({
    required this.cornerRadius,
    required this.stubWidth,
    this.style = kMiniTicketPerforation,
  });

  final double cornerRadius;

  /// 오른쪽 끝에서 절취선까지 거리(떼어 내는 조각 폭).
  final double stubWidth;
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
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}
