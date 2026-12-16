import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/travel_course.dart';

/// 예시 백업의 부산 둘째 날과 같은 좌표다. 미리보기만 열고 저장하지 않는다.
TravelCourse busanExampleCourse(String languageCode) {
  const stops = [
    ('해운대역', 'Haeundae Station', 35.1636, 129.1589, '09:00'),
    ('청사포 다릿돌전망대', 'Cheongsapo Skywalk', 35.1613, 129.1920, null),
    ('해운대해수욕장', 'Haeundae Beach', 35.1587, 129.1604, null),
    ('미포 정거장', 'Mipo Station', 35.1589, 129.1701, null),
    ('송정 해변 산책', 'Songjeong Beach walk', 35.1786, 129.1985, '15:30'),
    ('광안리 야경', 'Gwangalli at night', 35.1531, 129.1186, '18:30'),
  ];
  final ko = languageCode == 'ko';
  return TravelCourse(
    title: ko ? '부산 바다 산책 · 예시' : 'Busan coast · Example',
    city: ko ? '부산' : 'Busan',
    days: [
      CourseDay(1, [
        for (final (name, english, lat, lng, time) in stops)
          CourseStop(
            NewPlace.sharedPin(GeoPoint(lat, lng), ko ? name : english),
            time: time,
          ),
      ]),
    ],
  );
}
