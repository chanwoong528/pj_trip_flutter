import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/bot_sheet_departure.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/dashed_line.dart';
import 'package:pj_trip/components/ui/google_attribution.dart';
import 'package:pj_trip/components/ui/list/list_places.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/domain/day_focus.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/domain/visit_time.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 접힌 지도에서 한 장소를 선택하고, 같은 일차의 다음 약속을 확인한다.
/// 선택만 바꾸므로 동선, 예정 시각, 다녀온 곳에는 영향을 주지 않는다.
class DayStopCard extends StatelessWidget {
  const DayStopCard({
    super.key,
    required this.stops,
    required this.focus,
    required this.onSelect,
    required this.onDirections,
    required this.onRelink,
    required this.onMeeting,
    required this.onDetail,
  });

  final List<PlaceView> stops;
  final DayFocus focus;
  final ValueChanged<PlaceView> onSelect;
  final VoidCallback? onDirections;
  final VoidCallback? onRelink;
  final VoidCallback onMeeting;
  final VoidCallback onDetail;

  Future<void> _pickStop(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final picked = await showModalBottomSheet<PlaceView>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) => BotSheetFrame(
        child: ListView.builder(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.l),
          itemCount: stops.length + 1,
          itemBuilder: (context, row) {
            if (row == 0) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  0,
                  AppSpacing.screen,
                  AppSpacing.s,
                ),
                child: Text(
                  l.mapPickStop,
                  style: AppTextStyles.title.copyWith(color: colors.ink),
                ),
              );
            }
            final stop = stops[row - 1];
            final selected = row - 1 == focus.index;
            return ListTile(
              key: ValueKey('pick-stop-${stop.place.id}'),
              selected: selected,
              selectedTileColor: colors.ticket,
              leading: Text(
                circledNumber(row),
                style: AppTextStyles.headline.copyWith(color: colors.coralText),
              ),
              title: Text(
                stop.displayTitle(l.placeLabel),
                style: AppTextStyles.rowTitle.copyWith(color: colors.ink),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StopTime(stop),
                  if (stop.place.provider == PlaceProvider.google &&
                      stop.place.userLabel == null &&
                      stop.liveTitle != null)
                    const GoogleAttribution(),
                ],
              ),
              trailing: selected
                  ? Icon(CupertinoIcons.checkmark, color: colors.ink)
                  : null,
              onTap: () => Navigator.pop(sheet, stop),
            );
          },
        ),
      ),
    );
    if (context.mounted && picked != null) onSelect(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final selected = stops[focus.index];
    final title = selected.displayTitle(l.placeLabel);
    final canPick = stops.length > 1;
    final next = focus.nextIndex == null ? null : stops[focus.nextIndex!];
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xs,
        AppSpacing.screen,
        AppSpacing.l,
      ),
      child: Material(
        color: colors.ticket,
        elevation: 2,
        shadowColor: AppPalette.shadowInk.withValues(alpha: 0.20),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: colors.line),
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    button: true,
                    hint: canPick ? l.mapChangeStop : l.showPlaceDetail,
                    child: InkWell(
                      key: const ValueKey('day-stop-picker'),
                      onTap: canPick ? () => _pickStop(context) : onDetail,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.l,
                          AppSpacing.m,
                          AppSpacing.xs,
                          AppSpacing.m,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  circledNumber(selected.order),
                                  style: AppTextStyles.headline.copyWith(
                                    color: colors.coralText,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Flexible(
                                  child: Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.headline.copyWith(
                                      color: colors.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Icon(
                                  canPick
                                      ? CupertinoIcons.chevron_down
                                      : CupertinoIcons.chevron_right,
                                  size: 13,
                                  color: colors.inkSub,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: _StopTime(selected),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (onDirections != null || onRelink != null)
                  _StopAction(
                    key: const ValueKey('day-stop-directions'),
                    icon: onDirections == null
                        ? CupertinoIcons.link
                        : CupertinoIcons.arrow_turn_up_right,
                    label: onDirections == null ? l.mapConnect : l.directions,
                    onPressed: onDirections ?? onRelink!,
                    primary: true,
                  ),
                _StopAction(
                  key: const ValueKey('day-stop-meeting'),
                  icon: CupertinoIcons.person_2,
                  label: l.meetingAction,
                  onPressed: onMeeting,
                ),
                const SizedBox(width: AppSpacing.s),
              ],
            ),
            if (next != null) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
                child: CustomPaint(
                  painter: DashedLinePainter(
                    color: colors.lineStrong,
                    strokeWidth: 1,
                    dashLength: 4,
                    gapLength: 4,
                  ),
                  child: const SizedBox(width: double.infinity, height: 1),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _NextStop(
                      stop: next,
                      focus: focus,
                      onPressed: () => onSelect(next),
                    ),
                  ),
                  if (next.place.appointment != null)
                    IconButton(
                      key: const ValueKey('day-next-departure'),
                      tooltip: l.leaveTitle,
                      icon: Icon(
                        CupertinoIcons.timer,
                        size: 21,
                        color: colors.coralText,
                      ),
                      onPressed: () => showDepartureSheet(
                        context,
                        stops: [for (final stop in stops) stop.place],
                        target: focus.nextIndex!,
                        from: focus.index,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NextStop extends StatelessWidget {
  const _NextStop({
    required this.stop,
    required this.focus,
    required this.onPressed,
  });
  final PlaceView stop;
  final DayFocus focus;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l.mapNextStop,
          style: AppTextStyles.caption.copyWith(color: colors.inkMuted),
        ),
        const SizedBox(width: AppSpacing.s),
        _StopTime(stop),
      ],
    );
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          stop.displayTitle(l.placeLabel),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.subStrong.copyWith(color: colors.ink),
        ),
        if (focus.untimedBetween > 0 || focus.outOfOrder)
          Text(
            [
              if (focus.outOfOrder) l.scheduleCheckOrder,
              if (focus.untimedBetween > 0)
                l.mapUntimedBetween(focus.untimedBetween),
            ].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.micro.copyWith(
              color: focus.outOfOrder ? colors.danger : colors.inkSub,
            ),
          ),
      ],
    );
    return InkWell(
      key: const ValueKey('day-stop-next'),
      onTap: onPressed,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.l,
            vertical: AppSpacing.s,
          ),
          child: Row(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    if (bounds.maxWidth <
                        MediaQuery.textScalerOf(context).scale(12) * 18) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(fit: BoxFit.scaleDown, child: label),
                          name,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        label,
                        const SizedBox(width: AppSpacing.s),
                        Expanded(child: name),
                      ],
                    );
                  },
                ),
              ),
              Icon(
                CupertinoIcons.chevron_right,
                size: 14,
                color: colors.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StopTime extends StatelessWidget {
  const _StopTime(this.stop);
  final PlaceView stop;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final time = stop.place.visitTime;
    final timed = visitMinutes(time) != null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (timed && stop.place.timeLocked) ...[
          Icon(
            CupertinoIcons.lock_fill,
            semanticLabel: l.mapTimeLocked,
            size: 14,
            color: colors.inkSub,
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
        Text(
          timed ? stop.place.displayTime! : l.visitTimeNotSet,
          style: timed
              ? AppTextStyles.monoTime.copyWith(fontSize: 14, color: colors.ink)
              : AppTextStyles.caption.copyWith(color: colors.inkMuted),
        ),
      ],
    );
  }
}

class _StopAction extends StatelessWidget {
  const _StopAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.primary = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final compact = MediaQuery.textScalerOf(context).scale(12) > 16;
    final foreground = primary ? colors.onInk : colors.ink;
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onPressed,
        child: Material(
          color: primary ? colors.ink : colors.ticket,
          borderRadius: BorderRadius.circular(AppRadius.control),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              height: compact ? AppSizes.touchTarget : 54,
              width: compact ? AppSizes.touchTarget : 64,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 21, color: foreground),
                  if (!compact)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: AppTextStyles.micro.copyWith(color: foreground),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
