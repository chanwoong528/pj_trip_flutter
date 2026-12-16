import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/bot_sheet_meeting.dart';
import 'package:pj_trip/components/ui/itinerary_cards.dart';
import 'package:pj_trip/components/ui/pill_chip.dart';
import 'package:pj_trip/components/ui/schedule_warning.dart';
import 'package:pj_trip/config/app_config.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_day_timing.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:pj_trip/utils/safe_log.dart';
import 'package:pj_trip/utils/serial_task_queue.dart';
import 'package:pj_trip/utils/trip_label.dart';

/// 미리보기 본문이 시트를 넘치지 않게 하는 최대 높이.
const double _previewMaxHeight = 260;

/// 장소의 사용자 이름을 저장한다. 실패하면 예외를 던진다.
typedef RenamePlace = Future<void> Function(int placeId, String userLabel);

/// 공유 직전에 실제로 보낼 본문을 그대로 보여 주는 시트.
///
/// - 전체 일정이나 원하는 하루를 골라 미리보기와 같은 글을 복사하거나 보낸다.
/// - 홈은 전체 일정과 장소 보기, 지도는 보고 있는 하루와 길찾기로 시작한다.
/// - 사용자가 이름을 정하지 않은 장소가 있으면 그 자리에서 이름을 적게 한다(기본값은 검색어).
///   적는 대로 미리보기가 바뀌고, 바꾼 이름은 [onRenamePlace]로 저장한다
///   (입력칸에서 완료를 누르거나 복사·보내기를 할 때).
/// - 메모는 기본으로 빼고, 메모가 있을 때만 "메모 포함" 스위치를 보여 준다.
/// - 앱 링크는 배포 주소를 설정한 빌드에서 보내는 사람이 선택했을 때만 넣는다.
/// - 보낼 장소가 하나도 없으면 보내기를 막고 안내한다.
/// - "보내기"를 누르면 보낼 본문으로 닫히고, 그냥 닫으면 null을 돌려준다.
class BotSheetSharePreview extends HookWidget {
  const BotSheetSharePreview({
    super.key,
    required this.travel,
    required this.onRenamePlace,
    this.onSaveTimes,
    this.onSchedule,
    this.appLink,
    this.initialDayId,
    this.initialPlaceId,
    this.initialDirections = false,
  });

  final ModelTravel travel;
  final RenamePlace onRenamePlace;
  final WriteDayTimes? onSaveTimes;
  final SaveSchedule? onSchedule;
  final Uri? appLink;
  final int? initialDayId;
  final int? initialPlaceId;
  final bool initialDirections;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final localeName = localeNameOf(context);
    // 삭제되었거나 다른 여행의 일차를 요청했을 때 전체 일정으로 넓히지 않는다.
    if (initialDayId != null &&
        !this.travel.trips.any((day) => day.id == initialDayId)) {
      return BotSheetFrame(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.routeStale,
                style: AppTextStyles.body.copyWith(color: colors.ink),
              ),
              const SizedBox(height: AppSpacing.l),
              WeakButton(
                label: l10n.cancel,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      );
    }
    final current = useState(this.travel);
    final travel = current.value;
    final days = useMemoized(
      () => travel.trips
          .where((trip) => trip.places.isNotEmpty || trip.id == initialDayId)
          .toList(),
      [travel],
    );
    final selectedDay = useState<ModelTrip?>(
      days.where((day) => day.id == initialDayId).firstOrNull,
    );
    final selection = useMemoized(
      () => selectedDay.value == null
          ? travel
          : travel.copyWith(trips: [selectedDay.value!]),
      [travel, selectedDay.value],
    );
    final includeMemo = useState(false);
    final includeAppLink = useState(false);
    final includeGuide = useState(false);
    final useDirections = useState(initialDirections || initialDayId != null);
    final compact = useState(false);
    final meetingId = useState(initialPlaceId);
    final canRoute = useMemoized(() => hasShareableDirections(selection), [
      selection,
    ]);
    // 장소 ID → 지금 입력칸에 적힌 이름.
    final typedLabels = useState(<int, String>{});
    final labelEditedAt = useRef(<int, DateTime>{});
    // 장소 ID → 마지막으로 저장한 이름. 같은 이름을 두 번 저장하지 않는다.
    final savedLabels = useRef(<int, String>{});
    final labelWrites = useMemoized(
      () => SerialTaskQueue(logLabel: 'Failed to save a place name from share'),
    );
    final isSending = useState(false);
    final isCopying = useState(false);
    final copiedText = useState<String?>(null);
    final copyFailed = useState(false);
    final isBusy = isSending.value || isCopying.value;
    final unnamedPlaces = useMemoized(() => unnamedPlacesOf(selection), [
      selection,
    ]);
    final hasMemo = hasShareableMemo(selection);
    final canSend = hasShareablePlace(selection);

