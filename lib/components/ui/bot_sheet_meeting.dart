import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/pill_chip.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/domain/visit_time.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_day_timing.dart';
import 'package:pj_trip/services/meeting_notice.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:pj_trip/utils/safe_log.dart';
import 'package:pj_trip/utils/trip_label.dart';

/// 마커에서 직접 열거나 현재 공유 범위 안에서 한 곳을 고른다.
/// 공지는 일회성이다. 사용자가 시간표를 따로 열고 저장할 때만 시각을 갱신한다.
Future<void> showMeetingNotice(
  BuildContext context, {
  required ModelTravel travel,
  int? placeId,
  WriteDayTimes? onSaveTimes,
  SaveSchedule? onSchedule,
  Map<int, String> labelOverrides = const {},
}) async {
  final stops = meetingStops(
    travel,
  ).where((s) => placeId == null || s.place.id == placeId).toList();
  if (stops.isEmpty) return;
  String labelOf(MeetingStop stop) {
    final typed = labelOverrides[stop.place.id]?.trim();
    return typed == null || typed.isEmpty
        ? stop.place.userGivenName ?? ''
        : typed;
  }

  final stop = stops.length == 1
      ? stops.single
      : await showModalBottomSheet<MeetingStop>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          builder: (context) {
            final l10n = AppLocalizations.of(context);
            final colors = AppColors.of(context);
            return BotSheetFrame(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.l),
                itemCount: stops.length + 1,
                itemBuilder: (context, i) {
                  if (i == 0) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screen,
                        0,
                        AppSpacing.screen,
                        AppSpacing.s,
                      ),
                      child: Text(
                        l10n.meetingChoose,
                        style: AppTextStyles.title.copyWith(color: colors.ink),
                      ),
                    );
                  }
                  final stop = stops[i - 1];
                  final name = labelOf(stop).trim();
                  return ListTile(
                    key: ValueKey('meeting-stop-${stop.place.id}'),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screen,
                    ),
                    title: Text(
                      name.isEmpty ? l10n.placeLabel(stop.number) : name,
                      style: AppTextStyles.rowTitle.copyWith(color: colors.ink),
                    ),
                    subtitle: Text(
                      [
                        formatTripLabel(
                          dayLabel: l10n.dayLabel(stop.day),
                          date: stop.date,
                          localeName: l10n.localeName,
                        ),
                        if (name.isNotEmpty) l10n.placeLabel(stop.number),
                        if (visitMinutes(stop.place.visitTime) != null)
                          stop.place.visitTime!
                        else
                          l10n.visitTimeNotSet,
                      ].join(' · '),
                      style: AppTextStyles.caption.copyWith(
                        color: colors.inkSub,
                      ),
                    ),
                    trailing: const Icon(
                      CupertinoIcons.chevron_right,
                      size: AppSizes.icon,
                    ),
                    onTap: () => Navigator.pop(context, stop),
                  );
                },
              ),
            );
          },
        );
  if (stop == null || !context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _MeetingSheet(
      stop: stop,
      initialName: labelOf(stop),
      travel: travel,
      onSaveTimes: onSaveTimes,
      onSchedule: onSchedule,
      labelOverrides: labelOverrides,
    ),
  );
}

class _MeetingSheet extends HookWidget {
  const _MeetingSheet({
    required this.stop,
    required this.initialName,
    required this.travel,
    required this.onSaveTimes,
    required this.onSchedule,
    required this.labelOverrides,
  });
  final MeetingStop stop;
  final String initialName;
  final ModelTravel travel;
  final WriteDayTimes? onSaveTimes;
  final SaveSchedule? onSchedule;
  final Map<int, String> labelOverrides;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final name = useTextEditingController(text: initialName);
    final note = useTextEditingController();
    useListenable(name);
    useListenable(note);
    final original = visitMinutes(stop.place.visitTime);
    final latest = useState(travel);
    final savedMinutes = useState(original);
    final base = useState(original);
    final delay = useState(0);
    final minutes = base.value == null ? null : base.value! + delay.value;
    final nextDay = minutes != null && minutes >= Duration.minutesPerDay;
    final canApply =
        onSaveTimes != null &&
        !nextDay &&
        minutes != null &&
        minutes != savedMinutes.value;
    final busy = useState(false);
    final copied = useState<String?>(null);
    final error = useState<String?>(null);
    final notice = buildMeetingNotice(
      l10n: l,
      stop: stop,
      name: name.text,
      minutes: minutes,
      message: note.text,
    );
    final isCopied = copied.value == notice.text;
    final enabled =
        !busy.value && (notice.hasLink || name.text.trim().isNotEmpty);

