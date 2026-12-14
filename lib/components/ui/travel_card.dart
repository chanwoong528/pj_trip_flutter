import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:intl/intl.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/ticket_shape.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/city_code.dart';
import 'package:pj_trip/utils/trip_label.dart';

enum _TravelCardAction { open, edit, share, delete }

/// 공유 쪽으로 끝까지 밀었을 때 아래 조각이 오른쪽 끝을 축으로 꺾이는 각도(3도).
/// 오른쪽은 붙어 있어 "찢다 만" 모양이 된다. 스플래시의 기울기와 같다.
const double _maxStubTilt = 3 * math.pi / 180;

/// D-day 도장 기울기(-6도).
const double _stampAngle = -6 * math.pi / 180;

/// 출발·도착 코드 사이 경로 표시(점선 + 비행기 화살표) 너비.
const double _routeMarkWidth = 90;
const double _routeMarkHeight = 20;

/// 홈의 여행 티켓(보딩패스). 탭하면 열고, ⋯ 메뉴에서 열기·정보 수정·공유·삭제를 고른다.
/// 옆으로 밀기(공유·삭제)는 같은 기능의 지름길로 남겨 둔다.
class TravelCard extends StatelessWidget {
  const TravelCard({
    super.key,
    required this.travel,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onShare,
  });

  final ModelTravel travel;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  /// 삭제 확인은 부르는 쪽에서 한다.
  final ValueChanged<BuildContext> onDelete;

  /// 공유 시트 기준 위치를 잡을 수 있도록 카드의 context를 넘긴다.
  final ValueChanged<BuildContext> onShare;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final borderRadius = BorderRadius.circular(AppRadius.ticket);

    final summary = _TravelSummary.of(
      travel,
      l10n: l10n,
      localeName: localeNameOf(context),
    );

    void onSelectMenu(_TravelCardAction action) {
      switch (action) {
        case _TravelCardAction.open:
          onTap();
        case _TravelCardAction.edit:
          onEdit();
        case _TravelCardAction.share:
          onShare(context);
        case _TravelCardAction.delete:
          onDelete(context);
      }
    }

