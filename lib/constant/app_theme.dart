import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 디자인 A "보딩패스" 토큰 한 곳. 색·글자·간격·반경·그림자는 여기 값만 쓴다.

/// 본문 글꼴.
const String kAppFontFamily = 'Pretendard';

/// 도시명·화면 제목 명조.
const String kSerifFontFamily = 'GowunBatang';

/// 코드·날짜·숫자 라벨 모노.
const String kMonoFontFamily = 'IBMPlexMono';

/// 테마 밖(지도 마커 비트맵처럼 Theme이 없는 곳)에서도 쓰는 원색 값.
/// 라이트 토큰과 같은 값이다.
abstract final class AppPalette {
  static const Color coral = Color(0xFFE2553A);
  static const Color coralDark = Color(0xFFFF7A5C);
  static const Color ink = Color(0xFF1C2740);
  static const Color paper = Color(0xFFF6F1E7);
  static const Color lineStrong = Color(0xFFCFC5B0);
  static const Color lineStrongDark = Color(0xFF3A4560);
  static const Color danger = Color(0xFFD93A3A);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  /// 그림자 색(ink 기반).
  static const Color shadowInk = Color(0xFF1C2740);

  // 장소 분류 색. 흰 아이콘을 올리므로 모두 흰색 대비 3:1 이상이다(먹거리 3.75, 나머지 4.9 이상).
  // 지도는 다크 모드에서도 밝아서 라이트·다크 구분 없이 같은 색을 쓴다.
  static const Color categoryFood = coral;
  static const Color categoryDrink = Color(0xFF8A5A3B);
  static const Color categorySight = Color(0xFF1F7A8C);
  static const Color categoryStay = Color(0xFF5A4FA3);
  static const Color categoryShop = Color(0xFFB23A6B);
  static const Color categoryMove = Color(0xFF2E7D4F);
  static const Color categoryEtc = Color(0xFF5B6475);

  // 여행 티켓 머리 띠 색. 겹쳐 쌓인 티켓을 구분하도록 ink와 같은 깊고 차분한 계열에서 색조만 바꾼다.
  // 라이트는 진한 색 위에 밝은 글자(onInk = paper), 다크는 옅은 색 위에 어두운 글자(onInk = 다크 bg).
  // 모두 그 글자색과 대비 4.5:1 이상이다.
  static const List<Color> ticketHeadersLight = [
    ink, // 남색
    Color(0xFF1F4E5A), // 청록
    Color(0xFF45325E), // 자주
    Color(0xFF2B4B3B), // 숲
    Color(0xFF5E2B37), // 버건디
    Color(0xFF2F4068), // 슬레이트 블루
  ];
  static const List<Color> ticketHeadersDark = [
    Color(0xFFF3EEE3), // 크림
    Color(0xFFD5E7EA), // 옅은 청록
    Color(0xFFE3DAF0), // 옅은 자주
    Color(0xFFD8E8DB), // 옅은 숲
    Color(0xFFF1D9DC), // 옅은 버건디
    Color(0xFFD9E1F2), // 옅은 슬레이트 블루
  ];
}

