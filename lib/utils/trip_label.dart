import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// "1일차" 또는 시작일이 있으면 "1일차 (3/14)".
String formatTripLabel({
  required String dayLabel,
  required DateTime? date,
  required String localeName,
}) {
  if (date == null) return dayLabel;
  return '$dayLabel (${DateFormat.Md(localeName).format(date)})';
}

/// 일차 번호 두 자리("01").
String padDayNumber(int day) => day.toString().padLeft(2, '0');

/// 일차 칩 "DAY 01" 또는 시작일이 있으면 "DAY 01 · 3.14".
String formatTripChipLabel({required String dayChip, required DateTime? date}) {
  if (date == null) return dayChip;
  return '$dayChip · ${date.month}.${date.day}';
}

String formatFullDate(DateTime date, String localeName) {
  return DateFormat.yMMMd(localeName).format(date);
}

String localeNameOf(BuildContext context) {
  return Localizations.localeOf(context).toLanguageTag();
}

/// 공유 시트(iPad 팝오버)의 기준 위치로 쓸, 위젯의 화면상 영역.
Rect? globalRectOf(BuildContext context) {
  final renderObject = context.findRenderObject();
  if (renderObject is! RenderBox || !renderObject.hasSize) return null;
  return renderObject.localToGlobal(Offset.zero) & renderObject.size;
}
