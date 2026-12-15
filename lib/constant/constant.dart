import 'package:pj_trip/domain/place_candidate.dart';

/// 홈 출발 안내 미니 티켓에 보여 주는 대표 여행지.
class RepresentativeCity {
  const RepresentativeCity({
    required this.name,
    required this.englishName,
    required this.lat,
    required this.lng,
    this.image,
  });

  final String name;
  final String englishName;
  final double lat;
  final double lng;

  /// 미니 티켓 배경에 옅게 까는 사진(assets/images). 없으면 종이색만.
  final String? image;

  String nameFor(String languageCode) =>
      languageCode == 'ko' ? name : englishName;

  PlaceCandidate toPlaceCandidate({String languageCode = 'ko'}) {
    return PlaceCandidate(
      title: nameFor(languageCode),
      address: languageCode == 'ko' ? englishName : '',
      lat: lat,
      lng: lng,
    );
  }
}

/// 홈 "어디로 떠날까요?" 미니 티켓에 보여 주는 대표 여행지. 해외 6곳(사진 있음) 다음 국내 6곳.
const List<RepresentativeCity> representativeCities = [
  RepresentativeCity(
    name: '서울',
    englishName: 'Seoul',
    lat: 37.5665,
    lng: 126.9780,
    image: 'assets/images/seoul.jpg',
  ),
  RepresentativeCity(
    name: '도쿄',
    englishName: 'Tokyo',
    lat: 35.6895,
    lng: 139.6917,
    image: 'assets/images/tokyo.jpg',
  ),
  RepresentativeCity(
    name: '뉴욕',
    englishName: 'New York',
    lat: 40.7128,
    lng: -74.0060,
    image: 'assets/images/newyork.jpg',
  ),
  RepresentativeCity(
    name: '런던',
    englishName: 'London',
    lat: 51.5074,
    lng: -0.1278,
    image: 'assets/images/london.jpg',
  ),
  RepresentativeCity(
    name: '파리',
    englishName: 'Paris',
    lat: 48.8566,
    lng: 2.3522,
    image: 'assets/images/paris.jpg',
  ),
  RepresentativeCity(
    name: '다낭',
    englishName: 'Danang',
    lat: 16.0678,
    lng: 108.2205,
    image: 'assets/images/danang.jpg',
  ),
  // 국내: 좌표는 각 시청(제주시청 등) 근처.
  RepresentativeCity(
    name: '제주',
    englishName: 'Jeju',
    lat: 33.4996,
    lng: 126.5312,
  ),
  RepresentativeCity(
    name: '부산',
    englishName: 'Busan',
    lat: 35.1798,
    lng: 129.0750,
  ),
  RepresentativeCity(
    name: '강릉',
    englishName: 'Gangneung',
    lat: 37.7519,
    lng: 128.8761,
  ),
  RepresentativeCity(
    name: '경주',
    englishName: 'Gyeongju',
    lat: 35.8562,
    lng: 129.2247,
  ),
  RepresentativeCity(
    name: '여수',
    englishName: 'Yeosu',
    lat: 34.7604,
    lng: 127.6622,
  ),
  RepresentativeCity(
    name: '전주',
    englishName: 'Jeonju',
    lat: 35.8242,
    lng: 127.1480,
  ),
];

// ------------------------------------------------------------ 장소 다시 찾기

/// 구글 좌표 캐시 보관 기간. 약관 상한(연속 30일)보다 하루 짧게 둔다.
const int kGoogleCoordCacheDays = 29;
const String kGoogleCoordCacheFileName = 'place_coord_cache.db';

/// API 응답(상호·주소·좌표)을 메모리에만 두는 시간. 디스크에는 쓰지 않는다.
const Duration kSessionPlaceCacheTtl = Duration(minutes: 60);

/// 연결 실패 뒤 같은 요청을 다시 시도하기까지 기다리는 시간.
const Duration kOfflineRetryBackoff = Duration(seconds: 30);

/// 카카오 장소를 ID로 다시 찾을 때 넘겨 볼 최대 페이지(15건 × 3 = 최대 45건).
const int kKakaoMaxResolvePages = 3;
const int kKakaoResolvePageSize = 15;
const int kKakaoResolveRadiusMeters = 20000;
