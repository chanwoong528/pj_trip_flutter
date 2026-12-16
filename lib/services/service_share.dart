import 'dart:ui';

import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/services/service_navigation.dart';
import 'package:pj_trip/utils/trip_label.dart';

/// 공개 배포 주소가 비어 있거나 잘못된 경우 링크 옵션을 숨긴다.
Uri? parseAppShareLink(String input) {
  final value = input.trim();
  if (value.isEmpty || value.contains(RegExp(r'[\s\\]'))) return null;
  final uri = Uri.tryParse(value);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    return null;
  }
  return uri;
}

/// 설치와 무관하게 쓸 수 있는 지도 링크가 항상 먼저 나온다.
/// 가져오기 안내와 소개 주소는 보내는 사람이 각각 선택할 수 있다.
String withCourseInvitation(
  String text, {
  required String appTitle,
  String? guide,
  Uri? appLink,
}) {
  if (guide == null && appLink == null) return text;
  final line = [
    if (guide != null) '$appTitle · $guide' else appTitle,
    if (appLink != null) appLink.toString(),
  ].join(' ');
  return '$text\n\n$line';
}

/// 여행 일정을 메신저 등에 붙여 넣을 수 있는 텍스트로 만든다.
///
/// 장소마다 이름, 시각, 공식 지도 링크만 넣는다. 이름은 [labelOverrides](미리보기에서
/// 지금 적고 있는 이름, 장소 ID → 이름) → 사용자 이름 → 사용자가 친 검색어 → "장소 N" 순이다.
/// 장소가 없는 일차는 넣지 않는다.
/// [useDirections]를 켜면 길찾기를 우선하고, 없으면 기존 장소 링크나 이름을 유지한다.
/// 메모는 개인 기록일 수 있어 [includeMemo]가 true일 때만 넣는다.
/// API에서 받은 상호·주소·좌표는 넣지 않는다.
String buildItineraryText({
  required ModelTravel travel,
  required String Function(int tripOrder) dayLabel,
  required String Function(int order) placeLabel,
  required String localeName,
  String Function(String dateTime)? modifiedAtLabel,
  bool includeMemo = false,
  bool useDirections = false,
  int? onlyDirectionsId,
  Map<int, String> labelOverrides = const {},
}) => buildItineraryPreview(
  travel: travel,
  dayLabel: dayLabel,
  placeLabel: placeLabel,
  localeName: localeName,
  modifiedAtLabel: modifiedAtLabel,
  includeMemo: includeMemo,
  useDirections: useDirections,
  onlyDirectionsId: onlyDirectionsId,
  labelOverrides: labelOverrides,
).text;

typedef MissingShareLink = ({int day, int number, String label});

typedef ShareDirection = ({int id, int day, int number, String label, Uri uri});

/// 사진, 메모, 시각 설정에는 접근하지 않는다. 이미지 공유에서도 선택한
/// 페이지의 경로 한 곳만 별도 글로 덧붙인다.
List<ShareDirection> shareDirections(
  ModelTravel travel,
  String Function(int) placeLabel,
  Map<int, String> overrides,
) {
  final result = <ShareDirection>[];
  for (final day in travel.trips) {
    for (final (i, p) in day.places.indexed) {
      final label = _singleLine(
        _nonBlank(overrides[p.id]) ?? p.userGivenName ?? placeLabel(i + 1),
      );
      final uri = PlaceLinkTarget(
        provider: p.provider,
        providerPlaceId: p.providerPlaceId,
        pin: p.pin,
        label: label,
      ).directionsUri;
      if (uri != null) {
        result.add((
          id: p.id,
          day: day.tripOrder,
          number: i + 1,
          label: label,
          uri: uri,
        ));
      }
    }
  }
  return result;
}

/// 공유 글에서 URL을 열기 전에 링크의 용도와 도착 장소를 알 수 있게 한다.
/// 이 표기는 course_reader의 수신 형식과 함께 유지한다.
String directionNote(
  ShareDirection item,
  String Function(int) dayLabel,
  String localeName,
) {
  final title = Intl.shortLocale(localeName) == 'ko' ? '길찾기' : 'Directions';
  return '[$title] ${dayLabel(item.day)} · ${item.number}. ${item.label}\n${item.uri}';
}