    final SaveSchedule? schedule = onSchedule == null
        ? null
        : (before, after) async {
            await onSchedule!(before, after);
            if (!context.mounted) return;
            current.value = current.value.copyWith(
              modifiedAt:
                  before.places.indexed.any(
                    (e) =>
                        e.$2.visitTime != after.places[e.$1].visitTime ||
                        e.$2.timeEstimated != after.places[e.$1].timeEstimated,
                  )
                  ? DateTime.now()
                  : null,
              trips: [
                for (final d in current.value.trips)
                  d.id == after.id ? after : d,
              ],
            );
            if (selectedDay.value?.id == after.id) selectedDay.value = after;
          };
    final WriteDayTimes? saveTimes = onSaveTimes == null
        ? null
        : ({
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
            final updated = current.value.withDayTimes(
              tripId,
              changes,
              locks: lockChanges,
              estimates: estimates,
            );
            current.value = updated;
            if (selectedDay.value?.id == tripId) {
              selectedDay.value = updated.trips.firstWhere(
                (day) => day.id == tripId,
              );
            }
          };

    String? editedName(UnnamedSharePlace unnamed) {
      final input = typedLabels.value[unnamed.place.id]?.trim();
      if (input == null) return null;
      return input == unnamed.place.userQuery ? '' : input;
    }

    // 복사·보내기나 메모 스위치를 누른 시각 대신 실제로 이름을 편집한 시각을 쓴다.
    DateTime? lastNameEdit;
    for (final unnamed in unnamedPlaces) {
      final id = unnamed.place.id;
      final edited = labelEditedAt.value[id];
      if (edited == null ||
          ((editedName(unnamed) ?? '').isEmpty &&
              !savedLabels.value.containsKey(id))) {
        continue;
      }
      if (lastNameEdit == null || edited.isAfter(lastNameEdit)) {
        lastNameEdit = edited;
      }
    }
    final choices = shareDirections(
      selection,
      l10n.placeLabel,
      typedLabels.value,
    );
    final focus =
        choices.where((v) => v.id == meetingId.value).firstOrNull ??
        choices.firstOrNull;
    final short = compact.value && focus != null;
    final preview = buildItineraryPreview(
      travel:
          lastNameEdit == null ||
              (selection.modifiedAt?.isAfter(lastNameEdit) ?? false)
          ? selection
          : selection.copyWith(modifiedAt: lastNameEdit),
      dayLabel: l10n.dayLabel,
      placeLabel: l10n.placeLabel,
      localeName: localeName,
      modifiedAtLabel: l10n.shareModifiedAt,
      includeMemo: includeMemo.value,
      useDirections: useDirections.value,
      onlyDirectionsId: short ? focus.id : null,
      labelOverrides: typedLabels.value,
    );
    final text = withCourseInvitation(
      preview.text,
      guide: includeGuide.value ? l10n.courseGuideLine : null,
      appLink: includeAppLink.value ? appLink : null,
      appTitle: l10n.appTitle,
    );

    void onSelectDay(ModelTrip? day) {
      if (day == selectedDay.value) return;
      FocusScope.of(context).unfocus();
      selectedDay.value = day;
      meetingId.value = null;
      // 범위를 넓혔을 때 다른 날의 개인 메모가 함께 전송되지 않게 한다.
      includeMemo.value = false;
      copyFailed.value = false;
    }

    // 완료와 보내기를 연달아 눌러도 마지막으로 편집한 이름을 한 번만 쓴다.
    void saveLabel(UnnamedSharePlace unnamed) {
      final placeId = unnamed.place.id;
      final label = editedName(unnamed);
      if (label == null) return;
      labelWrites.add(() async {
        if (label == (savedLabels.value[placeId] ?? '')) return;
        try {
          await onRenamePlace(placeId, label);
          savedLabels.value[placeId] = label;
        } catch (error) {
          if (context.mounted) {
            showAppSnackBar(context, l10n.errorOccurred, isError: true);
          }
          rethrow;
        }
      });
    }

    Future<void> saveEditedLabels() {
      for (final unnamed in unnamedPlaces) {
        saveLabel(unnamed);
      }
      return labelWrites.idle;
    }

    Future<void> onSend() async {
      if (isSending.value || isCopying.value) return;
      isSending.value = true;
      try {
        await saveEditedLabels();
        if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) {
          return;
        }
        Navigator.pop(context, text);
      } catch (error) {
        logErrorSafely('Failed to prepare itinerary', error);
        if (context.mounted) {
          showAppSnackBar(context, l10n.errorOccurred, isError: true);
        }
      } finally {
        if (context.mounted) isSending.value = false;
      }
    }

