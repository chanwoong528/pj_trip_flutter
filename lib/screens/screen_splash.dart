import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pj_trip/constant/app_theme.dart';

class ScreenSplash extends StatefulWidget {
  const ScreenSplash({super.key, required this.nextScreen});

  final Future<Widget> nextScreen;

  @override
  State<ScreenSplash> createState() => _ScreenSplashState();
}

class _ScreenSplashState extends State<ScreenSplash>
    with TickerProviderStateMixin {
  static const _flightDuration = Duration(milliseconds: 1600);
  static const _holdDuration = Duration(milliseconds: 200);
  static const _fadeDuration = Duration(milliseconds: 320);
  late final _flight = AnimationController(
    vsync: this,
    duration: _flightDuration + _holdDuration,
  );
  late final _fade = AnimationController(vsync: this, duration: _fadeDuration);
  Widget? _next;
  bool _skip = false;

  @override
  void initState() {
    super.initState();
    widget.nextScreen.then(
      (screen) {
        if (!mounted) return;
        setState(() => _next = screen);
        _startFade();
      },
      onError: (Object error, StackTrace stack) {
        FlutterError.reportError(
          FlutterErrorDetails(exception: error, stack: stack),
        );
        if (mounted) setState(() => _next = ErrorWidget(error));
        _startFade();
      },
    );
    _flight.addStatusListener((status) {
      if (status == AnimationStatus.completed) _startFade();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_skip) _flight.forward();
    });
  }

  void _startFade() {
    if (mounted && !_skip && _flight.isCompleted && _next != null) {
      _fade.forward();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_skip && MediaQuery.disableAnimationsOf(context)) {
      _skip = true;
      _flight.stop();
      _fade.stop();
    }
  }

  @override
  void dispose() {
    _flight.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final background = dark ? AppColors.dark.bg : AppPalette.paper;
    return AnimatedBuilder(
      animation: Listenable.merge([_flight, _fade]),
      builder: (context, _) {
        final next = _next;
        final showNext = next != null && (_skip || _flight.isCompleted);
        final fading = showNext && !_skip && !_fade.isCompleted;
        return Stack(
          alignment: Alignment.center,
          fit: StackFit.expand,
          children: [
            if (showNext) next,
            if (!showNext || fading)
              BlockSemantics(
                child: AbsorbPointer(
                  child: Opacity(
                    opacity: 1 - Curves.easeInOut.transform(_fade.value),
                    child: ColoredBox(
                      color: background,
                      child: CustomPaint(
                        painter: _BoardingPass(
                          (_flight.value *
                                  _flight.duration!.inMilliseconds /
                                  _flightDuration.inMilliseconds)
                              .clamp(0.0, 1.0),
                          dark,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _BoardingPass extends CustomPainter {
  const _BoardingPass(this.progress, this.dark);

  // The native 1152px splash is exported at 4x, centered at 288pt/dp.
  static const nativeExtent = 288.0;
  static const _viewBox = 1024.0;
  static const _angle = -12 * math.pi / 180;
  static const _strokeEnd = 1250 / 1600;
  static const _seamX = 100.0;
  static const _cutTop = -150.0;
  static const _cutBottom = 150.0;
  static const _spread = 46.0;
  static const _tilt = 3 * math.pi / 180;
  static const _dashSpacing = 24.0;
  static const _dashLength = 12.0;
  static const _trailOpacity = .72;
  static const _releaseCurve = Cubic(.32, .72, .62, 1.24);
  static const _trailWidth = 5.0;
  static const _noseX = 32.0;
  static const _strokeExit = Offset(390, -190);
  static const _exitShrink = .8;

  // All control points are in the tilted ticket's coordinate system.
  // The approach turns below the ticket before climbing along the seam.
  static final _stroke =
      (Path()
            ..moveTo(_noseX, 0)
            ..cubicTo(150, 0, 128, 100, 55, 164)
            ..cubicTo(-18, 228, 40, 320, 72, 240)
            ..cubicTo(94, 185, 92, 95, _seamX, 0)
            ..cubicTo(108, -95, 126, -195, 180, -275)
            ..cubicTo(234, -355, 290, -425, 230, -455)
            ..cubicTo(170, -485, 55, -422, 66, -336)
            ..cubicTo(77, -250, 151, -190, 255, -190)
            ..cubicTo(295, -190, 350, -190, _strokeExit.dx, _strokeExit.dy))
          .computeMetrics()
          .first;
  static final _body = _half(true);
  static final _stub = _half(false);

  static Path _half(bool body) => Path.combine(
    PathOperation.intersect,
    _ticket,
    Path()..addRect(
      Rect.fromLTRB(body ? -300 : _seamX, -160, body ? _seamX : 300, 160),
    ),
  );

  final double progress;
  final bool dark;

  // Paths use the original viewBox coordinates from assets/branding/splash.svg.
  static final _ticket = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(-234, -150)
    ..lineTo(72, -150)
    ..arcToPoint(
      const Offset(128, -150),
      radius: const Radius.circular(28),
      clockwise: false,
    )
    ..lineTo(234, -150)
    ..quadraticBezierTo(276, -150, 276, -108)
    ..lineTo(276, 108)
    ..quadraticBezierTo(276, 150, 234, 150)
    ..lineTo(128, 150)
    ..arcToPoint(
      const Offset(72, 150),
      radius: const Radius.circular(28),
      clockwise: false,
    )
    ..lineTo(-234, 150)
    ..quadraticBezierTo(-276, 150, -276, 108)
    ..lineTo(-276, -108)
    ..quadraticBezierTo(-276, -150, -234, -150)
    ..close()
    ..addRect(const Rect.fromLTRB(89, -81, 111, -44))
    ..addRect(const Rect.fromLTRB(89, -18, 111, 18))
    ..addRect(const Rect.fromLTRB(89, 44, 111, 81));

  static final _plane = Path()
    ..moveTo(32, 0)
    ..quadraticBezierTo(26, -15, 8, -16)
    ..lineTo(-35, -16)
    ..lineTo(-86, -83)
    ..lineTo(-111, -83)
    ..lineTo(-87, -15)
    ..lineTo(-136, -12)
    ..lineTo(-158, -40)
    ..lineTo(-178, -40)
    ..lineTo(-168, 0)
    ..lineTo(-178, 40)
    ..lineTo(-158, 40)
    ..lineTo(-136, 12)
    ..lineTo(-87, 15)
    ..lineTo(-111, 83)
    ..lineTo(-86, 83)
    ..lineTo(-35, 16)
    ..lineTo(8, 16)
    ..quadraticBezierTo(26, 15, 32, 0)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = nativeExtent / _viewBox;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.rotate(_angle);

    final strokeT = const Interval(0, _strokeEnd).transform(progress);
    final exit = const Interval(_strokeEnd, 1).transform(progress);
    final drawn = _stroke.length * strokeT;
    final tangent = _stroke.getTangentForOffset(drawn)!;
    // The descending approach also crosses the ticket's bottom edge.
    final cutting = tangent.vector.dy < 0 || tangent.position.dy <= _cutTop;
    final cutDepth =
        (_cutBottom - tangent.position.dy) / (_cutBottom - _cutTop);
    final split = _releaseCurve.transform(
      cutting ? cutDepth.clamp(0.0, 1.0) : 0,
    );

    final coral = dark ? AppPalette.coralDark : AppPalette.coral;
    final trail = Paint()
      ..color = coral.withValues(alpha: _trailOpacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = _trailWidth
      ..strokeCap = StrokeCap.round;
    final coast = _stroke.length * (1 - _strokeEnd) / _strokeEnd;
    final reach = size.longestSide / scale + nativeExtent;
    final dx = coast * exit + reach * exit * exit;
    final strokeEndDistance = _stroke.length;
    final distance = drawn + dx;
    for (double d = 0; d < distance; d += _dashSpacing) {
      final end = math.min(d + _dashLength, distance);
      if (d < strokeEndDistance) {
        canvas.drawPath(_stroke.extractPath(d, end), trail);
      }
      if (end > strokeEndDistance) {
        canvas.drawLine(
          _strokeExit + Offset(math.max(0.0, d - strokeEndDistance), 0),
          _strokeExit + Offset(end - strokeEndDistance, 0),
          trail,
        );
      }
    }

    final ink = Paint()..color = dark ? AppPalette.paper : AppPalette.ink;
    if (split == 0) {
      canvas.drawPath(_ticket, ink);
    } else {
      for (final body in [true, false]) {
        final direction = body ? -1.0 : 1.0;
        canvas.save();
        canvas.translate(_seamX + direction * _spread * split, 0);
        canvas.rotate(direction * _tilt * split);
        canvas.translate(-_seamX, 0);
        canvas.drawPath(body ? _body : _stub, ink);
        canvas.restore();
      }
    }

    canvas.translate(tangent.position.dx + dx, tangent.position.dy);
    if (progress > 0) {
      canvas.rotate(math.atan2(tangent.vector.dy, tangent.vector.dx));
    }
    canvas.scale(1 - _exitShrink * exit);
    canvas.translate(-_noseX, 0);
    canvas.drawPath(_plane, Paint()..color = coral);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BoardingPass old) =>
      progress != old.progress || dark != old.dark;
}