/// 밝기별 색 토큰. `AppColors.of(context)`로 읽는다.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.bgDeep,
    required this.ticket,
    required this.ink,
    required this.inkSub,
    required this.inkMuted,
    required this.line,
    required this.lineStrong,
    required this.coral,
    required this.coralWeak,
    required this.danger,
  });

  /// 화면 바탕(종이).
  final Color bg;

  /// 바깥·지도 패널 뒤, 눌린 바탕, 비활성 버튼.
  final Color bgDeep;

  /// 카드 면, 입력칸, 지도 위 떠 있는 바.
  final Color ticket;

  /// 본문 글자, 주 버튼 배경, 선택 칩.
  final Color ink;
  final Color inkSub;

  /// 라벨·보조 글자.
  final Color inkMuted;

  /// 점선·구분선.
  final Color line;

  /// 칩 테두리, 손잡이, 다른 일차 마커.
  final Color lineStrong;

  /// 포인트 한 색.
  final Color coral;
  final Color coralWeak;
  final Color danger;

  /// coral 위 글자.
  Color get onCoral => AppPalette.white;

  /// ink 배경 위 글자(주 버튼·스낵바·선택 칩).
  Color get onInk => bg;

  static const AppColors light = AppColors(
    bg: AppPalette.paper,
    bgDeep: Color(0xFFE9E1D2),
    ticket: Color(0xFFFFFDF8),
    ink: AppPalette.ink,
    inkSub: Color(0xFF4A5468),
    inkMuted: Color(0xFF6D6658),
    line: Color(0xFFE3DACA),
    lineStrong: AppPalette.lineStrong,
    coral: AppPalette.coral,
    coralWeak: Color(0xFFFBE3DC),
    danger: AppPalette.danger,
  );

  static const AppColors dark = AppColors(
    bg: Color(0xFF121826),
    bgDeep: Color(0xFF0C111C),
    ticket: Color(0xFF1B2336),
    ink: Color(0xFFF3EEE3),
    inkSub: Color(0xFFB9C0CF),
    inkMuted: Color(0xFF959DAE),
    line: Color(0xFF2A3348),
    lineStrong: AppPalette.lineStrongDark,
    coral: AppPalette.coralDark,
    coralWeak: Color(0xFF3A2220),
    danger: Color(0xFFFF6B6B),
  );

  static AppColors of(BuildContext context) {
    return Theme.of(context).extension<AppColors>() ?? light;
  }

  @override
  AppColors copyWith({
    Color? bg,
    Color? bgDeep,
    Color? ticket,
    Color? ink,
    Color? inkSub,
    Color? inkMuted,
    Color? line,
    Color? lineStrong,
    Color? coral,
    Color? coralWeak,
    Color? danger,
  }) {
    return AppColors(
      bg: bg ?? this.bg,
      bgDeep: bgDeep ?? this.bgDeep,
      ticket: ticket ?? this.ticket,
      ink: ink ?? this.ink,
      inkSub: inkSub ?? this.inkSub,
      inkMuted: inkMuted ?? this.inkMuted,
      line: line ?? this.line,
      lineStrong: lineStrong ?? this.lineStrong,
      coral: coral ?? this.coral,
      coralWeak: coralWeak ?? this.coralWeak,
      danger: danger ?? this.danger,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      bg: mix(bg, other.bg),
      bgDeep: mix(bgDeep, other.bgDeep),
      ticket: mix(ticket, other.ticket),
      ink: mix(ink, other.ink),
      inkSub: mix(inkSub, other.inkSub),
      inkMuted: mix(inkMuted, other.inkMuted),
      line: mix(line, other.line),
      lineStrong: mix(lineStrong, other.lineStrong),
      coral: mix(coral, other.coral),
      coralWeak: mix(coralWeak, other.coralWeak),
      danger: mix(danger, other.danger),
    );
  }
}

/// 글자 토큰(색 없음). 색은 쓰는 곳에서 `copyWith(color: ...)`로 정한다.
/// 한글 자간: 제목 -0.4 ~ -0.6, 본문 -0.2. 줄높이: 제목 1.3, 본문 1.4.
abstract final class AppTextStyles {
  static const double _titleHeight = 1.3;
  static const double _bodyHeight = 1.4;
  static const double _bodyLetterSpacing = -0.2;

  /// 모노 글꼴에 없는 한글은 본문 글꼴로 그린다.
  static const List<String> _monoFallback = [kAppFontFamily];

  /// 화면 큰 제목(홈 "나의 여행"). 명조 30 Bold.
  static const TextStyle largeTitle = TextStyle(
    fontFamily: kSerifFontFamily,
    fontSize: 30,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: _titleHeight,
  );

  /// 지도 패널 머리 도시명. 명조 24 Bold.
  static const TextStyle panelTitle = TextStyle(
    fontFamily: kSerifFontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    height: _titleHeight,
  );

  /// 시트 제목·여행 만들기 도시명. 명조 22 Bold.
  static const TextStyle cityTitle = TextStyle(
    fontFamily: kSerifFontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    height: _titleHeight,
  );

  static const TextStyle title = TextStyle(
    fontFamily: kAppFontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    height: _titleHeight,
  );

  static const TextStyle headline = TextStyle(
    fontFamily: kAppFontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
    height: _titleHeight,
  );

