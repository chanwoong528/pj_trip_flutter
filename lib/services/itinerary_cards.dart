import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:pj_trip/components/ui/ticket_shape.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/domain/visit_time.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/trip_label.dart';

typedef CardStop = ({int number, String name, String? time});

/// 이미지를 그리기 전에 공유 가능한 필드만 추린다. 일차 안에서의 장 번호와
/// 전체 미리보기의 장 번호는 다르므로 각 장에 일차 안의 순서를 보관한다.
typedef ItineraryCardPage = ({
  String title,
  int day,
  DateTime? date,
  int part,
  int parts,
  List<CardStop> stops,
});

const _pageSize = 5;

List<ItineraryCardPage> buildItineraryCards({
  required ModelTravel travel,
  required Map<int, String> labelOverrides,
  required AppLocalizations l10n,
}) {
  final pages = <ItineraryCardPage>[];
  for (final trip in travel.trips) {
    final places = trip.places;
    final parts = (places.length / _pageSize).ceil();
    for (int page = 0; page < parts; page++) {
      final start = page * _pageSize;
      final end = math.min(start + _pageSize, places.length);
      final stops = <CardStop>[];
      for (int i = start; i < end; i++) {
        final place = places[i];
        final typed = labelOverrides[place.id]?.trim() ?? '';
        stops.add((
          number: i + 1,
          name: typed.isNotEmpty
              ? typed
              : place.userGivenName ?? l10n.placeLabel(i + 1),
          time: visitMinutes(place.visitTime) == null ? null : place.visitTime,
        ));
      }
      pages.add((
        title: travel.travelName,
        day: trip.tripOrder,
        date: travel.dateOfTrip(trip.tripOrder),
        part: page + 1,
        parts: parts,
        stops: stops,
      ));
    }
  }
  return pages;
}

typedef RenderedCard = ({ui.Image image, Uint8List png});

/// 미리 본 장은 그대로 재사용하고 나머지는 차례대로 그려 원본 비트맵을 바로 해제한다.
/// 선택한 일차와 장소 순서를 그대로 유지한다.
Stream<({String name, Uint8List png})> itineraryAttachments({
  required List<ItineraryCardPage> pages,
  required AppLocalizations l10n,
  required int selected,
  required Uint8List preview,
  required bool all,
}) async* {
  for (final (index, page) in pages.indexed) {
    if (!all && index != selected) continue;
    final name = 'day-${padDayNumber(page.day)}-${padDayNumber(page.part)}.png';
    if (index == selected) {
      yield (name: name, png: preview);
    } else {
      final rendered = await renderItineraryCard(page, l10n);
      rendered.image.dispose();
      yield (name: name, png: rendered.png);
    }
  }
}

/// 한 장만 그려서 같은 래스터를 미리보기와 무손실 PNG로 쓴다.
/// 미리보기를 닫거나 넘길 때 호출자가 image를 dispose한다.
Future<RenderedCard> renderItineraryCard(
  ItineraryCardPage page,
  AppLocalizations l10n,
) async {
  const scale = 3;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(scale.toDouble());
  final height = _paintTicket(canvas, page, l10n);
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(360 * scale, height * scale);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('PNG encoding failed');
      return (
        image: image,
        png: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
    } catch (_) {
      image.dispose();
      rethrow;
    }
  } finally {
    picture.dispose();
  }
}

// 다크 모드에서도 받는 사람에게는 같은 색의 종이 탑승권을 보낸다.
const _colors = AppColors.light;

