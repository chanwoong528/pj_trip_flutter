import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:pj_trip/constant/app_theme.dart';

/// 테두리 없는 입력칸. 기본은 bgGrouped 채움이고,
/// [isFilled]가 false면 떠 있는 바 안에 넣을 수 있게 배경 없이 그린다.
class CustomTextField extends StatelessWidget {
  const CustomTextField({
    super.key,
    required this.controller,
    required this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.keyboardType = TextInputType.text,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.isFilled = true,
    this.enabled = true,
    this.focusNode,
  });

  final TextEditingController controller;
  final String hintText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool isFilled;
  final bool enabled;
  final FocusNode? focusNode;

  static const _fontSize = 16.0;

  static double _lineHeight(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(_fontSize) *
      AppTextStyles.body.height!;

  /// 기본 크기는 지도 상단 바와 맞추고, 큰 글자는 한 줄 높이와 위아래 여백을 확보한다.
  static double floatingHeight(BuildContext context) => math.max(
    AppSizes.floatingBarHeight,
    _lineHeight(context) + 2 * AppSpacing.xs,
  );

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    const noBorder = OutlineInputBorder(borderSide: BorderSide.none);
    final hintStyle = AppTextStyles.body.copyWith(
      color: colors.inkMuted,
      fontSize: _fontSize,
    );

    return TextField(
      controller: controller,
      enabled: enabled,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textAlignVertical: isFilled ? null : TextAlignVertical.center,
      style: AppTextStyles.body.copyWith(
        color: colors.ink,
        fontSize: _fontSize,
      ),
      decoration: InputDecoration(
        // 빈 검색창도 지우기 버튼이 있을 때와 같은 높이를 써서 글줄이 움직이지 않게 한다.
        isDense: isFilled ? null : false,
        // 지도 위 검색 바는 양쪽에 버튼이 있다. 안내만 남은 폭에 맞춘다.
        hintText: isFilled ? hintText : null,
        hintStyle: hintStyle,
        hint: isFilled
            ? null
            : SizedBox(
                height: _lineHeight(context),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(hintText, style: hintStyle, maxLines: 1),
                ),
              ),
        contentPadding: isFilled ? null : const EdgeInsets.all(AppSpacing.xs),
        filled: isFilled,
        prefixIcon: prefixIcon == null
            ? null
            : Icon(prefixIcon, color: colors.inkMuted, size: 20),
        prefixIconConstraints: const BoxConstraints(
          minWidth: AppSizes.touchTarget,
          minHeight: AppSizes.touchTarget,
        ),
        suffixIcon: suffixIcon,
        border: isFilled ? null : noBorder,
        enabledBorder: isFilled ? null : noBorder,
        focusedBorder: isFilled ? null : noBorder,
      ),
    );
  }
}
