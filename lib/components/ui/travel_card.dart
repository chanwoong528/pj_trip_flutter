import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:intl/intl.dart';

import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/trip_label.dart';

const double _cardRadius = 16;
const double _iconBoxSize = 50;

enum _TravelCardAction { open, edit, share, delete }

/// 홈의 여행 카드. 탭하면 열고, ⋯ 메뉴에서 열기·정보 수정·공유·삭제를 고른다.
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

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

    return Container(
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(_cardRadius),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.05),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color:
                theme.cardTheme.shadowColor ??
                Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_cardRadius),
        child: Slidable(
          key: ValueKey(travel.id),
          startActionPane: ActionPane(
            motion: const ScrollMotion(),
            children: [
              SlidableAction(
                onPressed: onShare,
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                icon: Icons.share,
                label: l10n.share,
              ),
            ],
          ),
          endActionPane: ActionPane(
            motion: const ScrollMotion(),
            children: [
              SlidableAction(
                onPressed: onDelete,
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
                icon: Icons.delete,
                label: l10n.delete,
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  label: summary.semanticsLabel,
                  // 안쪽 InkWell의 탭 동작이 제외되므로 여기서 직접 연결한다.
                  onTap: onTap,
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 4, 16),
                      child: Row(
                        children: [
                          Container(
                            width: _iconBoxSize,
                            height: _iconBoxSize,
                            decoration: BoxDecoration(
                              color: colorScheme.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.flight_takeoff,
                              color: colorScheme.primary,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  travel.travelName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (summary.destination != null)
                                  Text(
                                    summary.destination!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall,
                                  ),
                                const SizedBox(height: 4),
                                Text(
                                  summary.details,
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              PopupMenuButton<_TravelCardAction>(
                tooltip: l10n.more,
                icon: const Icon(Icons.more_horiz_rounded),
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
                      style: TextStyle(color: colorScheme.error),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 카드에 보여 줄 문구. 여행지 이름이 여행 이름과 같으면 한 번만 보여 준다.
class _TravelSummary {
  const _TravelSummary({
    required this.destination,
    required this.details,
    required this.semanticsLabel,
  });

  /// 여행 이름과 다를 때만 값이 있다.
  final String? destination;

  /// "3월 14일 – 3월 16일 · 장소 4곳" 또는 시작일이 없으면 "3일 · 장소 4곳".
  final String details;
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
    final period = _formatPeriod(
      travel,
      dayCount: dayCount,
      dayCountText: l10n.tripDayCount(dayCount),
      localeName: localeName,
    );
    final details = '$period · ${l10n.tripPlaceCount(placeCount)}';

    return _TravelSummary(
      destination: destination,
      details: details,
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