    Future<void> pickTime() async {
      FocusScope.of(context).unfocus();
      final time = await showTimePicker(
        context: context,
        initialTime: minutes == null
            ? TimeOfDay.now()
            : TimeOfDay(hour: minutes ~/ 60 % 24, minute: minutes % 60),
      );
      if (time == null || !context.mounted) return;
      base.value =
          time.hour * 60 + time.minute + (nextDay ? Duration.minutesPerDay : 0);
      delay.value = 0;
    }

    Future<void> applyTime() async {
      if (!canApply || busy.value) return;
      FocusScope.of(context).unfocus();
      await showDayTiming(
        context,
        travel: latest.value,
        tripId: stop.place.tripId,
        startId: stop.place.id,
        proposedTime: visitClock(minutes),
        labelOverrides: labelOverrides,
        onSchedule: onSchedule == null
            ? null
            : (before, after) async {
                await onSchedule!(before, after);
                if (!context.mounted) return;
                latest.value = latest.value.copyWith(
                  trips: [
                    for (final d in latest.value.trips)
                      d.id == after.id ? after : d,
                  ],
                );
                final i = after.places.indexWhere((p) => p.id == stop.place.id);
                if (i < 0 ||
                    before.places[i].visitTime == after.places[i].visitTime) {
                  return;
                }
                savedMinutes.value = visitMinutes(after.places[i].visitTime);
                base.value = savedMinutes.value;
                delay.value = 0;
              },
        onSave:
            ({
              required travelId,
              required tripId,
              required expected,
              required changes,
              required expectedLocks,
              required lockChanges,
              required expectedEstimates,
              required estimates,
            }) async {
              await onSaveTimes!(
                travelId: travelId,
                tripId: tripId,
                expected: expected,
                changes: changes,
                expectedLocks: expectedLocks,
                lockChanges: lockChanges,
                expectedEstimates: expectedEstimates,
                estimates: estimates,
              );
              if (!context.mounted) return;
              latest.value = latest.value.withDayTimes(
                tripId,
                changes,
                locks: lockChanges,
                estimates: estimates,
              );
              // 다른 장소나 고정 설정만 바꿨다면 이 공지의 시각 초안을 유지한다.
              if (!changes.containsKey(stop.place.id)) return;
              savedMinutes.value = visitMinutes(changes[stop.place.id]);
              base.value = savedMinutes.value;
              delay.value = 0;
            },
      );
    }