int _paintTicket(Canvas canvas, ItineraryCardPage page, AppLocalizations l10n) {
  final count = page.stops.length;
  final height = math.max(410, 236 + count * 74);
  final seam = height - 74.0;
  final rowHeight = (seam - 162) / count;
  final paint = Paint();
  canvas.drawColor(_colors.bgDeep, BlendMode.src);
  final card = RRect.fromRectAndRadius(
    Rect.fromLTRB(12, 12, 348, height - 12.0),
    const Radius.circular(AppRadius.ticket),
  );
  canvas.clipRRect(card);
  canvas.drawRRect(card, paint..color = _colors.ticket);
  canvas.drawRect(
    const Rect.fromLTRB(12, 12, 348, 148),
    paint..color = _colors.ink,
  );
  canvas.drawRect(
    const Rect.fromLTWH(32, 32, 4, 14),
    paint..color = _colors.coral,
  );
  _text(
    canvas,
    l10n.dayChip(padDayNumber(page.day)),
    44,
    39,
    120,
    AppTextStyles.monoChip.copyWith(color: _colors.ticket, fontSize: 15),
  );
  if (page.date case final date?) {
    final stamp =
        '${date.year}.${padDayNumber(date.month)}.${padDayNumber(date.day)}';
    _text(
      canvas,
      stamp,
      175,
      39,
      153,
      AppTextStyles.monoChip.copyWith(color: _colors.ticket, fontSize: 14),
      align: TextAlign.right,
    );
  }
  _text(
    canvas,
    page.title,
    32,
    86,
    296,
    AppTextStyles.title.copyWith(
      fontSize: 27,
      color: _colors.ticket,
      height: 1.15,
    ),
    lines: 3,
    maxHeight: 68,
  );
  _flightLine(canvas);

  final first = 155 + rowHeight / 2;
  canvas.drawLine(
    Offset(48, first),
    Offset(48, first + rowHeight * (count - 1)),
    paint
      ..color = _colors.lineStrong
      ..strokeWidth = 1.5,
  );
  for (final (index, stop) in page.stops.indexed) {
    final center = first + index * rowHeight;
    if (index > 0) {
      final y = center - rowHeight / 2;
      canvas.drawLine(
        Offset(80, y),
        Offset(328, y),
        paint
          ..color = _colors.line
          ..strokeWidth = 0.8,
      );
    }
    canvas.drawCircle(Offset(48, center), 17, paint..color = _colors.ink);
    _text(
      canvas,
      padDayNumber(stop.number),
      33,
      center,
      30,
      AppTextStyles.badgeNumber.copyWith(color: _colors.ticket),
      align: TextAlign.center,
    );
    final nameTop = _text(
      canvas,
      stop.name,
      80,
      center + (stop.time == null ? 0 : 10),
      248,
      AppTextStyles.headline.copyWith(
        fontSize: count < 3 ? 22 : 18,
        color: _colors.ink,
        height: 1.14,
      ),
      lines: 3,
      maxHeight: rowHeight - (stop.time == null ? 16 : 32),
    );
    if (stop.time case final time?) {
      _text(
        canvas,
        time,
        80,
        nameTop - 12,
        248,
        AppTextStyles.monoChip.copyWith(fontSize: 14, color: _colors.inkSub),
      );
    }
  }

  canvas.drawPath(
    perforationCuts(
      start: Offset(12, seam),
      end: Offset(348, seam),
      style: kMiniTicketPerforation,
    ),
    paint..color = _colors.bgDeep,
  );
  final bottom = seam + 31;
  _text(
    canvas,
    '${l10n.ticketStops}  ${padDayNumber(count)}',
    32,
    bottom,
    84,
    AppTextStyles.monoChip.copyWith(color: _colors.inkSub),
  );
  if (page.parts > 1) {
    _text(
      canvas,
      '${l10n.dayChip(padDayNumber(page.day))}  ${page.part}/${page.parts}',
      118,
      bottom,
      116,
      AppTextStyles.monoChip.copyWith(color: _colors.ink),
      align: TextAlign.center,
    );
  }
  // 장식용 줄무늬는 모든 티켓에서 동일하며 여행 정보를 인코딩하지 않는다.
  var x = 328.0;
  for (final width in const [
    2,
    4,
    1,
    1,
    2,
    3,
    1,
    2,
    2,
    4,
    2,
    1,
    4,
    1,
    2,
    3,
    1,
    2,
  ]) {
    canvas.drawRect(
      Rect.fromLTWH(x - width, bottom - 11, width.toDouble(), 22),
      paint..color = _colors.ink,
    );
    x -= width + 2;
  }
  return height;
}

void _flightLine(Canvas canvas) {
  final paint = Paint()
    ..color = _colors.lineStrong
    ..strokeWidth = 1;
  for (double x = 32; x < 328; x += 8) {
    if ((x - 180).abs() > 17) {
      canvas.drawLine(Offset(x, 131), Offset(x + 4, 131), paint);
    }
  }
  final plane = Path()
    ..moveTo(191, 131)
    ..lineTo(188, 129)
    ..lineTo(183, 129)
    ..lineTo(177, 121)
    ..lineTo(174, 121)
    ..lineTo(177, 129)
    ..lineTo(172, 129)
    ..lineTo(169, 126)
    ..lineTo(167, 126)
    ..lineTo(169, 131)
    ..lineTo(167, 136)
    ..lineTo(169, 136)
    ..lineTo(172, 133)
    ..lineTo(177, 133)
    ..lineTo(174, 141)
    ..lineTo(177, 141)
    ..lineTo(183, 133)
    ..lineTo(188, 133)
    ..close();
  canvas.drawPath(plane, paint..color = _colors.coral);
}

/// 긴 한글 이름은 줄바꿈 후 크기를 줄이고, 매우 긴 검색어만 말줄임한다.
double _text(
  Canvas canvas,
  String text,
  double x,
  double y,
  double width,
  TextStyle style, {
  int lines = 1,
  double maxHeight = 26,
  TextAlign align = TextAlign.left,
}) {
  final painter = TextPainter(
    textDirection: TextDirection.ltr,
    textAlign: align,
    maxLines: lines,
    ellipsis: '…',
  );
  try {
    final label = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    for (double size = style.fontSize!; size >= 10; size--) {
      painter.text = TextSpan(
        text: label,
        style: style.copyWith(fontSize: size),
      );
      painter.layout(minWidth: width, maxWidth: width);
      if (!painter.didExceedMaxLines && painter.height <= maxHeight) break;
    }
    final top = y - painter.height / 2;
    painter.paint(canvas, Offset(x, top));
    return top;
  } finally {
    painter.dispose();
  }
}
