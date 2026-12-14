import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/dashed_line.dart';
import 'package:pj_trip/components/ui/pill_chip.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

const double _addDayIconSize = 16;

/// 지도 패널의 일차 칩 줄("DAY 01").
///
/// 칩은 가로로 스크롤하고, 점선 "+"(일차 추가)는 스크롤 밖 오른쪽에 고정한다.
/// 선택은 채움색으로만 보여 줘 선택이 바뀌어도 줄이 밀리지 않는다.
/// 이미 선택된 칩을 다시 누르면 [onReselected]를 부른다(지도를 그 일차로 되돌리기).
class DayPillRow extends StatelessWidget {
  const DayPillRow({
    super.key,
    required this.trips,
    required this.selectedIndex,
    required this.tripLabelOf,
    required this.tripChipLabelOf,
    required this.onSelected,
    required this.onReselected,
    required this.onAddDay,
  });

  final List<ModelTrip> trips;
  final int selectedIndex;
  final String Function(ModelTrip trip) tripLabelOf;
  final String Function(ModelTrip trip) tripChipLabelOf;
  final ValueChanged<int> onSelected;
  final VoidCallback onReselected;

  /// 더 늘릴 수 없으면 null.
  final VoidCallback? onAddDay;

  @override
  Widget build(BuildContext context) {
    void onTapChip(int index) {
      if (index == selectedIndex) {
        onReselected();
        return;
      }
      onSelected(index);
    }

    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: AppSpacing.screen),
            child: Row(
              children: [
                for (final (index, trip) in trips.indexed) ...[
                  PillChip(
                    label: tripChipLabelOf(trip),
                    semanticsLabel: tripLabelOf(trip),
                    isSelected: index == selectedIndex,
                    onSelected: () => onTapChip(index),
                  ),
                  const SizedBox(width: AppSpacing.s),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        _AddDayButton(onAddDay: onAddDay),
        const SizedBox(width: AppSpacing.screen),
      ],
    );
  }
}

/// 점선 테두리 "+". 칩 스크롤 밖에 고정된다.
class _AddDayButton extends StatelessWidget {
  const _AddDayButton({required this.onAddDay});

  final VoidCallback? onAddDay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    return Semantics(
      button: true,
      label: l10n.addDay,
      excludeSemantics: true,
      onTap: onAddDay,
      child: Tooltip(
        message: l10n.addDay,
        child: Pressable(
          onTap: onAddDay,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          child: CustomPaint(
            painter: DashedBorderPainter(
              color: colors.lineStrong,
              radius: AppRadius.chip,
            ),
            child: SizedBox(
              width: AppSizes.touchTarget,
              height: AppSizes.touchTarget,
              child: Icon(
                CupertinoIcons.plus,
                size: _addDayIconSize,
                color: onAddDay == null ? colors.inkMuted : colors.inkSub,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
