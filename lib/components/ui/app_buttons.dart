import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:pj_trip/constant/app_theme.dart';

/// 화면의 주 행동. 높이 56, 반경 16, primary 배경.
/// 접근성·테스트에서 주 버튼으로 찾을 수 있게 [ElevatedButton](그림자 0)을 쓴다.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return SizedBox(
      width: double.infinity,
      height: AppSizes.primaryButtonHeight,
      child: ElevatedButton(
        style: AppButtonStyles.primary(colors),
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? const CupertinoActivityIndicator()
            : _ButtonLabel(label: label, icon: icon),
      ),
    );
  }
}

/// primaryWeak 배경 + primary 글자. [isSmall]이면 높이 34(목록 행 끝 버튼).
class WeakButton extends StatelessWidget {
  const WeakButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isSmall = false,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isSmall;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final style = isSmall
        ? AppButtonStyles.weakSmall(colors)
        : AppButtonStyles.weak(colors);

    return FilledButton(
      style: style,
      onPressed: isLoading ? null : onPressed,
      child: isLoading
          ? const CupertinoActivityIndicator(radius: 8)
          : _ButtonLabel(label: label, icon: icon),
    );
  }
}

class _ButtonLabel extends StatelessWidget {
  const _ButtonLabel({required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    // 좁은 화면에서도 버튼의 동작을 끝까지 읽을 수 있게 한다.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon), const SizedBox(width: 6)],
          Text(label, maxLines: 1, softWrap: false),
        ],
      ),
    );
  }
}

/// 다이얼로그 하단 가로 버튼 2개: 취소(회색) + 확인(primary 또는 danger), 높이 48.
/// 테스트·접근성에서 버튼으로 찾을 수 있도록 둘 다 [TextButton]이다.
class DialogButtonRow extends StatelessWidget {
  const DialogButtonRow({
    super.key,
    required this.cancelLabel,
    required this.onCancel,
    required this.confirmLabel,
    required this.onConfirm,
    this.isDanger = false,
  });

  final String cancelLabel;
  final VoidCallback? onCancel;
  final String confirmLabel;
  final VoidCallback? onConfirm;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final confirmStyle = isDanger
        ? AppButtonStyles.danger(colors)
        : AppButtonStyles.dialogPrimary(colors);

    return Row(
      children: [
        Expanded(
          child: TextButton(
            style: AppButtonStyles.neutral(colors),
            onPressed: onCancel,
            child: _ButtonLabel(label: cancelLabel),
          ),
        ),
        const SizedBox(width: AppSpacing.s),
        Expanded(
          child: TextButton(
            style: confirmStyle,
            onPressed: onConfirm,
            child: _ButtonLabel(label: confirmLabel),
          ),
        ),
      ],
    );
  }
}

/// 입력칸 위 라벨(13/500 textSub)과 입력칸.
class FieldLabel extends StatelessWidget {
  const FieldLabel({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTextStyles.fieldLabel.copyWith(color: colors.inkSub),
        ),
        const SizedBox(height: AppSpacing.s),
        child,
      ],
    );
  }
}

/// 누르는 동안 배경이 살짝 어두워지는 영역(물결 없음).
/// 목록 행·도시 카드처럼 버튼 모양이 아닌 탭 영역에 쓴다.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.onTap,
    required this.child,
    this.borderRadius = BorderRadius.zero,
    this.color = Colors.transparent,
    this.scaleOnPress = false,
    this.pressedOverlayColor,
  });

  final VoidCallback? onTap;
  final Widget child;
  final BorderRadius borderRadius;
  final Color color;

  /// true면 어두워지는 대신 0.98로 살짝 줄어든다(사진 카드용).
  final bool scaleOnPress;

  /// 눌렀을 때 덮는 색. 없으면 ink. 남색 바탕 위에서는 흰색처럼 밝은 색을 넘긴다.
  final Color? pressedOverlayColor;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  static const Duration _pressDuration = Duration(milliseconds: 90);
  static const double _pressedScale = 0.98;

  bool _isPressed = false;

  void _setPressed(bool isPressed) {
    if (_isPressed == isPressed) return;
    setState(() => _isPressed = isPressed);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isEnabled = widget.onTap != null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final scaleOnPress = widget.scaleOnPress && !reduceMotion;
    final showsOverlay = _isPressed && !scaleOnPress;
    final overlay = (widget.pressedOverlayColor ?? colors.ink).withValues(
      alpha: kPressedOverlayOpacity,
    );

    final content = AnimatedContainer(
      duration: reduceMotion ? Duration.zero : _pressDuration,
      decoration: BoxDecoration(
        color: showsOverlay
            ? Color.alphaBlend(overlay, widget.color)
            : widget.color,
        borderRadius: widget.borderRadius,
      ),
      child: widget.child,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: isEnabled ? (_) => _setPressed(true) : null,
      onTapUp: isEnabled ? (_) => _setPressed(false) : null,
      onTapCancel: isEnabled ? () => _setPressed(false) : null,
      child: scaleOnPress
          ? AnimatedScale(
              scale: _isPressed ? _pressedScale : 1,
              duration: _pressDuration,
              child: content,
            )
          : content,
    );
  }
}

/// 원형 회색 아이콘 버튼(기간 스테퍼 등). 지름 36, bgGrouped.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        backgroundColor: colors.bgDeep,
        disabledBackgroundColor: colors.bgDeep,
        foregroundColor: colors.ink,
        disabledForegroundColor: colors.inkMuted.withValues(alpha: 0.5),
        fixedSize: const Size.square(AppSizes.stepperButton),
        minimumSize: const Size.square(AppSizes.stepperButton),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    );
  }
}
