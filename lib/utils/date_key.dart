/// DB·백업 파일에 날짜를 저장하는 형식: "yyyy-MM-dd".
String? toDateKey(DateTime? date) {
  if (date == null) return null;
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

DateTime? parseDateKey(String? dateKey) {
  if (dateKey == null || dateKey.isEmpty) return null;
  return DateTime.tryParse(dateKey);
}