  /// 장소 행 제목(지도 패널, 검색 결과).
  static const TextStyle rowTitle = TextStyle(
    fontFamily: kAppFontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
    height: _titleHeight,
  );

  static const TextStyle body = TextStyle(
    fontFamily: kAppFontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    letterSpacing: _bodyLetterSpacing,
    height: _bodyHeight,
  );

  static const TextStyle button = TextStyle(
    fontFamily: kAppFontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: _bodyLetterSpacing,
    height: _bodyHeight,
  );

  static const TextStyle buttonLarge = TextStyle(
    fontFamily: kAppFontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
    height: _titleHeight,
  );

  static const TextStyle sub = TextStyle(
    fontFamily: kAppFontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: _bodyLetterSpacing,
    height: _bodyHeight,
  );

  static const TextStyle subRegular = TextStyle(
    fontFamily: kAppFontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: _bodyLetterSpacing,
    height: _bodyHeight,
  );

  static const TextStyle subStrong = TextStyle(
    fontFamily: kAppFontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: _bodyLetterSpacing,
    height: _bodyHeight,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: kAppFontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    letterSpacing: _bodyLetterSpacing,
    height: _bodyHeight,
  );

  /// 입력칸 위 라벨.
  static const TextStyle fieldLabel = TextStyle(
    fontFamily: kAppFontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    letterSpacing: _bodyLetterSpacing,
    height: _bodyHeight,
  );

  /// 번호 배지·마커 숫자. 모노 13 SemiBold.
  static const TextStyle badgeNumber = TextStyle(
    fontFamily: kMonoFontFamily,
    fontFamilyFallback: _monoFallback,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1,
  );

  /// 티켓 출발·도착 코드. 모노 26 SemiBold.
  static const TextStyle monoCode = TextStyle(
    fontFamily: kMonoFontFamily,
    fontFamilyFallback: _monoFallback,
    fontSize: 26,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
    height: 1.15,
  );

  /// 대문자 모노 라벨(DATE, MY TRIPS 등). 10~11px, 자간 1.5.
  static const TextStyle monoLabel = TextStyle(
    fontFamily: kMonoFontFamily,
    fontFamilyFallback: _monoFallback,
    fontSize: 10,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.5,
    height: 1.3,
  );

  /// 화면·패널 머리의 모노 라벨. 11px, 자간 2.
  static const TextStyle monoLabelLarge = TextStyle(
    fontFamily: kMonoFontFamily,
    fontFamilyFallback: _monoFallback,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 2,
    height: 1.3,
  );

  /// 일차 칩 "DAY 01". 모노 12 SemiBold.
  static const TextStyle monoChip = TextStyle(
    fontFamily: kMonoFontFamily,
    fontFamilyFallback: _monoFallback,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
    height: 1.2,
  );

  /// 타임라인 방문 시각. 모노 12.
  static const TextStyle monoTime = TextStyle(
    fontFamily: kMonoFontFamily,
    fontFamilyFallback: _monoFallback,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    height: 1.3,
  );

  static const TextStyle micro = TextStyle(
    fontFamily: kAppFontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: _bodyLetterSpacing,
    height: _bodyHeight,
  );

  static const TextStyle emoji = TextStyle(fontSize: 48, height: 1.2);
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 20;
  static const double xxl = 24;

  /// 화면 좌우 여백.
  static const double screen = 20;
}

abstract final class AppRadius {
  /// 칩(일차 칩·상태 칩).
  static const double chip = 10;

  /// 입력칸·지도 위 떠 있는 바·다이얼로그 버튼.
  static const double control = 14;

  /// PrimaryButton·썸네일.
  static const double card = 16;

  /// 티켓 카드(홈 여행 카드, 추천 여행지 카드).
  static const double ticket = 18;
  static const double feature = 18;
  static const double dialog = 20;

  /// 시트·패널 상단.
  static const double sheet = 26;
  static const double pill = 999;
}

abstract final class AppSizes {
  static const double primaryButtonHeight = 56;
  static const double dialogButtonHeight = 48;
  static const double smallButtonHeight = 34;
  static const double inputHeight = 52;
  static const double searchFieldHeight = 44;

