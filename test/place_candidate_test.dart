import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';

void main() {
  test('카카오: x는 경도, y는 위도', () {
    final candidate = PlaceCandidate.fromKakao({
      'place_name': '해운대해수욕장',
      'address_name': '부산 해운대구 우동',
      'road_address_name': '',
      'x': '129.1604',
      'y': '35.1587',
    });

    expect(candidate.title, '해운대해수욕장');
    expect(candidate.address, '부산 해운대구 우동');
    expect(candidate.lat, 35.1587);
    expect(candidate.lng, 129.1604);
  });

  test('카카오 좌표→주소: 건물 이름이 있으면 제목, 없으면 주소가 제목', () {
    final withBuilding = PlaceCandidate.fromKakaoAddress(
      {
        'road_address': {
          'address_name': '서울 중구 세종대로 110',
          'building_name': '서울특별시청',
        },
        'address': {'address_name': '서울 중구 태평로1가 31'},
      },
      lat: 37.5663,
      lng: 126.9779,
    );
    expect(withBuilding.title, '서울특별시청');
    expect(withBuilding.address, '서울 중구 세종대로 110');
    expect(withBuilding.lat, 37.5663);
    expect(withBuilding.lng, 126.9779);

    final lotOnly = PlaceCandidate.fromKakaoAddress(
      {
        'road_address': null,
        'address': {'address_name': '제주 서귀포시 대정읍 가파리 600'},
      },
      lat: 33.1,
      lng: 126.2,
    );
    expect(lotOnly.title, '제주 서귀포시 대정읍 가파리 600');
    expect(lotOnly.address, '');
  });

  test('구글: latitude/longitude가 뒤바뀌지 않는다', () {
    final candidate = PlaceCandidate.fromGoogle({
      'displayName': {'text': 'Tokyo Tower'},
      'formattedAddress': '4 Chome-2-8 Shibakoen, Minato City, Tokyo',
      'location': {'latitude': 35.6586, 'longitude': 139.7454},
    });

    expect(candidate.title, 'Tokyo Tower');
    expect(candidate.lat, 35.6586);
    expect(candidate.lng, 139.7454);
  });

  test('구글: 좌표가 정수로 와도 파싱한다', () {
    final candidate = PlaceCandidate.fromGoogle({
      'location': {'latitude': 35, 'longitude': 139},
    });

    expect(candidate.lat, 35.0);
    expect(candidate.lng, 139.0);
    expect(candidate.title, '');
  });

  test('Nominatim: boundingbox는 [남, 북, 서, 동]', () {
    final candidate = PlaceCandidate.fromNominatim({
      'lat': '48.8534951',
      'lon': '2.3483915',
      'address': {'city': '파리', 'country': '프랑스'},
      'boundingbox': ['48.8155755', '48.9021560', '2.2241220', '2.4697602'],
    });

    expect(candidate.title, '파리');
    expect(candidate.address, '프랑스');
    expect(candidate.bounds!.lowLatitude, 48.8155755);
    expect(candidate.bounds!.highLatitude, 48.9021560);
    expect(candidate.bounds!.lowLongitude, 2.2241220);
    expect(candidate.bounds!.highLongitude, 2.4697602);
  });

  test('카카오·구글 결과는 저장용 장소 ID를 읽는다, 주소 미리보기는 저장할 수 없다', () {
    final kakao = PlaceCandidate.fromKakao({
      'id': '7942812',
      'place_name': '해운대해수욕장',
      'x': '129.1604',
      'y': '35.1587',
    });
    final google = PlaceCandidate.fromGoogle({
      'id': 'ChIJ_tower',
      'location': {'latitude': 35.6586, 'longitude': 139.7454},
    });
    final address = PlaceCandidate.fromKakaoAddress(
      {
        'address': {'address_name': '서울 중구 태평로1가 31'},
      },
      lat: 37.5663,
      lng: 126.9779,
    );

    expect(kakao.provider, PlaceProvider.kakao);
    expect(kakao.providerPlaceId, '7942812');
    expect(kakao.isSavable, isTrue);
    expect(kakao.withUserQuery('해운대').userQuery, '해운대');
    expect(google.provider, PlaceProvider.google);
    expect(google.providerPlaceId, 'ChIJ_tower');
    expect(address.isSavable, isFalse);
  });
}
