import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

/// 로그에 남겨도 되는 오류 설명: 예외 타입(DB 오류는 결과 코드까지)만.
///
/// sqflite의 [DatabaseException] 문자열에는 SQL과 인자(장소 ID, 좌표, 메모)가 들어가므로
/// `$error`를 그대로 찍지 않는다.
String describeErrorForLog(Object error) {
  if (error is DatabaseException) {
    return '${error.runtimeType}(code ${error.getResultCode()})';
  }
  return '${error.runtimeType}';
}

/// [describeErrorForLog]로 줄인 오류를 디버그 로그에 남긴다.
void logErrorSafely(String context, Object error) {
  debugPrint('$context: ${describeErrorForLog(error)}');
}
