import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'package:pj_trip/components/ui/ticket_shape.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:pj_trip/services/ticket_raster.dart';
import 'package:pj_trip/store/journal_memories.dart';
import 'package:pj_trip/utils/city_code.dart';
import 'package:pj_trip/utils/trip_label.dart';

/// 공유용 하루를 새로 구성한다. 원본 여행 제목, 저장 날짜, 예약 시각,
/// 방문하지 않은 곳, 일기, 별도 메모는 가져오지 않는다.
ModelTravel visitedCourse(
  JournalMemory memory,
  Set<int> selected,
  AppLocalizations l,
) {
  final city = memory.travel.placeName.trim();
  final places = <ModelPlace>[];
  for (final p in memory.trip.places) {
    if (!p.visited || !selected.contains(p.id)) continue;
    places.add(
      ModelPlace(
        id: places.length + 1,
        tripId: 1,
        placeOrder: places.length,
        provider: p.provider,
        providerPlaceId: p.providerPlaceId,
        pin: p.pin,
        pinSource: p.pinSource,
        userLabel: p.userGivenName ?? l.placeLabel(places.length + 1),
      ),
    );
  }
  return ModelTravel(
    id: 0,
    travelName: city.isEmpty ? l.memoryPassCity : city,
    placeName: city,
    lat: memory.travel.lat,
    lng: memory.travel.lng,
    trips: [
      ModelTrip(id: 1, travelId: 0, tripName: '', tripOrder: 1, places: places),
    ],
  );
}

/// 여행을 다시 쓰거나 추천할 때에도 방문한 곳만 새 순번으로 만든다.
/// 장소별 ID를 새로 매겨 일차 사이에 중복되지 않게 한다.
ModelTravel storyCourse(
  ModelTravel travel,
  List<JournalMemory> memories,
  AppLocalizations l,
) {
  final days = <ModelTrip>[];
  var id = 0;
  for (final memory in memories) {
    if (memory.travel.id != travel.id) continue;
    final visited = visitedCourse(memory, {
      for (final p in memory.trip.places) p.id,
    }, l).trips.single.places;
    if (visited.isEmpty) continue;
    final n = days.length + 1;
    days.add(
      ModelTrip(
        id: n,
        travelId: 0,
        tripName: '',
        tripOrder: n,
        places: [
          for (final p in visited)
            ModelPlace(
              id: ++id,
              tripId: n,
              placeOrder: p.placeOrder,
              provider: p.provider,
              providerPlaceId: p.providerPlaceId,
              pin: p.pin,
              pinSource: p.pinSource,
              userLabel: p.userLabel,
            ),
        ],
      ),
    );
  }
  return ModelTravel(
    id: 0,
    travelName: travel.placeName.isEmpty ? l.memoryPassCity : travel.placeName,
    placeName: travel.placeName,
    lat: travel.lat,
    lng: travel.lng,
    bounds: travel.bounds,
    trips: days,
  );
}

Future<ui.Image> loadPassPhoto(File file) async {
  final buffer = await ui.ImmutableBuffer.fromFilePath(file.path);
  // 부호화 버퍼는 instantiateImageCodecWithSize가 해제한다.
  final codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (w, h) {
      final factor = math.min(1.0, 1600 / math.max(w, h));
      return ui.TargetImageSize(
        width: math.max(1, (w * factor).round()),
        height: math.max(1, (h * factor).round()),
      );
    },
  );
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

class MemoryPass {
  MemoryPass({
    required this.course,
    required this.l10n,
    this.date,
    this.photo,
    this.note = '',
  });
  final AppLocalizations l10n;
  final ModelTravel course;
  final DateTime? date;
  final ui.Image? photo;
  final String note;
  List<ModelPlace> get stops => course.trips.single.places;
  int get height =>
      351 + (note.trim().isEmpty ? 0 : 54) + math.min(4, stops.length) * 29;
  String courseText({bool guide = false}) => withCourseInvitation(
    buildItineraryText(
      travel: course,
      dayLabel: l10n.dayLabel,
      placeLabel: l10n.placeLabel,
      localeName: l10n.localeName,
      useDirections: true,
    ),
    appTitle: l10n.appTitle,
    guide: guide ? l10n.courseGuideLine : null,
  );
  Future<RenderedCard> render() => renderTicketBitmap((canvas) {
    _draw(canvas);
    return height;
  });