    return Slidable(
      key: ValueKey(travel.id),
      startActionPane: ActionPane(
        motion: const ScrollMotion(),
        children: [
          SlidableAction(
            onPressed: onShare,
            backgroundColor: colors.ink,
            foregroundColor: colors.onInk,
            borderRadius: borderRadius,
            icon: CupertinoIcons.share,
            label: l10n.share,
          ),
        ],
      ),
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        children: [
          SlidableAction(
            onPressed: onDelete,
            backgroundColor: colors.danger,
            foregroundColor: colors.onCoral,
            borderRadius: borderRadius,
            icon: CupertinoIcons.trash,
            label: l10n.delete,
          ),
        ],
      ),
      child: Stack(
        children: [
          Semantics(
            button: true,
            label: summary.semanticsLabel,
            // 안쪽 탭 영역의 동작이 제외되므로 여기서 직접 연결한다.
            onTap: onTap,
            excludeSemantics: true,
            child: Pressable(
              onTap: onTap,
              borderRadius: borderRadius,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 위 조각: 남색 머리 + 출발·도착. 아래 가장자리에 절취선 반쪽이 파인다.
                  DecoratedBox(
                    decoration: ShapeDecoration(
                      color: colors.ticket,
                      shadows: AppShadows.ticket,
                      shape: const TicketHalfBorder(
                        isSeamAtBottom: true,
                        cornerRadius: AppRadius.ticket,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          constraints: const BoxConstraints(
                            minHeight: AppSizes.touchTarget,
                          ),
                          padding: const EdgeInsets.only(
                            left: AppSpacing.l,
                            right: AppSizes.touchTarget,
                          ),
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(
                            color: colors.ink,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(AppRadius.ticket),
                            ),
                          ),
                          child: Row(
                            children: [
                              CustomPaint(
                                size: const Size(_barcodeWidth, AppSpacing.l),
                                painter: _BarcodePainter(colors.onInk),
                              ),
                              if (summary.destination != null) ...[
                                const SizedBox(width: AppSpacing.m),
                                Expanded(
                                  child: Text(
                                    travel.travelName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.headline.copyWith(
                                      fontFamily: kSerifFontFamily,
                                      color: colors.onInk,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        _TicketRoute(travel: travel, summary: summary),
                        SizedBox(height: kTicketPerforation.notchRadius),
                      ],
                    ),
                  ),
                  _TicketStub(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: kTicketPerforation.notchRadius),
                        _TicketDetails(travel: travel, summary: summary),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: PopupMenuButton<_TravelCardAction>(
              tooltip: l10n.more,
              icon: Icon(
                CupertinoIcons.ellipsis,
                size: 20,
                color: colors.onInk,
              ),
              onSelected: onSelectMenu,
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: _TravelCardAction.open,
                  child: Text(l10n.openTravel),
                ),
                PopupMenuItem(
                  value: _TravelCardAction.edit,
                  child: Text(l10n.editTravel),
                ),
                PopupMenuItem(
                  value: _TravelCardAction.share,
                  child: Text(l10n.share),
                ),
                PopupMenuItem(
                  value: _TravelCardAction.delete,
                  child: Text(
                    l10n.delete,
                    style: TextStyle(color: colors.danger),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const double _barcodeWidth = 39;

class _BarcodePainter extends CustomPainter {
  const _BarcodePainter(this.color);

  final Color color;
  static const _bars = [2, 1, 3, 1, 2, 4, 1, 2, 3, 2];
  static const double _gap = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    var x = 0.0;
    for (final width in _bars) {
      canvas.drawRect(
        Rect.fromLTWH(x, 0, width.toDouble(), size.height),
        paint,
      );
      x += width + _gap;
    }
  }

  @override
  bool shouldRepaint(_BarcodePainter oldDelegate) => oldDelegate.color != color;
}

/// 티켓 위: 여행 이름, 출발 코드 — 점선·비행기 화살표 — 도착 코드.
class _TicketRoute extends StatelessWidget {
  const _TicketRoute({required this.travel, required this.summary});

  final ModelTravel travel;
  final _TravelSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final arrivalName = summary.destination ?? travel.travelName;
    final arrivalCode = cityCodeOf(arrivalName);
    final isUpcoming = summary.departure is _UpcomingDeparture;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: _CityCode(
                  code: kDepartureCityCode,
                  name: l10n.departureCity,
                  alignment: CrossAxisAlignment.start,
                ),
              ),
              CustomPaint(
                size: const Size(_routeMarkWidth, _routeMarkHeight),
                painter: _RouteMarkPainter(
                  lineColor: colors.lineStrong,
                  arrowColor: isUpcoming ? colors.coral : colors.ink,
                ),
              ),
              Expanded(
                child: _CityCode(
                  code: arrivalCode,
                  name: arrivalName,
                  alignment: CrossAxisAlignment.end,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CityCode extends StatelessWidget {
  const _CityCode({
    required this.code,
    required this.name,
    required this.alignment,
  });

  final String code;
  final String name;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          code,
          maxLines: 1,
          style: AppTextStyles.monoCode.copyWith(color: colors.ink),
        ),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.micro.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: colors.inkMuted,
          ),
        ),
      ],
    );
  }
}

/// 가운데 가로 점선과 비행기 모양 화살표.
class _RouteMarkPainter extends CustomPainter {
  const _RouteMarkPainter({required this.lineColor, required this.arrowColor});

  static const double _strokeWidth = 1.5;
  static const double _dash = 3;
  static const double _gap = 4;

  final Color lineColor;
  final Color arrowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final centerY = size.height / 2;
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = _strokeWidth;
    for (double x = 0; x < size.width; x += _dash + _gap) {
      canvas.drawLine(
        Offset(x, centerY),
        Offset((x + _dash).clamp(0, size.width), centerY),
        linePaint,
      );
    }

    // 시안 SVG: M40 4 L52 10 L40 16 L43 10 Z (90×20 기준).
    final scaleX = size.width / _routeMarkWidth;
    final scaleY = size.height / _routeMarkHeight;
    final arrow = Path()
      ..moveTo(40 * scaleX, 4 * scaleY)
      ..lineTo(52 * scaleX, 10 * scaleY)
      ..lineTo(40 * scaleX, 16 * scaleY)
      ..lineTo(43 * scaleX, 10 * scaleY)
      ..close();
    canvas.drawPath(arrow, Paint()..color = arrowColor);
  }

  @override
  bool shouldRepaint(_RouteMarkPainter oldDelegate) {
    return oldDelegate.lineColor != lineColor ||
        oldDelegate.arrowColor != arrowColor;
  }
}

/// 티켓 아래 조각. 위 가장자리에 절취선 반쪽이 파인다.
/// 카드를 공유 쪽으로 밀면 민 만큼 오른쪽 끝을 축으로 꺾여, 절취선을 따라 찢어지다 만 모양이 된다.
class _TicketStub extends StatelessWidget {
  const _TicketStub({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final stub = DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.ticket,
        shadows: AppShadows.ticket,
        shape: const TicketHalfBorder(
          isSeamAtBottom: false,
          cornerRadius: AppRadius.ticket,
        ),
      ),
      child: child,
    );

    final controller = Slidable.of(context);
    if (controller == null) return stub;

    return AnimatedBuilder(
      animation: controller.animation,
      child: stub,
      builder: (context, stub) {
        final shareExtent = controller.startActionPaneExtentRatio;
        final isOpeningShare = controller.ratio > 0 && shareExtent > 0;
        final tearProgress = isOpeningShare
            ? (controller.ratio / shareExtent).clamp(0.0, 1.0)
            : 0.0;
        // 반시계로 돌려 왼쪽이 내려가게 한다.
        return Transform.rotate(
          angle: -_maxStubTilt * tearProgress,
          alignment: Alignment.topRight,
          child: stub,
        );
      },
    );
  }
}

/// 티켓 아래: DATE / DAYS / STOPS 라벨과 값, 오른쪽 D-day 도장.
class _TicketDetails extends StatelessWidget {
  const _TicketDetails({required this.travel, required this.summary});

  final ModelTravel travel;
  final _TravelSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (summary.dateRange != null) ...[
            Flexible(
              child: _TicketField(
                label: l10n.ticketDate,
                value: summary.dateRange!,
              ),
            ),
            const SizedBox(width: AppSpacing.l),
          ],
          _TicketField(label: l10n.ticketDays, value: summary.dayCountText),
          const SizedBox(width: AppSpacing.l),
          _TicketField(label: l10n.ticketStops, value: summary.stopCountText),
          if (summary.dateRange == null) const Spacer(),
          if (summary.departure case final departure?) ...[
            const SizedBox(width: AppSpacing.m),
            _DepartureStamp(departure: departure),
          ],
        ],
      ),
    );
  }
}

class _TicketField extends StatelessWidget {
  const _TicketField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTextStyles.monoLabel.copyWith(color: colors.inkMuted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: colors.ink,
          ),
        ),
      ],
    );
  }
}

