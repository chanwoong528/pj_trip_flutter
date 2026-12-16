import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/day_plan.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/trip_pace.dart';
import 'package:pj_trip/domain/visit_time.dart';
import 'package:pj_trip/domain/route_schedule.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_day_timing.dart';
import 'package:pj_trip/screens/screen_trip_pace.dart';

/// 현재 시각과 지연량은 기기에 쓰지 않는다. 사용자가 확인한 남은 예상 시각과
/// 계산 조건만 저장한다. 전체 일차 기준으로 방문·예약·순서의 변경을 검사한다.
Future<bool> reviewDelay(
  BuildContext context, {
  required ModelTravel travel,
  required ModelTrip day,
  required Map<int, GeoPoint> points,
  required SaveSchedule save,
  required SavePaceMove move,
}) async {
  final l = AppLocalizations.of(context);
  final pending = day.places.where((p) => !p.visited).toList();
  if (pending.isEmpty) return false;
  final labels = {
    for (final (i, p) in day.places.indexed)
      p.id: p.userGivenName ?? l.placeLabel(i + 1),
  };
  final start = pending.first;
  final now = DateTime.now();
  final planned = visitMinutes(start.visitTime);
  final today = travel.dayIndexOn(now) == day.tripOrder - 1;
  final position = day.places.indexOf(start);
  final forecast = planned == null && !today && position > 0
      ? RouteSchedule.saved(
              day.places,
              [for (final p in day.places) p.pin ?? points[p.id]],
              settings: day.plan,
              weekday: travel.dateOfTrip(day.tripOrder)?.weekday,
            )
            .evaluate(List.generate(day.places.length, (i) => i))
            .stops[position]
            .start
      : null;
  final base =
      planned ??
      (today
          ? now.hour * 60 + now.minute
          : forecast != null && forecast < 1440
          ? forecast
          : day.plan.first ?? 540);
  final arrival = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => BotSheetFrame(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.delayTitle, style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.s),
            Text(
              l.delayBase(labels[start.id]!, visitClock(base)),
              style: AppTextStyles.headline.copyWith(
                color: AppColors.of(ctx).coralText,
              ),
            ),
            const SizedBox(height: AppSpacing.s),
            Text(l.delayHelp, style: AppTextStyles.subRegular),
            if (planned == null)
              Text(
                forecast == base ? l.delayEstimate : l.delayNoTime,
                style: AppTextStyles.caption,
              ),
            const SizedBox(height: AppSpacing.l),
            Wrap(
              spacing: AppSpacing.s,
              runSpacing: AppSpacing.s,
              children: [
                for (final minutes in [10, 20, 30, 60])
                  ActionChip(
                    key: ValueKey('delay-$minutes'),
                    label: Text(
                      '+${l.paceMin(minutes)}  ·  ${visitClock(base + minutes)}',
                    ),
                    onPressed: base + minutes >= 1440
                        ? null
                        : () => Navigator.pop(ctx, base + minutes),
                  ),
              ],
            ),
            if (base + 60 >= 1440)
              Text(l.paceMidnight, style: AppTextStyles.caption),
            const SizedBox(height: AppSpacing.s),
            TextButton.icon(
              key: const ValueKey('delay-time'),
              onPressed: () async {
                final time = await showTimePicker(
                  context: ctx,
                  initialTime: TimeOfDay(hour: base ~/ 60, minute: base % 60),
                );
                if (time != null && ctx.mounted) {
                  Navigator.pop(ctx, time.hour * 60 + time.minute);
                }
              },
              icon: const Icon(CupertinoIcons.clock),
              label: Text(l.delayChoose),
            ),
          ],
        ),
      ),
    ),
  );
  if (!context.mounted || arrival == null) return false;
  final tomorrow = travel.trips
      .where((t) => t.tripOrder == day.tripOrder + 1)
      .firstOrNull;
  DayPlan inputs = day.plan;
  PaceMove? moved;
  final changes = await Navigator.push<Map<int, String>>(
    context,
    MaterialPageRoute(
      builder: (_) => ScreenTripPace(
        trip: day.copyWith(places: pending),
        wholeDay: day,
        domestic: travel.isInKorea,
        values: {for (final p in pending) p.id: p.visitTime},
        locked: {
          for (final p in pending)
            if (p.timeLocked) p.id,
        },
        estimates: {
          for (final p in pending)
            if (p.timeEstimated) p.id,
        },
        labels: labels,
        points: points,
        arrival: arrival,
        weekday: travel.dateOfTrip(day.tripOrder)?.weekday,
        onPlan: (value, _) => inputs = value,
        nextDay: tomorrow,
        onMove: (proposal) async {
          await move(proposal, undo: false);
          moved = proposal;
        },
      ),
    ),
  );
  if (!context.mounted) return false;

  void notify(String message, Future<void> Function() undo) {
    showAppSnackBar(
      context,
      message,
      replaceCurrent: true,
      action: SnackBarAction(
        label: l.paceMoveUndo,
        onPressed: () async {
          if (!context.mounted) return;
          try {
            await undo();
            if (context.mounted) showAppSnackBar(context, l.timingRestored);
          } catch (e) {
            if (context.mounted) {
              showAppSnackBar(context, l.timingStale, isError: true);
            }
          }
        },
      ),
    );
  }

  if (moved case final proposal?) {
    notify(
      l.paceMoved(l.dayLabel(proposal.next.tripOrder)),
      () => move(proposal, undo: true),
    );
    return true;
  }
  if (changes == null) return false;
  final updated = day.copyWith(
    plan: inputs,
    places: [
      for (final p in day.places)
        if (!p.visited &&
            p.appointment == null &&
            !p.timeLocked &&
            changes.containsKey(p.id))
          p.withVisitTime(changes[p.id], estimated: true)
        else
          p,
    ],
  );
  if (updated.sameRoute(day)) {
    showAppSnackBar(context, l.delayNoChange);
    return false;
  }
  final ok = await showModalBottomSheet<bool>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => BotSheetFrame(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.delayPreview, style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.s),
            Text(l.delayKeep, style: AppTextStyles.subRegular),
            if (start.appointment != null &&
                planned != null &&
                arrival > planned)
              Text(
                l.delayFirstLate(arrival - planned),
                style: AppTextStyles.subStrong.copyWith(
                  color: AppColors.of(ctx).danger,
                ),
              ),
            for (final (i, p) in updated.places.indexed)
              if (!p.visited)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(labels[p.id]!),
                  subtitle: Text(
                    p.appointment != null
                        ? '${p.appointment} · ${l.paceFixed}'
                        : '${day.places[i].displayTime ?? '—'} → ${p.displayTime ?? '—'}',
                  ),
                  trailing: Icon(
                    p.appointment != null
                        ? CupertinoIcons.lock_fill
                        : CupertinoIcons.time,
                    size: 19,
                  ),
                ),
            if (inputs != day.plan)
              Text(l.paceSettingsPending, style: AppTextStyles.subRegular),
            const SizedBox(height: AppSpacing.m),
            PrimaryButton(
              key: const ValueKey('delay-save'),
              label: l.delaySave,
              onPressed: () => Navigator.pop(ctx, true),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.cancel),
            ),
          ],
        ),
      ),
    ),
  );
  if (!context.mounted || ok != true) return false;
  try {
    await save(day, updated);
    if (context.mounted) notify(l.delaySaved, () => save(updated, day));
    return true;
  } catch (error) {
    if (context.mounted) {
      showAppSnackBar(
        context,
        error is StaleDayTimes ? l.timingStale : l.errorOccurred,
        isError: true,
      );
    }
    return false;
  }
}
