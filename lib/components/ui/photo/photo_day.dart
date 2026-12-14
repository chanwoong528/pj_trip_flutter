import 'package:intl/intl.dart';

import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 사진을 붙일 일차와 그 날짜(여행 시작일이 없으면 null).
class PhotoDay {
  const PhotoDay({required this.trip, this.date});

  final ModelTrip trip;
  final DateTime? date;

  int get tripId => trip.id;
  int get tripOrder => trip.tripOrder;

  /// 피커를 열기 전 시트에 보여 주는 "1일차 · 6월 12일"(날짜가 없으면 "1일차").
  String headline(AppLocalizations l10n) {
    final dayLabel = l10n.dayLabel(tripOrder);
    final tripDate = date;
    if (tripDate == null) return dayLabel;
    return '$dayLabel · ${DateFormat.MMMd(l10n.localeName).format(tripDate)}';
  }
}