/// -6도 기운 도장: 다가오는 여행은 coral "D-n", 지난 여행은 inkMuted "DONE".
class _DepartureStamp extends StatelessWidget {
  const _DepartureStamp({required this.departure});

  final _Departure departure;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final (text, color) = switch (departure) {
      _UpcomingDeparture(:final daysLeft) => (
        l10n.ticketDDay(daysLeft),
        colors.coral,
      ),
      _PastDeparture() => (l10n.ticketDone, colors.inkMuted),
    };

    return Transform.rotate(
      angle: _stampAngle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 1.5),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(
          text,
          style: AppTextStyles.monoLabel.copyWith(
            color: color,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

/// 시작일 기준 출발 상태. 시작일이 없으면 도장을 찍지 않는다.
sealed class _Departure {
  const _Departure();

  static _Departure? of(ModelTravel travel, {required int dayCount}) {
    final startDate = travel.startDate;
    if (startDate == null) return null;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final endDate = travel.dateOfTrip(dayCount < 1 ? 1 : dayCount)!;
    if (endDate.isBefore(today)) return const _PastDeparture();

    final daysLeft = startDate.difference(today).inDays;
    return _UpcomingDeparture(daysLeft < 0 ? 0 : daysLeft);
  }
}

/// 출발 전이거나 여행 중(0 = D-DAY).
class _UpcomingDeparture extends _Departure {
  const _UpcomingDeparture(this.daysLeft);

  final int daysLeft;
}

class _PastDeparture extends _Departure {
  const _PastDeparture();
}

/// 카드에 보여 줄 문구. 여행지 이름이 여행 이름과 같으면 한 번만 보여 준다.
class _TravelSummary {
  const _TravelSummary({
    required this.destination,
    required this.dateRange,
    required this.dayCountText,
    required this.stopCountText,
    required this.departure,
    required this.semanticsLabel,
  });

  /// 여행 이름과 다를 때만 값이 있다.
  final String? destination;

  /// 시작일이 있을 때 "3월 14일 – 3월 16일".
  final String? dateRange;

  /// "3일".
  final String dayCountText;

  /// "4곳".
  final String stopCountText;
  final _Departure? departure;
  final String semanticsLabel;

  factory _TravelSummary.of(
    ModelTravel travel, {
    required AppLocalizations l10n,
    required String localeName,
  }) {
    final placeName = travel.placeName.trim();
    final isSameAsName =
        placeName.isEmpty || placeName == travel.travelName.trim();
    final destination = isSameAsName ? null : placeName;

    final dayCount = travel.trips.length;
    final placeCount = travel.trips.fold<int>(
      0,
      (count, trip) => count + trip.places.length,
    );
    final dayCountText = l10n.tripDayCount(dayCount);
    final period = _formatPeriod(
      travel,
      dayCount: dayCount,
      dayCountText: dayCountText,
      localeName: localeName,
    );
    // 읽어 주는 문구는 기존과 같다: "3월 14일 – 3월 16일 · 장소 4곳".
    final details = '$period · ${l10n.tripPlaceCount(placeCount)}';

    return _TravelSummary(
      destination: destination,
      dateRange: travel.startDate == null ? null : period,
      dayCountText: dayCountText,
      stopCountText: l10n.ticketStopCount(placeCount),
      departure: _Departure.of(travel, dayCount: dayCount),
      semanticsLabel: [travel.travelName, ?destination, details].join(', '),
    );
  }
}

/// 시작일이 있으면 날짜 범위, 없으면 "N일".
String _formatPeriod(
  ModelTravel travel, {
  required int dayCount,
  required String dayCountText,
  required String localeName,
}) {
  final startDate = travel.startDate;
  if (startDate == null) return dayCountText;

  final endDate = travel.dateOfTrip(dayCount) ?? startDate;
  final isThisYear =
      startDate.year == DateTime.now().year && endDate.year == startDate.year;
  final dateFormat = isThisYear
      ? DateFormat.MMMd(localeName)
      : DateFormat.yMMMd(localeName);
  final startText = dateFormat.format(startDate);
  if (dayCount <= 1) return startText;
  return '$startText – ${dateFormat.format(endDate)}';
}
