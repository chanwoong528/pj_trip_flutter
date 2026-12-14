import 'package:flutter/material.dart';

import 'package:pj_trip/constant/app_theme.dart';

/// 일차 고르기 등에 쓰는 칩. 높이 34, 반경 10, 모노 글자.
/// 선택: ink 배경 + bg 글자(체크 표시 없음). 비선택: lineStrong 1.5 테두리 + inkSub.
/// 접근성·테스트에서 선택 칩으로 인식되도록 [ChoiceChip]을 그대로 쓴다.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onSelected,
    this.semanticsLabel,
  });

  final String label;
  final bool isSelected;
  final VoidCallback? onSelected;

  /// 보이는 글자("DAY 01")와 읽어 줄 글자("1일차")가 다를 때.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textColor = isSelected ? colors.onInk : colors.inkSub;

    return SizedBox(
      height: AppSizes.touchTarget,
      child: ChoiceChip(
        label: Text(label, semanticsLabel: semanticsLabel),
        labelStyle: AppTextStyles.monoChip.copyWith(color: textColor),
        selected: isSelected,
        onSelected: onSelected == null ? null : (_) => onSelected!(),
        // 체크 표시가 생기면 칩 폭이 늘어 줄이 좌우로 밀린다. 선택은 채움색으로만 보인다.
        showCheckmark: false,
        color: WidgetStatePropertyAll(
          isSelected ? colors.ink : Colors.transparent,
        ),
        side: isSelected
            ? BorderSide(color: colors.ink, width: 1.5)
            : BorderSide(color: colors.lineStrong, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        labelPadding: EdgeInsets.zero,
        materialTapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
      ),
    );
  }
}
