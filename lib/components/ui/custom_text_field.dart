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

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    const noBorder = OutlineInputBorder(borderSide: BorderSide.none);

    return TextField(
      controller: controller,
      enabled: enabled,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: AppTextStyles.body.copyWith(color: colors.ink, fontSize: 16),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: AppTextStyles.body.copyWith(
          color: colors.inkMuted,
          fontSize: 16,
        ),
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
