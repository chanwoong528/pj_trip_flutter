final _clockTime = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

/// 저장한 방문 시각(HH:mm)을 자정부터 지난 분으로 바꾼다.
int? visitMinutes(String? time) {
  if (time == null || !_clockTime.hasMatch(time)) return null;
  return int.parse(time.substring(0, 2)) * 60 + int.parse(time.substring(3));
}

/// 지연으로 다음 날이 된 경우에도 24시간제 시각을 표시한다.
String visitClock(int minutes) {
  final hour = (minutes ~/ 60 % 24).toString().padLeft(2, '0');
  final minute = (minutes % 60).toString().padLeft(2, '0');
  return '$hour:$minute';
}
