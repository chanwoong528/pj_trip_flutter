import 'package:pj_trip/utils/safe_log.dart';

/// 비동기 작업을 넣은 순서대로 하나씩 실행한다.
///
/// 한 작업이 실패해도 오류를 기록만 하고 다음 작업은 계속 실행한다.
class SerialTaskQueue {
  SerialTaskQueue({required this.logLabel});

  /// 실패를 기록할 때 붙이는 설명.
  final String logLabel;

  Future<void> _tail = Future.value();

  /// 지금까지 넣은 작업이 모두 끝나면 완료된다.
  Future<void> get idle => _tail;

  void add(Future<void> Function() task) {
    _tail = _tail
        .then((_) => task())
        .catchError((Object error) => logErrorSafely(logLabel, error));
  }
}