/// 실제로 넣을 링크와 이름을 결정할 때 링크가 없는 행도 함께 추린다.
/// 이 목록은 보내는 사람에게만 보여 주고, 복사·공유에는 본문만 쓴다.
({String text, List<MissingShareLink> missingLinks}) buildItineraryPreview({
  required ModelTravel travel,
  required String Function(int tripOrder) dayLabel,
  required String Function(int order) placeLabel,
  required String localeName,
  String Function(String dateTime)? modifiedAtLabel,
  bool includeMemo = false,
  bool useDirections = false,
  int? onlyDirectionsId,
  Map<int, String> labelOverrides = const {},
}) {
  final lines = <String>[];
  final missingLinks = <MissingShareLink>[];

  final city = _singleLine(travel.placeName);
  final name = _singleLine(travel.travelName);
  lines.add(city.isNotEmpty && city != name ? '$name ($city)' : name);
  // 같은 일정을 다시 보낼 때는 원래 수정 시각을 그대로 쓴다.
  final modified = travel.modifiedAt;
  if (modified != null && modifiedAtLabel != null) {
    final formatted = DateFormat.yMMMd(
      localeName,
    ).add_Hm().format(modified.toLocal());
    lines.add(modifiedAtLabel(formatted));
  }

  for (final trip in travel.trips) {
    if (trip.places.isEmpty) continue;
    lines.add('');
    lines.add(
      '[${formatTripLabel(dayLabel: dayLabel(trip.tripOrder), date: travel.dateOfTrip(trip.tripOrder), localeName: localeName)}]',
    );
    for (final (index, place) in trip.places.indexed) {
      final number = index + 1;
      final label = _singleLine(
        _nonBlank(labelOverrides[place.id]) ??
            place.userGivenName ??
            placeLabel(number),
      );
      final link = _placeLink(
        place,
        label,
        useDirections: onlyDirectionsId != null || useDirections,
      );
      if (link == null) {
        missingLinks.add((day: trip.tripOrder, number: number, label: label));
      }
      final timePrefix = place.visitTime == null ? '' : '${place.displayTime} ';
      // 긴 인코딩 주소가 시각과 장소명을 갈라놓지 않도록 별도 줄에 놓는다.
      final linkSuffix = link == null || onlyDirectionsId != null
          ? ''
          : useDirections && link.toString().length > 52
          ? '\n$link'
          : ' $link';
      // '14:00 카페'가 이름 전체라면 시간으로 잘못 읽히지 않게 감싼다.
      final quoted =
          place.visitTime == null &&
          (_timeInName.hasMatch(label) ||
              label.startsWith('≈ ') ||
              (label.startsWith('“') && label.endsWith('”')));
      final display = quoted ? '“$label”' : label;
      lines.add('$number. $timePrefix$display$linkSuffix');
      if (includeMemo && place.memo.isNotEmpty) {
        // 메모 안의 번호와 일차 표기도 새 장소로 읽히지 않게 모든 줄을 들여쓴다.
        lines.addAll(
          place.memo
              .split(RegExp(r'\r\n?|[\n\u0085\u2028\u2029]'))
              .map((line) => '   $line'),
        );
      }
    }
  }

  if (onlyDirectionsId != null) {
    final item = shareDirections(
      travel,
      placeLabel,
      labelOverrides,
    ).where((s) => s.id == onlyDirectionsId).firstOrNull;
    if (item != null) {
      lines.addAll(['', directionNote(item, dayLabel, localeName)]);
    }
  }
  return (text: lines.join('\n'), missingLinks: missingLinks);
}

Uri? _placeLink(ModelPlace place, String label, {required bool useDirections}) {
  final target = PlaceLinkTarget(
    provider: place.provider,
    label: label,
    providerPlaceId: place.providerPlaceId,
    pin: place.pin,
  );
  return useDirections
      ? target.directionsUri ?? target.viewUri
      : target.viewUri;
}

final _timeInName = RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d\s');

String _singleLine(String text) =>
    text.replaceAll(RegExp(r'[\r\n\u0085\u2028\u2029]+'), ' ').trim();

String? _nonBlank(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return trimmed;
}

/// 보낼 장소가 하나라도 있는지. 모든 일차가 비었으면 보내기를 막는다.
bool hasShareablePlace(ModelTravel travel) =>
    travel.trips.any((trip) => trip.places.isNotEmpty);

/// 선택한 일정에 길찾기가 가능한 곳이 없으면 링크 선택기를 숨긴다.
bool hasShareableDirections(ModelTravel travel) => travel.trips.any(
  (trip) => trip.places.any(
    (place) =>
        PlaceLinkTarget.ofPlace(place, fallbackLabel: '').directionsUri != null,
  ),
);

/// 사용자가 이름을 정하지 않은(userLabel 없는) 장소 하나.
typedef UnnamedSharePlace = ({int tripOrder, int order, ModelPlace place});

/// 공유 글에 들어가는 장소 가운데 사용자가 이름을 정하지 않은 것, 일정 순서대로.
List<UnnamedSharePlace> unnamedPlacesOf(ModelTravel travel) => [
  for (final trip in travel.trips)
    for (final (index, place) in trip.places.indexed)
      if (place.userLabel == null)
        (tripOrder: trip.tripOrder, order: index + 1, place: place),
];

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