  /// 일차 칩 높이.
  static const double pillHeight = 34;
  static const double floatingBarHeight = 48;
  static const double icon = 22;
  static const double touchTarget = 44;
  static const double handleWidth = 36;
  static const double handleHeight = 4;
  static const double numberBadge = 24;
  static const double thumbnail = 56;
  static const double stepperButton = 36;

  /// 일정 타임라인 왼쪽 시각 열 너비.
  static const double timelineColumn = 40;

  /// 점선 두께(티켓 가로 점선, 타임라인 세로 점선).
  static const double dashStroke = 2;
}

abstract final class AppShadows {
  /// 베이지 바닥 위에 놓인 종이 티켓: 맞닿는 그림자 0 1 2 rgba(28,39,64,.16)와
  /// 아래로만 번지는 들뜬 그림자 0 6 16 -4 rgba(28,39,64,.20).
  /// 음수 퍼짐으로 위쪽 번짐을 줄여, 절취선 아래 조각의 그림자가 위 조각을 덮지 않게 한다.
  static const List<BoxShadow> ticket = [
    BoxShadow(color: Color(0x291C2740), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(
      color: Color(0x331C2740),
      offset: Offset(0, 6),
      blurRadius: 16,
      spreadRadius: -4,
    ),
  ];

  /// 지도 위에 떠 있는 것(검색 바, 후보 카드): 0 4 14 rgba(28,39,64,.12).
  static const List<BoxShadow> floating = [
    BoxShadow(color: Color(0x1F1C2740), offset: Offset(0, 4), blurRadius: 14),
  ];

  /// 지도 위로 올라온 패널(그림자가 위로 진다).
  static const List<BoxShadow> panel = [
    BoxShadow(color: Color(0x1F1C2740), offset: Offset(0, -4), blurRadius: 14),
  ];
}

/// 사진 카드 아래쪽 글자를 읽히게 하는 어둠.
abstract final class AppGradients {
  static const List<Color> photoScrim = [Color(0x001C2740), Color(0xA61C2740)];
  static const List<double> photoScrimStops = [0.45, 1.0];
}

/// 누름 피드백: 물결 대신 살짝 어두워진다.
const double kPressedOverlayOpacity = 0.06;

/// 버튼 모양 모음. 공통 버튼 위젯과, 테스트가 위젯 종류를 찾는 곳에서 같이 쓴다.
abstract final class AppButtonStyles {
  static WidgetStateProperty<Color?> _pressedOverlay(Color base) {
    return WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.pressed)
          ? base.withValues(alpha: kPressedOverlayOpacity)
          : Colors.transparent,
    );
  }

  static ButtonStyle _filled({
    required Color background,
    required Color foreground,
    required AppColors colors,
    required double height,
    required double radius,
    required TextStyle textStyle,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.xl,
    ),
  }) {
    return ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled) ? colors.bgDeep : background,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? colors.inkMuted
            : foreground,
      ),
      overlayColor: _pressedOverlay(AppPalette.black),
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      side: const WidgetStatePropertyAll(BorderSide.none),
      minimumSize: WidgetStatePropertyAll(Size(0, height)),
      maximumSize: WidgetStatePropertyAll(Size(double.infinity, height)),
      padding: WidgetStatePropertyAll(padding),
      textStyle: WidgetStatePropertyAll(textStyle),
      iconSize: const WidgetStatePropertyAll(20),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      splashFactory: NoSplash.splashFactory,
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
    );
  }

  /// 주 행동: ink 배경 + bg 글자.
  static ButtonStyle primary(AppColors colors) => _filled(
    background: colors.ink,
    foreground: colors.onInk,
    colors: colors,
    height: AppSizes.primaryButtonHeight,
    radius: AppRadius.card,
    textStyle: AppTextStyles.buttonLarge,
  );

  static ButtonStyle danger(AppColors colors) => _filled(
    background: colors.danger,
    foreground: colors.onCoral,
    colors: colors,
    height: AppSizes.dialogButtonHeight,
    radius: AppRadius.control,
    textStyle: AppTextStyles.button,
  );

  static ButtonStyle weak(AppColors colors) => _filled(
    background: colors.coralWeak,
    foreground: colors.coral,
    colors: colors,
    height: AppSizes.primaryButtonHeight,
    radius: AppRadius.card,
    textStyle: AppTextStyles.buttonLarge,
  );

  static ButtonStyle weakSmall(AppColors colors) => _filled(
    background: colors.coralWeak,
    foreground: colors.coral,
    colors: colors,
    height: AppSizes.smallButtonHeight,
    radius: AppRadius.pill,
    textStyle: AppTextStyles.subStrong,
    padding: const EdgeInsets.symmetric(horizontal: 14),
  );

  /// 회색 보조(다이얼로그 취소 등).
  static ButtonStyle neutral(AppColors colors, {double? height}) => _filled(
    background: colors.bgDeep,
    foreground: colors.ink,
    colors: colors,
    height: height ?? AppSizes.dialogButtonHeight,
    radius: AppRadius.control,
    textStyle: AppTextStyles.button,
  );

  /// 다이얼로그 확인(ink, 높이 48).
  static ButtonStyle dialogPrimary(AppColors colors) => _filled(
    background: colors.ink,
    foreground: colors.onInk,
    colors: colors,
    height: AppSizes.dialogButtonHeight,
    radius: AppRadius.control,
    textStyle: AppTextStyles.button,
  );

  static ButtonStyle text(AppColors colors) {
    return ButtonStyle(
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? colors.inkMuted
            : colors.coral,
      ),
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      overlayColor: _pressedOverlay(colors.coral),
      textStyle: const WidgetStatePropertyAll(AppTextStyles.button),
      iconSize: const WidgetStatePropertyAll(18),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpacing.m, vertical: AppSpacing.s),
      ),
      minimumSize: const WidgetStatePropertyAll(Size(0, AppSizes.touchTarget)),
      splashFactory: NoSplash.splashFactory,
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
      ),
    );
  }
}