    Future<void> onCopy() async {
      if (isSending.value || isCopying.value) return;
      isCopying.value = true;
      copyFailed.value = false;
      try {
        await Clipboard.setData(ClipboardData(text: text));
        if (!context.mounted) return;
        copiedText.value = text;
        await saveEditedLabels();
      } catch (error) {
        logErrorSafely('Failed to copy itinerary', error);
        if (context.mounted) copyFailed.value = true;
      } finally {
        if (context.mounted) isCopying.value = false;
      }
    }

    final isCopied = !copyFailed.value && copiedText.value == text;
    final content = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.l,
        AppSpacing.screen,
        AppSpacing.screen,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.sharePreviewTitle,
            style: AppTextStyles.title.copyWith(color: colors.ink),
          ),
          if (days.length > 1) ...[
            const SizedBox(height: AppSpacing.s),
            _ShareDayPicker(
              days: days,
              selectedDay: selectedDay.value,
              labelOf: (day) => formatTripLabel(
                dayLabel: l10n.dayLabel(day.tripOrder),
                date: travel.dateOfTrip(day.tripOrder),
                localeName: localeName,
              ),
              onSelected: onSelectDay,
            ),
          ],
          if (canSend)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                if (saveTimes != null)
                  TextButton.icon(
                    style: AppButtonStyles.tool(colors),
                    icon: const Icon(CupertinoIcons.clock, size: AppSizes.icon),
                    label: Text(l10n.dayTiming),
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      showDayTiming(
                        context,
                        travel: selection,
                        onSave: saveTimes,
                        onSchedule: schedule,
                        labelOverrides: typedLabels.value,
                      );
                    },
                  ),
                TextButton.icon(
                  style: AppButtonStyles.tool(colors),
                  icon: const Icon(
                    CupertinoIcons.person_2,
                    size: AppSizes.icon,
                  ),
                  label: Text(l10n.meetingAction),
                  onPressed: () {
                    FocusScope.of(context).unfocus();
                    showMeetingNotice(
                      context,
                      travel: selection,
                      placeId:
                          selection.trips.any(
                            (d) => d.places.any((p) => p.id == initialPlaceId),
                          )
                          ? initialPlaceId
                          : null,
                      onSaveTimes: saveTimes,
                      onSchedule: schedule,
                      labelOverrides: typedLabels.value,
                    );
                  },
                ),
                TextButton.icon(
                  style: AppButtonStyles.tool(colors),
                  icon: const Icon(CupertinoIcons.photo, size: AppSizes.icon),
                  label: Text(l10n.itineraryCards),
                  onPressed: () {
                    FocusScope.of(context).unfocus();
                    showItineraryCards(
                      context,
                      preferredId: short ? focus.id : null,
                      travel: selection,
                      labelOverrides: typedLabels.value,
                    );
                  },
                ),
              ],
            ),
          const SizedBox(height: AppSpacing.s),
          ScheduleWarning(travel: selection),
          if (preview.missingLinks.isNotEmpty) ...[
            _MissingLinks(
              key: ValueKey('missing-links-${selectedDay.value?.id}'),
              places: preview.missingLinks,
            ),
            const SizedBox(height: AppSpacing.s),
          ],
          if (canRoute) ...[
            _LinkPicker(
              mode: short
                  ? 2
                  : useDirections.value
                  ? 1
                  : 0,
              onChanged: (value) {
                FocusScope.of(context).unfocus();
                compact.value = value == 2;
                useDirections.value = value != 0;
                if (value == 2) {
                  includeMemo.value = false;
                  includeGuide.value = false;
                  includeAppLink.value = false;
                }
                copyFailed.value = false;
              },
            ),
            const SizedBox(height: AppSpacing.s),
          ],
          if (short) ...[
            DropdownButtonFormField<int>(
              key: ValueKey(
                'short-direction-${selectedDay.value?.id}-${focus.id}',
              ),
              initialValue: focus.id,
              decoration: InputDecoration(labelText: l10n.shareOnlyDirection),
              isExpanded: true,
              items: [
                for (final item in choices)
                  DropdownMenuItem(
                    value: item.id,
                    child: Text(
                      '${l10n.dayLabel(item.day)} · ${item.number}. ${item.label}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) {
                meetingId.value = v;
                copyFailed.value = false;
              },
            ),
            const SizedBox(height: AppSpacing.s),
          ],
          if (canSend)
            _PreviewBox(key: ValueKey(selectedDay.value?.id), text: text)
          else
            Text(
              hasShareablePlace(travel)
                  ? l10n.shareCurrentEmpty
                  : l10n.shareNothingToSend,
              key: const ValueKey('share-nothing-to-send'),
              style: AppTextStyles.body.copyWith(color: colors.inkSub),
            ),
          if (hasMemo) ...[
            const SizedBox(height: AppSpacing.m),
            _ShareSwitch(
              title: l10n.shareIncludeMemo,
              subtitle: l10n.shareIncludeMemoHelper,
              value: includeMemo.value,
              onChanged: (value) => includeMemo.value = value,
            ),
          ],
          if (canSend && appLink != null) ...[
            const SizedBox(height: AppSpacing.s),
            _ShareSwitch(
              title: l10n.shareIncludeAppLink,
              subtitle: appLink!.host,
              value: includeAppLink.value,
              onChanged: (value) => includeAppLink.value = value,
            ),
          ],
          if (unnamedPlaces.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            _UnnamedPlaceFields(
              unnamedPlaces: unnamedPlaces,
              typedLabels: typedLabels.value,
              onChanged: (placeId, label) {
                labelEditedAt.value[placeId] = DateTime.now();
                typedLabels.value = {...typedLabels.value, placeId: label};
              },
              onSubmitted: saveLabel,
            ),
          ],
          if (canSend) ...[
            const SizedBox(height: AppSpacing.s),
            _ShareSwitch(
              title: l10n.courseIncludeGuide,
              subtitle: l10n.courseIncludeDetail,
              value: includeGuide.value,
              onChanged: (v) => includeGuide.value = v,
            ),
          ],
        ],
      ),
    );

    return BotSheetFrame(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: AbsorbPointer(absorbing: isBusy, child: content),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.s,
              AppSpacing.screen,
              AppSpacing.m,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (copyFailed.value)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.shareCopyFailed,
                      style: AppTextStyles.caption.copyWith(
                        color: colors.danger,
                      ),
                    ),
                  ),
                Row(
                  children: [
                    if (canSend) ...[
                      Expanded(
                        child: Semantics(
                          liveRegion: true,
                          child: WeakButton(
                            onPressed: isBusy ? null : onCopy,
                            isLoading: isCopying.value,
                            icon: isCopied
                                ? CupertinoIcons.checkmark
                                : CupertinoIcons.doc_on_doc,
                            label: isCopied ? l10n.shareCopied : l10n.shareCopy,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s),
                    ],
                    Expanded(
                      child: PrimaryButton(
                        onPressed: canSend && !isBusy ? onSend : null,
                        isLoading: isSending.value,
                        icon: CupertinoIcons.share,
                        label: l10n.shareSend,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 빠진 링크를 알려 주되, 연결되지 않은 장소도 원래 순서대로 보낼 수 있다.
class _MissingLinks extends HookWidget {
  const _MissingLinks({super.key, required this.places});

  final List<MissingShareLink> places;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final expanded = useState(false);
    return Material(
      color: colors.coralWeak,
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            expanded: expanded.value,
            child: TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(0, AppSizes.touchTarget),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.m,
                  vertical: AppSpacing.s,
                ),
                foregroundColor: colors.ink,
              ),
              onPressed: () {
                FocusScope.of(context).unfocus();
                expanded.value = !expanded.value;
              },
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.map_pin_slash,
                    color: colors.coral,
                    size: 18,
                  ),
                  const SizedBox(width: AppSpacing.s),
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: AppSpacing.s,
                      runSpacing: AppSpacing.xs,
                      children: [
                        Text(
                          l.shareMissingLinks(places.length),
                          style: AppTextStyles.subStrong,
                        ),
                        Text(
                          expanded.value ? l.scheduleLess : l.shareMissingShow,
                          style: AppTextStyles.sub.copyWith(
                            color: colors.inkSub,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    expanded.value
                        ? CupertinoIcons.chevron_up
                        : CupertinoIcons.chevron_down,
                    size: 14,
                  ),
                ],
              ),
            ),
          ),
          if (expanded.value)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.m,
                0,
                AppSpacing.m,
                AppSpacing.m,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.shareMissingHint,
                    style: AppTextStyles.caption.copyWith(color: colors.inkSub),
                  ),
                  const SizedBox(height: AppSpacing.s),
                  for (final place in places)
                    Text(
                      l.shareUnnamedPlaceField(
                        l.dayLabel(place.day),
                        '${place.number}. ${place.label}',
                      ),
                      style: AppTextStyles.sub.copyWith(color: colors.ink),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LinkPicker extends StatelessWidget {
  const _LinkPicker({required this.mode, required this.onChanged});

  final int mode;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    Widget segment(int directions, String label) => Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s,
        vertical: AppSpacing.s,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          style: AppTextStyles.subStrong.copyWith(
            color: mode == directions ? colors.ink : colors.inkSub,
          ),
        ),
      ),
    );

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.s,
      runSpacing: AppSpacing.xs,
      children: [
        Text(
          l10n.shareMapLinks,
          style: AppTextStyles.sub.copyWith(color: colors.inkSub),
        ),
        CupertinoSlidingSegmentedControl<int>(
          groupValue: mode,
          backgroundColor: colors.bgDeep,
          thumbColor: colors.ticket,
          children: {
            0: segment(0, l10n.sharePlaceView),
            1: segment(1, l10n.directions),
            2: segment(2, l10n.shareCompact),
          },
          onValueChanged: (value) {
            if (value != null && value != mode) onChanged(value);
          },
        ),
      ],
    );
  }
}

