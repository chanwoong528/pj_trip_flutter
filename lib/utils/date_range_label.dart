import 'package:intl/intl.dart';

const String _rangeSeparator = ' – ';

/// 여행 기간을 짧게 쓴다. 끝 날짜에서 시작과 같은 연·월은 반복하지 않는다.
///
/// ko: "7월 1일 – 4일", "7월 30일 – 8월 2일", "2027년 7월 1일 – 4일",
///     "2026년 12월 30일 – 2027년 1월 2일"
/// en: "Jul 1 – 4", "Jul 30 – Aug 2", "Jul 1 – 4, 2027",
///     "Dec 30, 2026 – Jan 2, 2027"
///
/// 하루짜리면 시작일만. 연도는 올해([today]의 해)가 아닐 때만 붙이고,
/// 로케일 순서대로 연도가 앞이면 시작 쪽, 뒤면 끝 쪽에 한 번만 쓴다.
String formatDateRange(
  DateTime start,
  DateTime end, {
  required String localeName,
  required DateTime today,
}) {
  final isSameDay =
      start.year == end.year &&
      start.month == end.month &&
      start.day == end.day;
  final isSameYear = start.year == end.year;
  final isThisYear = isSameYear && start.year == today.year;

  final monthDay = DateFormat.MMMd(localeName);
  final yearMonthDay = DateFormat.yMMMd(localeName);

  if (isSameDay) {
    return (isThisYear ? monthDay : yearMonthDay).format(start);
  }
  if (!isSameYear) {
    return _join(yearMonthDay.format(start), yearMonthDay.format(end));
  }

  final isSameMonth = start.month == end.month;
  final endWithoutYear = isSameMonth
      ? DateFormat.d(localeName)
      : DateFormat.MMMd(localeName);
  if (isThisYear) {
    return _join(monthDay.format(start), endWithoutYear.format(end));
  }

  if (_isYearFirst(yearMonthDay)) {
    return _join(yearMonthDay.format(start), endWithoutYear.format(end));
  }
  final endWithYear = isSameMonth
      ? _dayYearFormat(yearMonthDay, localeName)
      : yearMonthDay;
  return _join(monthDay.format(start), endWithYear.format(end));
}

String _join(String startText, String endText) {
  return '$startText$_rangeSeparator$endText';
}

/// 로케일의 연월일 표기에서 연도가 날짜보다 앞에 오는지(ko "y년 MMM d일").
bool _isYearFirst(DateFormat yearMonthDay) {
  final pattern = yearMonthDay.pattern ?? '';
  return pattern.indexOf('y') < pattern.indexOf('d');
}

/// 연월일 표기에서 월만 뺀 "일, 연" 표기(en "d, y"). 만들 수 없으면 연월일 그대로.
DateFormat _dayYearFormat(DateFormat yearMonthDay, String localeName) {
  final pattern = yearMonthDay.pattern ?? '';
  final dayYearPattern = pattern
      .replaceFirst(RegExp(r'[ML]+[\s.]*'), '')
      .trim();
  final hasDayAndYear =
      dayYearPattern.contains('d') && dayYearPattern.contains('y');
  if (!hasDayAndYear) return yearMonthDay;
  return DateFormat(dayYearPattern, localeName);
}
