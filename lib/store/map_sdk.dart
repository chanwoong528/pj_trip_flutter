import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pj_trip/utils/safe_log.dart';

typedef InitializeMap = Future<void> Function();

/// 초기화에 실패한 지역 지도만 재시도 동작을 갖는다. 성공한 뒤에는 다른 화면도
/// 초기화가 끝난 SDK를 바로 쓸 수 있다. 인자는 국내 지도 여부다.
final mapRetryProvider = StateProvider.family<InitializeMap?, bool>(
  (_, _) => null,
);

Future<InitializeMap?> initializeMapOrRetry(InitializeMap initialize) async {
  try {
    await initialize();
    return null;
  } catch (error) {
    logErrorSafely('Map SDK initialization failed', error);
    return initialize;
  }
}
