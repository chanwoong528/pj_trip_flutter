import 'package:flutter/painting.dart';
import 'package:flutter/rendering.dart' show CustomPainter;

/// 도시 이름과 절취선 오른편에 찍는 작은 풍경 삽화.
class DepartureLandscape extends CustomPainter {
  const DepartureLandscape(this.code);

  final String code;

  static const _ink = Color(0xFF24405A);
  static const _paper = Color(0xFFFFF4D7);
  static const _red = Color(0xFFCE4933);
  static const _pine = Color(0xFF205B54);
  static const _hill = Color(0xFF739A78);
  static const _sea = Color(0xFF398B9E);

  @override
  void paint(Canvas canvas, Size size) {
    // 원본 112 × 68. 화면 폭에 따라 비율을 유지하고 오른쪽 풍경을 먼저 남긴다.
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final scale = size.height / 68;
    canvas.translate(size.width - 112 * scale, 0);
    canvas.scale(scale);
    final brush = Paint();
    void block(Color color, double x, double y, double w, double h) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), brush..color = color);
    void fill(Color color, Path path) =>
        canvas.drawPath(path, brush..color = color);
    void line(Color color, Path path, [double width = 1]) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width,
      );
    }

    final coast = code == 'PUS' || code == 'KAG' || code == 'RSU';
    final sky = switch (code) {
      'KAG' => const Color(0xFFFFAC87),
      'PUS' => const Color(0xFF879AD8),
      'GYE' => const Color(0xFFF7C477),
      _ => const Color(0xFF8ECED5),
    };
    const skyRect = Rect.fromLTWH(-200, 0, 312, 48);
    canvas.drawRect(
      skyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [sky, _paper],
        ).createShader(skyRect),
    );
    canvas.drawCircle(
      code == 'KAG' ? const Offset(68, 36) : const Offset(62, 18),
      9,
      brush..color = code == 'KAG' ? _red : _paper,
    );
    if (coast) {
      block(_sea, -200, 47, 312, 21);
      for (var i = 0; i < 6; i++) {
        block(
          _paper.withValues(alpha: 0.68),
          59.0 + (i % 3) * 3,
          48.0 + i * 3,
          17.0 - i * 2,
          0.9,
        );
      }
    } else {
      fill(
        _hill,
        Path()
          ..moveTo(-200, 48)
          ..lineTo(38, 44)
          ..quadraticBezierTo(68, 22, 89, 39)
          ..lineTo(112, 31)
          ..lineTo(112, 68)
          ..lineTo(-200, 68),
      );
    }

    switch (code) {
      case 'CJU':
        // 한라산 능선과 오름
        fill(
          _pine,
          Path()
            ..moveTo(8, 55)
            ..lineTo(53, 38)
            ..lineTo(72, 23)
            ..lineTo(85, 22)
            ..lineTo(100, 34)
            ..lineTo(112, 37)
            ..lineTo(112, 57),
        );
        fill(
          _paper,
          Path()
            ..moveTo(61, 32)
            ..lineTo(72, 23)
            ..lineTo(85, 22)
            ..lineTo(94, 30)
            ..lineTo(82, 27)
            ..lineTo(76, 31)
            ..lineTo(74, 27),
        );
        fill(
          const Color(0xFF98B451),
          Path()
            ..moveTo(5, 67)
            ..quadraticBezierTo(74, 28, 112, 58)
            ..lineTo(112, 68),
        );
        fill(
          _pine,
          Path()
            ..moveTo(32, 68)
            ..quadraticBezierTo(80, 65, 112, 43)
            ..lineTo(112, 68),
        );
      case 'PUS':
        // 광안대교
        for (final x in const [55.0, 92.0]) {
          block(_ink, x, 18, 2.4, 34);
          block(_red, x, 16, 2.4, 2);
        }
        line(
          _ink,
          Path()
            ..moveTo(27, 40)
            ..quadraticBezierTo(47, 35, 56, 20)
            ..quadraticBezierTo(75, 54, 93, 20)
            ..quadraticBezierTo(100, 33, 112, 36),
          1.3,
        );
        for (var i = -3; i <= 3; i++) {
          final top = 37.0 - i * i;
          block(_ink, 74 + i * 4.5, top, 0.8, 42 - top);
        }
        block(_ink, 20, 41, 92, 3);
        block(_paper, 20, 42, 92, 0.8);
      case 'KAG':
        // 방파제와 붉은 등대
        fill(
          _ink,
          Path()
            ..moveTo(45, 68)
            ..lineTo(86, 48)
            ..lineTo(112, 48)
            ..lineTo(112, 68),
        );
        fill(
          _red,
          Path()
            ..moveTo(86, 49)
            ..lineTo(88, 25)
            ..lineTo(95, 25)
            ..lineTo(98, 49),
        );
        block(_ink, 86, 24, 11, 2);
        block(_red, 88, 18, 7, 6);
        block(_paper, 90, 19, 3, 4);
        fill(
          _red,
          Path()
            ..moveTo(86, 18)
            ..lineTo(91.5, 13)
            ..lineTo(97, 18),
        );
      case 'GYE':
        // 고분과 첨성대
        canvas.drawCircle(const Offset(62, 61), 25, brush..color = _pine);
        block(_hill, 56, 54, 56, 14);
        fill(
          const Color(0xFF886045),
          Path()
            ..moveTo(74, 55)
            ..quadraticBezierTo(83, 32, 81, 21)
            ..lineTo(94, 21)
            ..quadraticBezierTo(92, 32, 101, 55),
        );
        block(_ink, 78, 19, 19, 3);
        block(_ink, 85, 34, 5, 6);
        block(_ink, 72, 54, 31, 3);
      case 'RSU':
        // 바다 위 케이블카
        fill(
          _pine,
          Path()
            ..moveTo(28, 49)
            ..lineTo(49, 38)
            ..lineTo(75, 49),
        );
        fill(
          _pine,
          Path()
            ..moveTo(75, 57)
            ..lineTo(112, 39)
            ..lineTo(112, 57),
        );
        line(
          _ink,
          Path()
            ..moveTo(24, 4)
            ..lineTo(112, 24),
          1.5,
        );
        block(_ink, 81, 17, 2, 8);
        canvas.drawRRect(
          RRect.fromLTRBR(73, 23, 91, 37, const Radius.circular(4)),
          brush..color = _red,
        );
        block(_ink, 75, 25, 14, 7);
        block(_red, 81, 25, 1.5, 7);
      case 'JEO':
        // 한옥 처마
        block(_paper, 53, 39, 59, 29);
        for (final x in const [56.0, 72.0, 88.0, 104.0]) {
          block(_red, x, 39, 3, 29);
          block(_ink, x + 5, 46, 9, 19);
        }
        fill(
          _ink,
          Path()
            ..moveTo(35, 32)
            ..quadraticBezierTo(61, 40, 83, 18)
            ..quadraticBezierTo(98, 33, 112, 32)
            ..lineTo(112, 43)
            ..quadraticBezierTo(74, 47, 46, 40),
        );
        line(
          _paper,
          Path()
            ..moveTo(43, 36)
            ..quadraticBezierTo(81, 45, 112, 37),
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(DepartureLandscape oldDelegate) =>
      oldDelegate.code != code;
}

/// 첫 탑승권의 서울 출발 풍경. 출발 코드를 위한 하늘을 왼편에 남긴다.
class SeoulDeparture extends CustomPainter {
  const SeoulDeparture({required this.dark});

  static const double height = 88;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final sky = dark
        ? const [Color(0xFF1F334E), Color(0xFF495570), Color(0xFFB57869)]
        : const [Color(0xFFB9DFE9), Color(0xFFFFEAC3), Color(0xFFFFC497)];
    final sun = dark ? const Color(0xFFFFE6B0) : const Color(0xFFF67748);
    final ridge = dark ? const Color(0xFF374459) : const Color(0xFF9BB9B2);
    final hill = dark ? const Color(0xFF22394B) : const Color(0xFF507E7E);
    final city = dark ? const Color(0xFF132133) : const Color(0xFF1C475B);
    final river = dark ? const Color(0xFF264159) : const Color(0xFF759EAC);
    const paper = Color(0xFFFFEBC9);
    final brush = Paint();
    void block(Color color, double x, double y, double w, double h) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), brush..color = color);

    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: sky,
        ).createShader(rect),
    );
    canvas.save();
    // 오른쪽을 기준으로 탑과 해의 위치를 고정한다.
    canvas.translate(size.width, 0);
    final w = size.width;
    canvas.drawCircle(const Offset(-101, 41), 17, brush..color = sun);
    block(paper.withValues(alpha: 0.62), -155, 37, 51, 1.4);
    block(paper.withValues(alpha: 0.75), -128, 40, 28, 1);
    block(paper.withValues(alpha: 0.60), -37, 25, 29, 1.2);
    canvas.drawPath(
      Path()
        ..moveTo(-w, 55)
        ..lineTo(-w * .82, 51)
        ..lineTo(-w * .68, 61)
        ..lineTo(-153, 46)
        ..lineTo(-120, 54)
        ..lineTo(-76, 45)
        ..lineTo(-45, 51)
        ..lineTo(0, 39)
        ..lineTo(0, 75)
        ..lineTo(-w, 75),
      brush..color = ridge,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-w, 59)
        ..quadraticBezierTo(-w * .6, 80, -86, 46)
        ..quadraticBezierTo(-55, 32, -25, 49)
        ..lineTo(0, 56)
        ..lineTo(0, 74)
        ..lineTo(-w, 74),
      brush..color = hill,
    );
    // 남산과 송신탑
    block(city, -56, 9, 1.4, 32);
    block(city, -57, 23, 3.4, 18);
    block(city, -61, 20, 11.4, 6);
    block(paper, -60, 22, 9.4, 1);
    block(city, -58, 17, 5.4, 3);
    block(const Color(0xFFE74D35), -56, 7, 1.4, 4);
    // 수평선 아래로 번지는 강물과 한강 철교
    for (var i = 0; i * 7 < w; i++) {
      final h = 2.0 + (i * 11 + i * i * 3) % 13;
      block(city, -i * 7 - 6, 71 - h, 6, h);
      if (i % 3 == 0 && h > 4) block(paper, -i * 7 - 5, 73 - h, 2, 1);
    }
    block(city, -w, 69, w, 2);
    block(river, -w, 71, w, height - 71);
    for (var i = 0; i < 6; i++) {
      block(
        paper.withValues(alpha: .78),
        -110.0 + i * 1.7,
        72.0 + i * 2.4,
        22.0 - 3 * i,
        1,
      );
    }
    block(city, -w, 76, w, 1.7);
    for (var x = -w; x < 0; x += 32) {
      block(city, x, 77, 3, 9);
      block(city, x - 2, 77, 7, 2);
      block(hill, x - 3, 84, 9, 1);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SeoulDeparture oldDelegate) => oldDelegate.dark != dark;
}
