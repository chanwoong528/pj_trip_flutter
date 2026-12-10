import 'package:pj_trip/domain/place_candidate.dart';

/// 지도에 "여기로 이동하라"고 내리는 카메라 명령.
/// 같은 좌표로 다시 이동시킬 수 있도록 값 비교(==)를 구현하지 않는다.
class MapCamera {
  const MapCamera({required this.lat, required this.lng, required this.zoom});

  final double lat;
  final double lng;
  final double zoom;
}

/// 아직 저장하지 않은, 검색·선택 중인 장소를 표시하는 임시 마커.
class SearchedMarker {
  const SearchedMarker({
    required this.lat,
    required this.lng,
    required this.title,
  });

  factory SearchedMarker.fromCandidate(PlaceCandidate candidate) {
    return SearchedMarker(
      lat: candidate.lat,
      lng: candidate.lng,
      title: candidate.title,
    );
  }

  final double lat;
  final double lng;
  final String title;
}
