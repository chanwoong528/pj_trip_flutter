import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/screens/launch_record.dart';
import 'package:pj_trip/screens/screen_startup_failure.dart';
import 'package:pj_trip/utils/safe_log.dart';

/// 스플래시 한 번의 시간 배분: 비행, 끝 장면에서 멈춤, 다음 화면으로 페이드.
class SplashTiming {
  const SplashTiming({
    required this.flight,
    required this.hold,
    required this.fade,
  });

  /// 설치 후 첫 실행: 탑승권을 가르는 전체 비행.
  static const full = SplashTiming(
    flight: Duration(milliseconds: 1600),
    hold: Duration(milliseconds: 200),
    fade: Duration(milliseconds: 320),
  );

  /// 그다음 실행: 같은 비행을 빠르게(페이드 포함 0.6초 안팎).
  /// 시작 준비가 이보다 늦으면 준비가 끝나는 즉시 넘어간다.
  static const short = SplashTiming(
    flight: Duration(milliseconds: 440),
    hold: Duration.zero,
    fade: Duration(milliseconds: 180),
  );

  final Duration flight;
  final Duration hold;
  final Duration fade;

  Duration get flightWithHold => flight + hold;
}

/// 앱 시작 화면. 탑승권 애니메이션을 보여 주는 동안 [loadNextScreen]으로 앱을 준비한다.
///
/// 준비에 실패하면 [ScreenStartupFailure]를 보여 주고, [다시 시도]를 누르면
/// [loadNextScreen]을 처음부터 다시 부른다. 오류 상세는 [FlutterError.reportError]로 보고한다.
class ScreenSplash extends StatefulWidget {
  const ScreenSplash({
    super.key,
    required this.loadNextScreen,
    required this.launchRecord,
  });

  final Future<Widget> Function() loadNextScreen;
  final LaunchRecord launchRecord;

  @override
  State<ScreenSplash> createState() => _ScreenSplashState();
}

class _ScreenSplashState extends State<ScreenSplash>
    with TickerProviderStateMixin {
  SplashTiming _timing = SplashTiming.full;
  late final _flight = AnimationController(
    vsync: this,
    duration: _timing.flightWithHold,
  );
  late final _fade = AnimationController(vsync: this, duration: _timing.fade);
  Widget? _next;
  bool _skip = false;

  @override
  void initState() {
    super.initState();
    _loadNextScreen();
    _flight.addStatusListener((status) {
      if (status == AnimationStatus.completed) _startFade();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _startFlight());
  }

  /// 첫 실행인지 확인한 뒤 그에 맞는 길이로 비행을 시작한다.
  /// 확인하는 동안은 네이티브 스플래시와 같은 첫 장면이 그대로 보인다.
  Future<void> _startFlight() async {
    final isFirstLaunch = await _readIsFirstLaunch();
    if (!mounted || _skip) return;
    _timing = isFirstLaunch ? SplashTiming.full : SplashTiming.short;
    _flight.duration = _timing.flightWithHold;
    _fade.duration = _timing.fade;
    _flight.forward();
  }

  Future<bool> _readIsFirstLaunch() async {
    try {
      return await widget.launchRecord.isFirstLaunch();
    } catch (error) {
      logErrorSafely('Failed to read the launch record', error);
      return false;
    }
  }

  Future<void> _rememberLaunch() async {
    try {
      await widget.launchRecord.markLaunched();
    } catch (error) {
      logErrorSafely('Failed to save the launch record', error);
    }
  }

  Future<void> _loadNextScreen() async {
    try {
      final screen = await widget.loadNextScreen();
      if (!mounted) return;
      setState(() => _next = screen);
      unawaited(_rememberLaunch());
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'pj_trip startup',
        ),
      );
      if (!mounted) return;
      setState(
        () => _next = ScreenStartupFailure(onRetry: _loadNextScreen),
      );
    }
    _startFade();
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

  /// 비행 구간만의 진행도(끝 장면에서 멈추는 시간은 1로 고정).
  double get _flightProgress {
    final flightMs = _timing.flight.inMilliseconds;
    if (flightMs == 0) return 1;
    final elapsedMs = _flight.value * _timing.flightWithHold.inMilliseconds;
    return (elapsedMs / flightMs).clamp(0.0, 1.0);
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
        final splash = Opacity(
          opacity: 1 - Curves.easeInOut.transform(_fade.value),
          child: ColoredBox(
            color: background,
            child: CustomPaint(painter: _BoardingPass(_flightProgress, dark)),
          ),
        );
        return Stack(
          alignment: Alignment.center,
          fit: StackFit.expand,
          children: [
            if (showNext) next,
            // 다음 화면이 준비되면 페이드 중에도 바로 만질 수 있게 한다.
            if (fading)
              IgnorePointer(child: ExcludeSemantics(child: splash))
            else if (!showNext)
              BlockSemantics(child: AbsorbPointer(child: splash)),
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
