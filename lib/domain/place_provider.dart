/// 저장한 장소가 어디에서 왔는지. DB와 백업 JSON에는 [dbValue] 문자열로 쓴다.
enum PlaceProvider {
  /// 카카오 키워드 검색 결과. 장소 ID와 사용자가 친 검색어만 저장한다.
  kakao('kakao'),

  /// Google Places 결과. place ID만 저장한다.
  google('google'),

  /// 직접 지정하거나 공유 일정에서 가져온 사용자 좌표. 출처는 PinSource에 기록한다.
  pin('pin'),

  /// 이름만 저장한 일정 또는 출처를 알 수 없는 예전 장소. 나중에 위치를 연결할 수 있다.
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
  manualPin('manual_pin'),

  /// 공유 일정표에 포함된 사용자 핀을 미리보기에서 확인해 가져왔다.
  sharedPin('shared_pin');

  const PinSource(this.dbValue);

  final String dbValue;

  static PinSource? tryParse(Object? value) {
    for (final source in values) {
      if (source.dbValue == value) return source;
    }
    return null;
  }
}
