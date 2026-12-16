/// 빌드 시점에 `--dart-define-from-file=.env` 로 주입되는 설정.
///
/// 앱 번들에 `.env` 파일을 그대로 넣지 않기 위해 컴파일 타임 상수로 읽는다.
/// 바이너리에는 여전히 포함되므로 각 콘솔에서 앱(패키지/번들 ID) 제한을 걸어야 한다.
abstract final class AppConfig {
  /// 카카오 지도 SDK용 네이티브 앱 키 (REST API 키와 다른 키다).
  static const String kakaoNativeAppKey = String.fromEnvironment(
    'KAKAO_NATIVE_APP_KEY',
  );
  static const String googleMapsApiKeyIos = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
  );
  static const String googlePlacesApiKey = String.fromEnvironment(
    'GOOGLE_PLACE_API_KEY',
  );
  static const String kakaoRestApiKey = String.fromEnvironment(
    'KAKAO_REST_API_KEY',
  );

  /// 실제 배포 주소가 준비된 빌드에서만 공유 미리보기에 앱 링크 선택을 제공한다.
  static const String appShareUrl = String.fromEnvironment('APP_SHARE_URL');

  // 이동 시간 조회는 별도로 설정한 빌드에서만 명시적인 사용자 요청으로 실행한다.
  static const kakaoMobilityKey = String.fromEnvironment(
    'KAKAO_MOBILITY_API_KEY',
  );
  static const googleRoutesKey = String.fromEnvironment(
    'GOOGLE_ROUTES_API_KEY',
  );
}
