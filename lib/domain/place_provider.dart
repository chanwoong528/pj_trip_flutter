/// 저장한 장소가 어디에서 왔는지. DB와 백업 JSON에는 [dbValue] 문자열로 쓴다.
enum PlaceProvider {
  /// 카카오 키워드 검색 결과. 장소 ID와 사용자가 친 검색어만 저장한다.
  kakao('kakao'),

  /// Google Places 결과. place ID만 저장한다.
  google('google'),

  /// 사용자가 "직접 핀 찍기" 화면에서 찍은 좌표.
  pin('pin'),

  /// v3 이전에 저장돼 출처를 알 수 없는 장소. 위치를 다시 연결해야 한다.
  unlinked('unlinked');

  const PlaceProvider(this.dbValue);

  final String dbValue;

  /// 모르는 값이면 null.
  static PlaceProvider? tryParse(Object? value) {
    for (final provider in values) {
      if (provider.dbValue == value) return provider;
    }
    return null;
  }
}

/// 사용자 핀 좌표를 어떻게 얻었는지. 검색 결과와 무관한 좌표만 저장할 수 있다.
enum PinSource {
  /// 검색 결과 마커가 없는 "직접 핀 찍기" 화면에서 사용자가 탭한 좌표.
  manualPin('manual_pin');

  const PinSource(this.dbValue);

  final String dbValue;

  static PinSource? tryParse(Object? value) {
    for (final source in values) {
      if (source.dbValue == value) return source;
    }
    return null;
  }
}