class _ShareDayPicker extends StatelessWidget {
  const _ShareDayPicker({
    required this.days,
    required this.selectedDay,
    required this.labelOf,
    required this.onSelected,
  });

  final List<ModelTrip> days;
  final ModelTrip? selectedDay;
  final String Function(ModelTrip) labelOf;
  final ValueChanged<ModelTrip?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          PillChip(
            label: AppLocalizations.of(context).shareAllDays,
            isSelected: selectedDay == null,
            onSelected: () => onSelected(null),
          ),
          for (final day in days) ...[
            const SizedBox(width: AppSpacing.s),
            PillChip(
              label: labelOf(day),
              isSelected: day == selectedDay,
              onSelected: () => onSelected(day),
            ),
          ],
        ],
      ),
    );
  }
}

/// "이름을 정하지 않은 장소 N곳" 안내와 장소마다 이름 입력칸.
class _UnnamedPlaceFields extends StatelessWidget {
  const _UnnamedPlaceFields({
    required this.unnamedPlaces,
    required this.typedLabels,
    required this.onChanged,
    required this.onSubmitted,
  });

  final List<UnnamedSharePlace> unnamedPlaces;
  final Map<int, String> typedLabels;
  final void Function(int placeId, String label) onChanged;
  final ValueChanged<UnnamedSharePlace> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.shareUnnamedPlaces(unnamedPlaces.length),
          style: AppTextStyles.headline.copyWith(color: colors.ink),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.shareUnnamedPlacesHelper,
          style: AppTextStyles.caption.copyWith(color: colors.inkSub),
        ),
        for (final (index, unnamed) in unnamedPlaces.indexed) ...[
          const SizedBox(height: AppSpacing.m),
          _PlaceNameField(
            key: ValueKey(unnamed.place.id),
            unnamed: unnamed,
            initialText:
                typedLabels[unnamed.place.id] ?? unnamed.place.userQuery ?? '',
            textInputAction: index == unnamedPlaces.length - 1
                ? TextInputAction.done
                : TextInputAction.next,
            onChanged: (label) => onChanged(unnamed.place.id, label),
            onSubmitted: () => onSubmitted(unnamed),
          ),
        ],
      ],
    );
  }
}

