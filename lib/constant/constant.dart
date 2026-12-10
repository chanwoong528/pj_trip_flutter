import 'package:pj_trip/domain/place_candidate.dart';

/// 홈 화면 캐러셀에 보여주는 대표 여행지.
class RepresentativeCity {
  const RepresentativeCity({
    required this.name,
    required this.englishName,
    required this.lat,
    required this.lng,
    required this.image,
  });

  final String name;
  final String englishName;
  final double lat;
  final double lng;
  final String image;

  PlaceCandidate toPlaceCandidate() {
    return PlaceCandidate(
      title: name,
      address: englishName,
      lat: lat,
      lng: lng,
    );
  }
}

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
