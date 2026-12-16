import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/visit_time.dart';

/// 지도에서 고른 장소와 같은 일차의 다음 예정 시각. 현재 시각으로 방문을 추정하지 않는다.
class DayFocus {
  const DayFocus._(this.index, this.nextIndex, this.outOfOrder);

  final int index;
  final int? nextIndex;
  final bool outOfOrder;

  int get untimedBetween => (nextIndex ?? index + 1) - index - 1;

  /// 저장 순서가 기준이다. 뒤에 시간이 하나도 없으면 바로 다음 장소를 보여 준다.
  static DayFocus? resolve(List<ModelPlace> places, int? selectedId) {
    if (places.isEmpty) return null;
    var index = places.indexWhere((place) => place.id == selectedId);
    if (index < 0) index = places.indexWhere((place) => !place.visited);
    if (index < 0) return null;
    final current = visitMinutes(places[index].visitTime);
    for (var i = index + 1; i < places.length; i++) {
      final time = visitMinutes(places[i].appointment);
      if (time != null) {
        return DayFocus._(index, i, current != null && time <= current);
      }
    }
    return DayFocus._(
      index,
      index + 1 < places.length ? index + 1 : null,
      false,
    );
  }
}