/// 장소 하나의 이름 입력칸. 위에 "1일차 · 장소 2"를 붙이고, 검색어를 기본값으로 채운다.
class _PlaceNameField extends HookWidget {
  const _PlaceNameField({
    super.key,
    required this.unnamed,
    required this.initialText,
    required this.textInputAction,
    required this.onChanged,
    required this.onSubmitted,
  });

  final UnnamedSharePlace unnamed;
  final String initialText;
  final TextInputAction textInputAction;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final controller = useTextEditingController(text: initialText);
    final fieldLabel = l10n.shareUnnamedPlaceField(
      l10n.dayLabel(unnamed.tripOrder),
      l10n.placeLabel(unnamed.order),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Text(
            fieldLabel,
            style: AppTextStyles.fieldLabel.copyWith(color: colors.inkSub),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          label: fieldLabel,
          textField: true,
          child: TextField(
            key: ValueKey('share-place-name-${unnamed.place.id}'),
            controller: controller,
            textInputAction: textInputAction,
            onChanged: onChanged,
            onSubmitted: (_) => onSubmitted(),
            style: AppTextStyles.body.copyWith(color: colors.ink, fontSize: 16),
            decoration: InputDecoration(
              filled: true,
              hintText: l10n.placeLabel(unnamed.order),
              hintStyle: AppTextStyles.body.copyWith(
                color: colors.inkMuted,
                fontSize: 16,
              ),
              constraints: const BoxConstraints(
                minHeight: AppSizes.touchTarget,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PreviewBox extends StatelessWidget {
  const _PreviewBox({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Container(
      constraints: const BoxConstraints(maxHeight: _previewMaxHeight),
      decoration: BoxDecoration(
        color: colors.ticket,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: colors.line),
        boxShadow: AppShadows.subtle,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.l),
        child: SizedBox(
          width: double.infinity,
          child: SelectableText(
            text,
            key: const ValueKey('share-preview-text'),
            style: AppTextStyles.subRegular.copyWith(
              color: colors.ink,
              height: 1.52,
            ),
          ),
        ),
      ),
    );
  }
}

class _ShareSwitch extends StatelessWidget {
  const _ShareSwitch({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      value: value,
      onChanged: onChanged,
      activeTrackColor: colors.coral,
      title: Text(title, style: AppTextStyles.body.copyWith(color: colors.ink)),
      subtitle: Text(
        subtitle,
        style: AppTextStyles.caption.copyWith(color: colors.inkSub),
      ),
    );
  }
}

/// 미리보기 시트를 띄우고, 사용자가 "보내기"를 누르면 보낼 본문을 돌려준다.
Future<String?> showSharePreview(
  BuildContext context, {
  required ModelTravel travel,
  required RenamePlace onRenamePlace,
  WriteDayTimes? onSaveTimes,
  SaveSchedule? onSchedule,
  String appShareUrl = AppConfig.appShareUrl,
  int? initialDayId,
  int? initialPlaceId,
  bool initialDirections = false,
}) {
  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BotSheetSharePreview(
      travel: travel,
      onRenamePlace: onRenamePlace,
      onSaveTimes: onSaveTimes,
      onSchedule: onSchedule,
      appLink: parseAppShareLink(appShareUrl),
      initialDayId: initialDayId,
      initialPlaceId: initialPlaceId,
      initialDirections: initialDirections,
    ),
  );
}
