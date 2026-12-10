import 'package:flutter/material.dart';

import 'package:pj_trip/l10n/gen/app_localizations.dart';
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
    final theme = Theme.of(context);
    final selectedDate = date;

    Future<void> onPickDate() async {
      final today = DateTime.now();
      final pickedDate = await showDatePicker(
        context: context,
        initialDate: selectedDate ?? today,
        firstDate: DateTime(today.year - _selectableYearsBefore),
        lastDate: DateTime(today.year + _selectableYearsAfter, 12, 31),
      );
      if (pickedDate == null) return;
      onChanged(pickedDate);
    }

    return InkWell(
      onTap: onPickDate,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: l10n.startDateLabel,
          prefixIcon: Icon(Icons.event_rounded, color: theme.hintColor),
          suffixIcon: selectedDate == null
              ? null
              : IconButton(
                  onPressed: () => onChanged(null),
                  tooltip: l10n.clearDate,
                  icon: const Icon(Icons.close, size: 18),
                ),
        ),
        child: Text(
          _formatSelection(
            selectedDate,
            dayCount: dayCount,
            notSetText: l10n.startDateNotSet,
            localeName: localeNameOf(context),
          ),
          style: theme.textTheme.bodyMedium,
        ),
      ),
    );
  }
}

/// "시작일 미정", "2027년 3월 14일", 기간이 있으면 "2027년 3월 14일 – 2027년 3월 16일".
String _formatSelection(
  DateTime? date, {
  required int? dayCount,
  required String notSetText,
  required String localeName,
}) {
  if (date == null) return notSetText;
  final startText = formatFullDate(date, localeName);
  final hasRange = dayCount != null && dayCount > 1;
  if (!hasRange) return startText;

  final endDate = DateTime(date.year, date.month, date.day + dayCount - 1);
  return '$startText – ${formatFullDate(endDate, localeName)}';
}