  // 미리보기와 PNG는 같은 내용과 자간, 사진 자르기를 사용한다.
  void _draw(Canvas c) {
    const colors = AppColors.light;
    const coral = AppPalette.coral;
    final ink = colors.ink;
    final h = height.toDouble();
    final paint = Paint();
    c.save();
    c.drawRect(Rect.fromLTWH(0, 0, 360, h), paint..color = colors.bgDeep);
    final paper = RRect.fromRectAndRadius(
      Rect.fromLTWH(10, 10, 340, h - 20),
      const Radius.circular(17),
    );
    c.clipRRect(paper);
    c.drawRRect(paper, paint..color = colors.ticket);
    c.drawRect(const Rect.fromLTRB(10, 10, 350, 52), paint..color = ink);
    c.drawCircle(const Offset(30, 31), 4, paint..color = coral);
    final strip = AppTextStyles.monoChip.copyWith(
      color: colors.ticket,
      fontSize: 12,
      letterSpacing: 1.3,
    );
    paintTicketText(c, 'MEMORY PASS', 42, 31, 145, strip);
    if (date case final d?) {
      paintTicketText(
        c,
        '${d.year}.${padDayNumber(d.month)}.${padDayNumber(d.day)}',
        185,
        31,
        144,
        strip.copyWith(letterSpacing: 0.3),
        align: TextAlign.right,
      );
    }
    const area = Rect.fromLTWH(22, 64, 316, 166);
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(area, const Radius.circular(9)));
    if (photo case final image?) {
      paintImage(
        canvas: c,
        rect: area,
        image: image,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
      );
    } else {
      _sunset(c, area);
    }
    c.restore();
    final big = AppTextStyles.cityTitle.copyWith(
      fontFamily: kSerifFontFamily,
      fontSize: 26,
      fontWeight: FontWeight.w700,
      color: ink,
    );
    paintTicketText(c, course.travelName, 28, 260, 220, big, maxHeight: 40);
    final code = course.placeName.isEmpty
        ? 'TRIP'
        : cityCodeOf(course.placeName);
    c.save();
    c.translate(295, 258);
    c.rotate(-.10);
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-33, -15, 66, 30),
        const Radius.circular(5),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = coral
        ..strokeWidth = 1.4,
    );
    paintTicketText(
      c,
      code,
      -29,
      0,
      58,
      AppTextStyles.monoChip.copyWith(
        color: colors.coralText,
        fontSize: 17,
        letterSpacing: 1,
      ),
      align: TextAlign.center,
    );
    c.restore();
    var y = 288.0;
    if (note.trim().isNotEmpty) {
      paintTicketText(
        c,
        note,
        28,
        y + 17,
        304,
        AppTextStyles.body.copyWith(
          fontFamily: kSerifFontFamily,
          fontSize: 15,
          height: 1.45,
          color: ink,
        ),
        lines: 2,
        maxHeight: 47,
      );
      y += 54;
    }
    final count = math.min(4, stops.length);
    for (var i = 0; i < count; i++) {
      final cy = y + 9;
      if (i < count - 1) {
        c.drawLine(
          Offset(37, cy),
          Offset(37, cy + 29),
          Paint()
            ..color = colors.lineStrong
            ..strokeWidth = 1.2,
        );
      }
      c.drawCircle(Offset(37, cy), 9, paint..color = ink);
      paintTicketText(
        c,
        '${i + 1}',
        28,
        cy,
        18,
        AppTextStyles.monoChip.copyWith(color: colors.ticket, fontSize: 11),
        align: TextAlign.center,
      );
      final extra = i == count - 1 && stops.length > count;
      paintTicketText(
        c,
        stops[i].userLabel!,
        56,
        cy,
        extra ? 196 : 270,
        AppTextStyles.rowTitle.copyWith(fontSize: 14, color: ink),
      );
      if (extra) {
        paintTicketText(
          c,
          l10n.memoryPassMore(stops.length - count),
          253,
          cy,
          77,
          AppTextStyles.subStrong.copyWith(color: colors.coralText),
          align: TextAlign.right,
        );
      }
      y += 29;
    }
    final seam = h - 55;
    c.drawPath(
      perforationCuts(
        start: Offset(10, seam),
        end: Offset(350, seam),
        style: kMiniTicketPerforation,
      ),
      paint..color = colors.bgDeep,
    );
    final bottom = seam + 22;
    paintTicketText(
      c,
      stops.isEmpty ? l10n.memoryPass : l10n.journalVisited(stops.length),
      28,
      bottom,
      185,
      AppTextStyles.subStrong.copyWith(color: ink),
    );
    final flight = Path()
      ..moveTo(307, bottom)
      ..lineTo(329, bottom - 8)
      ..lineTo(321, bottom + 11)
      ..lineTo(317, bottom + 3)
      ..close();
    c.drawPath(flight, paint..color = coral);
    final trail = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = colors.lineStrong;
    c.drawPath(
      Path()
        ..moveTo(218, bottom + 3)
        ..quadraticBezierTo(234, bottom - 7, 250, bottom)
        ..cubicTo(270, bottom + 8, 273, bottom - 10, 264, bottom - 7)
        ..cubicTo(255, bottom - 4, 270, bottom + 11, 301, bottom + 2),
      trail,
    );
    c.restore();
  }

  /// 사진이 없는 날에는 노을과 겹친 산 능선을 그린다.
  void _sunset(Canvas c, Rect rect) {
    final p = Paint();
    c.drawRect(
      rect,
      p
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB6D1D8), Color(0xFFFBE2B8), Color(0xFFF7B591)],
        ).createShader(rect),
    );
    p.shader = null;
    c.drawCircle(
      const Offset(243, 135),
      34,
      p..color = const Color(0xFFFFF6D4),
    );
    c.drawPath(
      Path()
        ..moveTo(20, 158)
        ..quadraticBezierTo(91, 102, 169, 146)
        ..quadraticBezierTo(230, 181, 338, 117)
        ..lineTo(340, 232)
        ..lineTo(20, 232)
        ..close(),
      p..color = const Color(0xFF6F9C9C),
    );
    c.drawPath(
      Path()
        ..moveTo(20, 165)
        ..cubicTo(95, 198, 161, 114, 274, 162)
        ..lineTo(340, 173)
        ..lineTo(340, 232)
        ..lineTo(20, 232)
        ..close(),
      p..color = const Color(0xFF346975),
    );
    c.drawPath(
      Path()
        ..moveTo(20, 181)
        ..quadraticBezierTo(130, 226, 340, 150)
        ..lineTo(340, 232)
        ..lineTo(20, 232)
        ..close(),
      p..color = AppPalette.ink,
    );
  }
}

class MemoryPassPainter extends CustomPainter {
  const MemoryPassPainter(this.pass);
  final MemoryPass pass;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 360, size.height / pass.height);
    pass._draw(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(MemoryPassPainter oldDelegate) => pass != oldDelegate.pass;
}