    Future<void> deliver({required bool copy}) async {
      if (!enabled || busy.value) return;
      FocusScope.of(context).unfocus();
      busy.value = true;
      error.value = null;
      try {
        if (copy) {
          await Clipboard.setData(ClipboardData(text: notice.text));
          if (context.mounted) copied.value = notice.text;
        } else {
          await shareText(
            notice.text,
            subject: notice.title,
            sharePositionOrigin: globalRectOf(context),
          );
        }
      } catch (e) {
        logErrorSafely('Meeting notice action failed', e);
        if (context.mounted) {
          error.value = copy ? l.shareCopyFailed : l.meetingShareFailed;
        }
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    return BotSheetFrame(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.s,
                AppSpacing.screen,
                AppSpacing.m,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.meetingAction,
                          style: AppTextStyles.cityTitle.copyWith(
                            color: colors.ink,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).closeButtonLabel,
                        icon: const Icon(CupertinoIcons.xmark),
                        onPressed: busy.value
                            ? null
                            : () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  Text(
                    onSaveTimes == null
                        ? l.meetingOnly
                        : nextDay
                        ? l.timingNextDay
                        : canApply
                        ? l.timingDraft
                        : l.timingDraftHint,
                    style: AppTextStyles.caption.copyWith(color: colors.inkSub),
                  ),
                  const SizedBox(height: AppSpacing.l),
                  TicketCodeLabel(
                    [
                      l.meetingTime,
                      l.dayLabel(stop.day),
                      if (nextDay) l.meetingNextDay,
                    ].join(' · '),
                  ),
                  Wrap(
                    spacing: AppSpacing.s,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TextButton.icon(
                        key: const ValueKey('meeting-time'),
                        onPressed: busy.value ? null : pickTime,
                        icon: const Icon(
                          CupertinoIcons.pencil,
                          size: AppSizes.icon,
                        ),
                        label: Text(
                          minutes == null
                              ? l.meetingSetTime
                              : visitClock(minutes),
                          style:
                              (minutes == null
                                      ? AppTextStyles.rowTitle
                                      : AppTextStyles.monoCode)
                                  .copyWith(color: colors.ink),
                        ),
                      ),
                      if (base.value != null)
                        for (final value in [10, 30])
                          // 공지에서 고를 수 있는 날짜는 해당 일차 또는 그 다음 날이다.
                          if (base.value! + value < Duration.minutesPerDay * 2)
                            PillChip(
                              label: l.meetingAdjust(value),
                              isSelected: delay.value == value,
                              onSelected: busy.value
                                  ? null
                                  : () => delay.value = delay.value == value
                                        ? 0
                                        : value,
                            ),
                      if (base.value != savedMinutes.value || delay.value != 0)
                        IconButton(
                          tooltip: savedMinutes.value == null
                              ? l.clearTime
                              : l.meetingReset,
                          onPressed: busy.value
                              ? null
                              : () {
                                  base.value = savedMinutes.value;
                                  delay.value = 0;
                                },
                          icon: Icon(
                            savedMinutes.value == null
                                ? CupertinoIcons.xmark_circle
                                : CupertinoIcons.arrow_counterclockwise,
                            color: colors.inkSub,
                            size: AppSizes.icon,
                          ),
                        ),
                    ],
                  ),
                  if (canApply)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: busy.value ? null : applyTime,
                        icon: const Icon(CupertinoIcons.calendar),
                        label: Text(l.timingOpen),
                      ),
                    )
                  else if (savedMinutes.value != original &&
                      minutes == savedMinutes.value)
                    Text(
                      l.timingSavedTime,
                      style: AppTextStyles.subStrong.copyWith(
                        color: colors.ink,
                      ),
                    ),
                  const SizedBox(height: AppSpacing.s),
                  FieldLabel(
                    label: l.meetingPlace,
                    child: TextField(
                      key: const ValueKey('meeting-name'),
                      controller: name,
                      enabled: !busy.value,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        hintText: l.meetingNameHint,
                        filled: true,
                      ),
                    ),
                  ),
                  if (!notice.hasLink ||
                      name.text.trim() != (stop.place.userGivenName ?? ''))
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Text(
                        notice.hasLink
                            ? l.meetingLinkUnchanged
                            : l.meetingNoLink,
                        style: AppTextStyles.caption.copyWith(
                          color: colors.inkSub,
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.m),
                  FieldLabel(
                    label: l.meetingNote,
                    child: TextField(
                      key: const ValueKey('meeting-note'),
                      controller: note,
                      enabled: !busy.value,
                      minLines: 1,
                      maxLines: 3,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        hintText: l.meetingNoteHint,
                        filled: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.l),
                  TicketCodeLabel(l.sharePreviewTitle),
                  const SizedBox(height: AppSpacing.s),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.l),
                    decoration: BoxDecoration(
                      color: colors.ticket,
                      border: Border.all(color: colors.line),
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: SelectableText(
                      notice.text,
                      key: const ValueKey('meeting-preview'),
                      style: AppTextStyles.subRegular.copyWith(
                        color: colors.ink,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (error.value != null)
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screen,
                ),
                child: Text(
                  error.value!,
                  style: AppTextStyles.caption.copyWith(color: colors.danger),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.s,
              AppSpacing.screen,
              AppSpacing.m,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: WeakButton(
                      icon: isCopied
                          ? CupertinoIcons.checkmark
                          : CupertinoIcons.doc_on_doc,
                      label: isCopied ? l.shareCopied : l.shareCopy,
                      onPressed: enabled ? () => deliver(copy: true) : null,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s),
                Expanded(
                  child: PrimaryButton(
                    label: l.shareSend,
                    icon: CupertinoIcons.share,
                    onPressed: enabled ? () => deliver(copy: false) : null,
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
