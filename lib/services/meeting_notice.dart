import 'package:intl/intl.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/domain/visit_time.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/service_navigation.dart';

/// 하루만 공유하거나 전날 마커를 눌러도 원래 일차와 장소 번호를 유지한다.
typedef MeetingStop = ({ModelPlace place, int day, int number, DateTime? date});

Iterable<MeetingStop> meetingStops(ModelTravel travel) sync* {
  for (final trip in travel.trips) {
    for (final (i, place) in trip.places.indexed) {
      yield (
        place: place,
        day: trip.tripOrder,
        number: i + 1,
        date: travel.dateOfTrip(trip.tripOrder),
      );
    }
  }
}

/// 개인 메모와 실시간 조회 결과를 제외하고 공지에서 직접 쓴 문구만 넣는다.
({String title, String text, bool hasLink}) buildMeetingNotice({
  required AppLocalizations l10n,
  required MeetingStop stop,
  required String name,
  required int? minutes,
  required String message,
}) {
  final original = visitMinutes(stop.place.visitTime);
  final changed = original != null && minutes != null && original != minutes;
  final title = changed ? l10n.meetingChanged : l10n.meetingAction;
  final nextDay = minutes != null && minutes >= Duration.minutesPerDay;
  final date = stop.date;
  final when = [
    l10n.dayLabel(stop.day),
    if (nextDay) l10n.meetingNextDay,
    if (date != null)
      DateFormat.yMMMEd(
        l10n.localeName,
      ).format(DateTime(date.year, date.month, date.day + (nextDay ? 1 : 0))),
    if (minutes != null) visitClock(minutes) else l10n.visitTimeNotSet,
  ].join(' · ');
  final label = name.trim().isEmpty
      ? l10n.placeLabel(stop.number)
      : name.trim();
  final link = PlaceLinkTarget(
    provider: stop.place.provider,
    providerPlaceId: stop.place.providerPlaceId,
    pin: stop.place.pin,
    label: label,
  ).directionsUri;
  final text = [
    '[$title]',
    when,
    if (name.trim().isEmpty) label else '${stop.number}. $label',
    if (message.trim().isNotEmpty) message.trim(),
    if (link != null) '${l10n.directions} $link',
  ].join('\n');
  return (title: title, text: text, hasLink: link != null);
}