class AppTheme {
  static ThemeData get lightTheme => _build(AppColors.light, Brightness.light);

  static ThemeData get darkTheme => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: c.coral,
      onPrimary: c.onCoral,
      primaryContainer: c.coralWeak,
      onPrimaryContainer: c.coral,
      secondary: c.coral,
      onSecondary: c.onCoral,
      secondaryContainer: c.coralWeak,
      onSecondaryContainer: c.coral,
      error: c.danger,
      onError: c.onCoral,
      surface: c.bg,
      onSurface: c.ink,
      onSurfaceVariant: c.inkSub,
      surfaceContainerLowest: c.bg,
      surfaceContainerLow: c.ticket,
      surfaceContainer: c.ticket,
      surfaceContainerHigh: c.ticket,
      surfaceContainerHighest: c.bgDeep,
      outline: c.line,
      outlineVariant: c.line,
      surfaceTint: Colors.transparent,
      shadow: AppPalette.shadowInk,
    );

    TextStyle colored(TextStyle style, Color color) =>
        style.copyWith(color: color);

    final textTheme = TextTheme(
      displayLarge: colored(AppTextStyles.largeTitle, c.ink),
      displayMedium: colored(AppTextStyles.largeTitle, c.ink),
      displaySmall: colored(AppTextStyles.largeTitle, c.ink),
      headlineLarge: colored(AppTextStyles.largeTitle, c.ink),
      headlineMedium: colored(AppTextStyles.title, c.ink),
      headlineSmall: colored(AppTextStyles.title, c.ink),
      titleLarge: colored(AppTextStyles.title, c.ink),
      titleMedium: colored(AppTextStyles.headline, c.ink),
      titleSmall: colored(AppTextStyles.subStrong, c.ink),
      bodyLarge: colored(AppTextStyles.body, c.ink),
      bodyMedium: colored(AppTextStyles.body, c.ink),
      bodySmall: colored(AppTextStyles.caption, c.inkMuted),
      labelLarge: colored(AppTextStyles.button, c.ink),
      labelMedium: colored(AppTextStyles.fieldLabel, c.inkSub),
      labelSmall: colored(AppTextStyles.micro, c.inkMuted),
    );

    final lineBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
      borderSide: BorderSide(color: c.line),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: kAppFontFamily,
      colorScheme: colorScheme,
      textTheme: textTheme,
      primaryColor: c.coral,
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      cardColor: c.ticket,
      dividerColor: c.line,
      hintColor: c.inkMuted,
      disabledColor: c.inkMuted,
      // Material 물결을 지운다. 누름은 버튼별 overlay(어둡게)로만 보여 준다.
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      iconTheme: IconThemeData(color: c.ink, size: AppSizes.icon),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (context) =>
            const Icon(CupertinoIcons.chevron_back, size: AppSizes.icon),
        closeButtonIconBuilder: (context) =>
            const Icon(CupertinoIcons.xmark, size: AppSizes.icon),
      ),
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: brightness,
        primaryColor: c.coral,
        textTheme: CupertinoTextThemeData(
          textStyle: colored(AppTextStyles.body, c.ink),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        centerTitle: true,
        titleTextStyle: colored(AppTextStyles.headline, c.ink),
        iconTheme: IconThemeData(color: c.ink, size: AppSizes.icon),
        actionsIconTheme: IconThemeData(color: c.ink, size: AppSizes.icon),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      cardTheme: CardThemeData(
        color: c.ticket,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.ticket),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.ticket,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.l,
          vertical: 15,
        ),
        border: lineBorder,
        enabledBorder: lineBorder,
        disabledBorder: lineBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: c.ink, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: c.danger, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: c.danger, width: 1.5),
        ),
        hintStyle: colored(AppTextStyles.body, c.inkMuted),
        labelStyle: colored(AppTextStyles.fieldLabel, c.inkSub),
        floatingLabelStyle: colored(AppTextStyles.fieldLabel, c.inkSub),
        helperStyle: colored(AppTextStyles.caption, c.inkMuted),
        errorStyle: colored(AppTextStyles.caption, c.danger),
        counterStyle: colored(AppTextStyles.caption, c.inkMuted),
        prefixIconColor: c.inkMuted,
        suffixIconColor: c.inkMuted,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.coral,
        selectionHandleColor: c.coral,
        selectionColor: c.coral.withValues(alpha: 0.25),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: AppButtonStyles.primary(c),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: AppButtonStyles.primary(c),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: AppButtonStyles.neutral(c, height: AppSizes.inputHeight),
      ),
      textButtonTheme: TextButtonThemeData(style: AppButtonStyles.text(c)),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? c.inkMuted.withValues(alpha: 0.5)
                : c.ink,
          ),
          overlayColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.pressed)
                ? c.ink.withValues(alpha: kPressedOverlayOpacity)
                : Colors.transparent,
          ),
          iconSize: const WidgetStatePropertyAll(AppSizes.icon),
          minimumSize: const WidgetStatePropertyAll(
            Size.square(AppSizes.touchTarget),
          ),
          splashFactory: NoSplash.splashFactory,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.transparent,
        selectedColor: c.ink,
        disabledColor: Colors.transparent,
        side: BorderSide(color: c.lineStrong, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        showCheckmark: false,
        elevation: 0,
        pressElevation: 0,
        labelStyle: colored(AppTextStyles.monoChip, c.inkSub),
        secondaryLabelStyle: colored(AppTextStyles.monoChip, c.onInk),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        labelPadding: EdgeInsets.zero,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.ink,
        contentTextStyle: AppTextStyles.body.copyWith(color: c.onInk),
        actionTextColor: c.coral,
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          0,
          AppSpacing.screen,
          AppSpacing.m,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.dialog),
        ),
        titleTextStyle: colored(AppTextStyles.cityTitle, c.ink),
        contentTextStyle: colored(AppTextStyles.body, c.inkSub),
        actionsPadding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        modalBackgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.ticket,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: AppPalette.shadowInk.withValues(alpha: 0.2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        textStyle: colored(AppTextStyles.body, c.ink),
        labelTextStyle: WidgetStatePropertyAll(
          colored(AppTextStyles.body, c.ink),
        ),
        iconColor: c.ink,
        menuPadding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screen,
        ),
        titleTextStyle: colored(AppTextStyles.rowTitle, c.ink),
        subtitleTextStyle: colored(AppTextStyles.caption, c.inkMuted),
        iconColor: c.inkMuted,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.coral,
        circularTrackColor: Colors.transparent,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: c.ink,
          borderRadius: BorderRadius.circular(AppSpacing.s),
        ),
        textStyle: AppTextStyles.caption.copyWith(color: c.onInk),
      ),
      extensions: [c],
    );
  }
}
