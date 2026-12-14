import 'dart:ui';

import 'package:share_plus/share_plus.dart';

import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/services/service_navigation.dart';
import 'package:pj_trip/utils/trip_label.dart';

/// 여행 일정을 메신저 등에 붙여 넣을 수 있는 텍스트로 만든다.
///
/// 장소마다 사용자 이름(없으면 "장소 N"), 시각, 공식 지도 링크만 넣는다.
/// 메모는 개인 기록일 수 있어 [includeMemo]가 true일 때만 넣는다.
/// API에서 받은 상호·주소·좌표는 넣지 않는다.
String buildItineraryText({
  required ModelTravel travel,
  required String Function(int tripOrder) dayLabel,
  required String Function(int order) placeLabel,
  required String localeName,
  required String emptyDayText,
  bool includeMemo = false,
}) {
  final lines = <String>[];

  final hasDistinctDestination =
      travel.placeName.isNotEmpty && travel.placeName != travel.travelName;
  lines.add(
    hasDistinctDestination
        ? '${travel.travelName} (${travel.placeName})'
        : travel.travelName,
  );

  for (final trip in travel.trips) {
    lines.add('');
    lines.add(
      '[${formatTripLabel(dayLabel: dayLabel(trip.tripOrder), date: travel.dateOfTrip(trip.tripOrder), localeName: localeName)}]',
    );
    if (trip.places.isEmpty) {
      lines.add(emptyDayText);
      continue;
    }
    for (final (index, place) in trip.places.indexed) {
      lines.addAll(
        _placeLines(index + 1, place, placeLabel, includeMemo: includeMemo),
      );
    }
  }

  return lines.join('\n');
}

List<String> _placeLines(
  int number,
  ModelPlace place,
  String Function(int order) placeLabel, {
  required bool includeMemo,
}) {
  final timePrefix = place.visitTime == null ? '' : '${place.visitTime} ';
  final label = place.userLabel ?? placeLabel(number);
  final link = PlaceLinkTarget.ofPlace(
    place,
    fallbackLabel: placeLabel(number),
  ).viewUri;
  final linkSuffix = link == null ? '' : ' $link';
  return [
    '$number. $timePrefix$label$linkSuffix',
    if (includeMemo && place.memo.isNotEmpty) '   ${place.memo}',
  ];
}

/// 공유할 메모가 하나라도 있는지. 없으면 미리보기에서 메모 스위치를 숨긴다.
bool hasShareableMemo(ModelTravel travel) => travel.trips.any(
  (trip) => trip.places.any((place) => place.memo.isNotEmpty),
);

/// OS 공유 시트를 연다. [sharePositionOrigin]은 iPad에서 팝오버 위치로 필요하다.
Future<void> shareText(
  String text, {
  String? subject,
  Rect? sharePositionOrigin,
}) async {
  await SharePlus.instance.share(
    ShareParams(
      text: text,
      subject: subject,
      sharePositionOrigin: sharePositionOrigin,
    ),
  );
}
