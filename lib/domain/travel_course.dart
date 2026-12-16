import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/day_plan.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/visit_time.dart';

/// 일정 공유와 개인 백업의 경계. 메모, 사진, 일기, 기존 ID 및 방문 여부를
/// 표현하지 않는 타입으로 가져오기와 여행 복사를 모두 처리한다.
class CourseStop {
  CourseStop(
    this.place, {
    this.time,
    this.fallbackName,
    this.estimated = false,
    this.plan = const StopPlan(),
  }) {
    if ((place.userLabel ?? place.userQuery ?? fallbackName ?? '')
            .trim()
            .isEmpty ||
        (time != null && visitMinutes(time) == null) ||
        (estimated && time == null) ||
        !plan.valid) {
      throw const FormatException('Invalid course stop.');
    }
  }

  final NewPlace place;
  final String? time;
  final bool estimated;
  final StopPlan plan;
  String? get appointment => estimated ? null : time;
  String? get displayTime => estimated ? '≈ $time' : time;
  CourseStop get afterReorder => estimated ? withTime(null) : this;

  /// 복사 시 표시용 번호는 사용자가 직접 지은 이름과 구별한다.
  final String? fallbackName;
  String get name => place.userLabel ?? place.userQuery ?? fallbackName!;
  CourseStop withTime(String? time) => CourseStop(
    place,
    time: time,
    fallbackName: fallbackName,
    estimated: time == this.time && estimated,
    plan: plan,
  );
  CourseStop withPlan(StopPlan value) => CourseStop(
    place,
    time: time,
    fallbackName: fallbackName,
    estimated: estimated,
    plan: value,
  );
  bool get linked => place.provider != PlaceProvider.unlinked;

  bool compatibleWith(bool isKorea) => switch (place.provider) {
    PlaceProvider.kakao => isKorea,
    PlaceProvider.google => !isKorea,
    _ => true,
  };
}

class CourseDay {
  CourseDay(
    this.number,
    Iterable<CourseStop> entries, {
    DayPlan timing = const DayPlan.empty(),
  }) : stops = List.unmodifiable(entries),
       schedule = timing {
    if (number < 1 || stops.isEmpty) {
      throw const FormatException('Invalid course day.');
    }
  }
  final int number;
  final List<CourseStop> stops;

  /// 일차 단위 설정과 구간만 담는다. 장소별 체류·영업 정보는 CourseStop에 있다.
  /// 기기 안에서 복사할 때 쓰는 순번이며 외부 공유 글에는 직렬화하지 않는다.
  final DayPlan schedule;
  List<int> get indices => List.generate(stops.length, (i) => i);

  /// 일부 제외, 재배치, 위치 변경 후 이전 위치로 입력한 이동 시간을 쓸 수 없다.
  CourseDay project(List<int> order, List<CourseStop> entries) {
    if (order.length != entries.length ||
        order.isEmpty ||
        order.toSet().length != order.length) {
      throw const FormatException('Invalid selection.');
    }
    final keep = <int, int>{};
    for (final (i, index) in order.indexed) {
      final a = stops[index].place, b = entries[i].place;
      if (a.provider == b.provider &&
          a.providerPlaceId == b.providerPlaceId &&
          a.pin == b.pin) {
        keep[index] = i;
      }
    }
    final next = schedule.rekey(
      keep,
      keepEnd: keep[stops.length - 1] == entries.length - 1,
      includeStops: false,
    );
    return CourseDay(number, entries, timing: next);
  }
}

class TravelCourse {
  TravelCourse({
    required this.title,
    required this.city,
    required Iterable<CourseDay> days,
    this.localCity,
  }) : days = List.unmodifiable(days) {
    var last = 0;
    for (final day in this.days) {
      if (day.number <= last) throw const FormatException('Invalid day order.');
      last = day.number;
    }
    if (last == 0) throw const FormatException('Empty course.');
  }

  final String title;
  final String city;
  final List<CourseDay> days;

  /// 직접 만든 여행을 다시 쓸 때만 기존 도시의 중심을 쓴다.
  final PlaceCandidate? localCity;
  int get duration => days.last.number - days.first.number + 1;
  Iterable<CourseStop> get stops => days.expand((day) => day.stops);

  bool compatibleWith(bool isKorea) =>
      stops.every((stop) => stop.compatibleWith(isKorea));

  TravelCourse withDays(Iterable<CourseDay> selected) => TravelCourse(
    title: title,
    city: city,
    days: selected,
    localCity: localCity,
  );

  /// 개인 여행의 여행지와 선택한 일정만 가져온다. 검색어는 외부로 내보내지 않는다.
  factory TravelCourse.fromTravel(
    ModelTravel travel,
    Iterable<ModelTrip> days,
    String Function(int) fallbackName,
  ) {
    return TravelCourse(
      title: travel.travelName,
      city: travel.placeName,
      localCity: PlaceCandidate(
        title: travel.placeName,
        address: '',
        lat: travel.lat,
        lng: travel.lng,
        bounds: travel.bounds,
      ),
      days: [
        for (final day in days)
          if (day.places.isNotEmpty)
            CourseDay(
              day.tripOrder,
              [
                for (final (index, p) in day.places.indexed)
                  CourseStop(
                    NewPlace.fromSaved(p),
                    fallbackName: fallbackName(index + 1),
                    time: p.visitTime,
                    estimated: p.timeEstimated,
                    plan: day.plan.stop(p.id),
                  ),
              ],
              timing: day.plan.rekey({
                for (final (i, p) in day.places.indexed) p.id: i,
              }, includeStops: false),
            ),
      ],
    );
  }
}
