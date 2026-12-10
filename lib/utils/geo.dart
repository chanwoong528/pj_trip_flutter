// 한국(네이버 지도·카카오 검색 사용 지역) 판별용 경계 상자.
const double _koreaMinLat = 33.0;
const double _koreaMaxLat = 38.7;
const double _koreaMinLng = 124.5;
const double _koreaMaxLng = 131.0;

// 경계 상자 안에 걸치는 일본 영역(쓰시마·이키·규슈 북부)을 제외하기 위한 기준선.
// 부산 최남단(약 35.05N)보다 남쪽이면서 거제 동단(약 128.75E)보다 동쪽인 곳.
const double _japanSideMaxLat = 34.95;
const double _japanSideMinLng = 128.95;

bool isInKorea(double lat, double lng) {
  final isInsideKoreaBox =
      lat >= _koreaMinLat &&
      lat <= _koreaMaxLat &&
      lng >= _koreaMinLng &&
      lng <= _koreaMaxLng;
  if (!isInsideKoreaBox) return false;

  final isJapanSideOfStrait = lat < _japanSideMaxLat && lng > _japanSideMinLng;
  return !isJapanSideOfStrait;
}
