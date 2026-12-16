import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 저장된 사용자 핀을 방문 순서대로 이은 약도. 검색 응답·지도 SDK 좌표를
/// 받지 않는다. 이것만으로 길을 안내할 수 없어 실제 도로나 이동 시간은 표시하지 않는다.
class PinRouteSketch extends StatelessWidget {
  const PinRouteSketch({
    super.key,
    required this.points,
    this.height = 124,
    this.selected,
    this.onSelect,
    this.suggested = false,
  });

  final List<GeoPoint> points;
  final double height;
  final int? selected;
  final ValueChanged<int>? onSelect;
  final bool suggested;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) return const SizedBox.shrink();
    final c = AppColors.of(context);
    return Semantics(
      image: true,
      label: AppLocalizations.of(context).pinSketch,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: ColoredBox(
          color: c.bgDeep.withValues(alpha: 0.66),
          child: SizedBox(
            width: double.infinity,
            height: height,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final locations = pinSketchLocations(
                  points,
                  constraints.biggest,
                );
                final labels = _labels(
                  locations,
                  constraints.biggest,
                  selected,
                );
                final drawing = CustomPaint(
                  painter: _SketchPainter(
                    locations,
                    labels,
                    c,
                    selected,
                    suggested,
                  ),
                  size: constraints.biggest,
                );
                if (onSelect == null) return drawing;
                return GestureDetector(
                  excludeFromSemantics: true,
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) {
                    var nearest = 24.0;
                    int? index;
                    for (final (i, p) in locations.indexed) {
                      final d =
                          ((labels[i] ?? p) - details.localPosition).distance;
                      if (d < nearest) {
                        index = i;
                        nearest = d;
                      }
                    }
                    if (index != null) onSelect!(index);
                  },
                  child: drawing,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// 작은 영역에 맞춘 상대 위치. 경도 180도를 건너는 경우에도 양옆이 뒤집히지 않는다.
@visibleForTesting
List<Offset> pinSketchLocations(List<GeoPoint> points, Size size) {
  if (points.isEmpty) return [];
  final midLat =
      points.map((p) => p.lat).reduce((a, b) => a + b) / points.length;
  final longitudeFactor = math.cos(midLat * math.pi / 180);
  final reference = points.first.lng;
  final raw = [
    for (final p in points)
      Offset(((p.lng - reference + 180) % 360 - 180) * longitudeFactor, -p.lat),
  ];
  var minX = raw.first.dx, maxX = minX, minY = raw.first.dy, maxY = minY;
  for (final p in raw) {
    minX = math.min(minX, p.dx);
    maxX = math.max(maxX, p.dx);
    minY = math.min(minY, p.dy);
    maxY = math.max(maxY, p.dy);
  }
  final center = Offset((minX + maxX) / 2, (minY + maxY) / 2);
  final scale = math.max(
    0.0,
    math.min(
      (size.width - 40) / math.max(1e-8, maxX - minX),
      (size.height - 40) / math.max(1e-8, maxY - minY),
    ),
  );
  return [for (final p in raw) (p - center) * scale + size.center(Offset.zero)];
}

/// 인접한 핀은 숫자만 옮기고 짧은 선으로 실제 지점을 가리킨다.
Map<int, Offset> _labels(List<Offset> points, Size size, int? selected) {
  final inside = (Offset.zero & size).deflate(13);
  final labels = <int, Offset>{};
  final priorities = <int>{
    if (points.length > 16 &&
        selected != null &&
        selected >= 0 &&
        selected < points.length)
      selected,
    0,
    points.length - 1,
    if (points.length <= 16)
      for (var i = 1; i < points.length - 1; i++) i,
  };
  for (final i in priorities) {
    for (var n = 0; n <= 24; n++) {
      final candidate = n == 0
          ? points[i]
          : points[i] +
                Offset.fromDirection(n * math.pi / 6, n <= 12 ? 27 : 47);
      if (!inside.contains(candidate) ||
          labels.values.any((other) => (other - candidate).distance < 25)) {
        continue;
      }
      labels[i] = candidate;
      break;
    }
  }
  return labels;
}

class _SketchPainter extends CustomPainter {
  const _SketchPainter(
    this.points,
    this.labels,
    this.c,
    this.selected,
    this.suggested,
  );
  final List<Offset> points;
  final Map<int, Offset> labels;
  final AppColors c;
  final int? selected;
  final bool suggested;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = c.lineStrong.withValues(alpha: 0.48);
    for (var x = 8.0; x < size.width; x += 16) {
      for (var y = 8.0; y < size.height; y += 16) {
        canvas.drawCircle(Offset(x, y), 0.9, ink);
      }
    }
    final line = suggested ? c.coralText : c.inkSub;
    final stroke = Paint()
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round
      ..color = line;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      canvas.drawLine(a, b, stroke);
      if ((b - a).distance < 54) continue;
      final tip = Offset.lerp(a, b, 0.53)!;
      for (final delta in [-0.58, 0.58]) {
        canvas.drawLine(
          tip,
          tip - Offset.fromDirection((b - a).direction + delta, 7),
          stroke,
        );
      }
    }
    for (final p in points) {
      canvas.drawCircle(p, 3.6, ink..color = line);
    }
    for (final entry in labels.entries) {
      canvas.drawLine(
        points[entry.key],
        entry.value,
        ink
          ..color = c.inkMuted
          ..strokeWidth = 1,
      );
    }
    for (final entry in labels.entries) {
      final active = selected == entry.key;
      canvas.drawCircle(entry.value, 12, ink..color = c.ticket);
      canvas.drawCircle(
        entry.value,
        10.5,
        ink..color = active ? c.coralText : c.ink,
      );
      final painter = TextPainter(
        text: TextSpan(
          text: '${entry.key + 1}',
          style: AppTextStyles.monoChip.copyWith(
            color: c.onInk,
            fontSize: entry.key >= 99 ? 9 : 12,
            height: 1,
            letterSpacing: 0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        entry.value - Offset(painter.width / 2, painter.height / 2),
      );
      painter.dispose();
    }
  }

  @override
  bool shouldRepaint(_SketchPainter old) =>
      old.selected != selected ||
      old.c != c ||
      old.suggested != suggested ||
      !listEquals(old.points, points) ||
      !mapEquals(old.labels, labels);
}
