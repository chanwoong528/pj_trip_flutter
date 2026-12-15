import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/constant/app_theme.dart';

import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/date_range_label.dart';
import 'package:pj_trip/utils/trip_label.dart';

const int _selectableYearsBefore = 1;
const int _selectableYearsAfter = 5;

/// 여행 시작일을 고르거나 지우는 입력. 시작일은 선택 사항이다.
/// [dayCount]를 주면 시작일을 고른 뒤 종료일까지 함께 보여 준다.
class StartDateField extends StatelessWidget {
  const StartDateField({
    super.key,
    required this.date,
    required this.onChanged,
    this.dayCount,
  });

  final DateTime? date;
  final ValueChanged<DateTime?> onChanged;
  final int? dayCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selectedDate = date;

    Future<void> onPickDate() async {
      final today = DateTime.now();
      final initialDate = selectedDate ?? today;
      // 예전 여행이나 다른 기기에서 가져온 일정도 원래 날짜부터 편집할 수 있게 한다.
      final firstYear = math.min(
        today.year - _selectableYearsBefore,
        initialDate.year,
      );
      final lastYear = math.max(
        today.year + _selectableYearsAfter,
        initialDate.year,
      );
      final pickedDate = await showDatePicker(
        context: context,
        initialDate: initialDate,
        firstDate: DateTime(firstYear),
        lastDate: DateTime(lastYear, 12, 31),
      );
      if (!context.mounted || pickedDate == null) return;
      onChanged(pickedDate);
    }

    final colors = AppColors.of(context);
    final selectionText = _formatSelection(
      selectedDate,
      dayCount: dayCount,
      notSetText: l10n.startDateNotSet,
      localeName: localeNameOf(context),
    );

    return FieldLabel(
      label: l10n.startDateLabel,
      child: Semantics(
        button: true,
        child: Pressable(
          onTap: onPickDate,
          color: colors.ticket,
          borderRadius: BorderRadius.circular(AppRadius.control),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: colors.line),
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            constraints: const BoxConstraints(minHeight: AppSizes.inputHeight),
            child: Row(
              children: [
                const SizedBox(width: AppSpacing.l),
                Icon(CupertinoIcons.calendar, size: 20, color: colors.inkMuted),
                const SizedBox(width: AppSpacing.s),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.s),
                    child: Text(
                      selectionText,
                      style: AppTextStyles.body.copyWith(
                        color: selectedDate == null
                            ? colors.inkMuted
                            : colors.ink,
                      ),
                    ),
                  ),
                ),
                if (selectedDate != null)
                  IconButton(
                    onPressed: () => onChanged(null),
                    tooltip: l10n.clearDate,
                    icon: Icon(
                      CupertinoIcons.xmark_circle_fill,
                      size: 18,
                      color: colors.inkMuted,
                    ),
                  )
                else
                  const SizedBox(width: AppSpacing.l),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "시작일 미정", "2027년 3월 14일", 기간이 있으면 "2027년 3월 14일 – 16일".
String _formatSelection(
  DateTime? date, {
  required int? dayCount,
  required String notSetText,
  required String localeName,
}) {
  if (date == null) return notSetText;
  if (dayCount == null || dayCount <= 1) {
    return formatFullDate(date, localeName);
  }

  final endDate = DateTime(date.year, date.month, date.day + dayCount - 1);
  return formatDateRange(
    date,
    endDate,
    localeName: localeName,
    today: DateTime.now(),
  );
}
