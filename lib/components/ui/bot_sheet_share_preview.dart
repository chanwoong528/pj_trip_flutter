import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/pill_chip.dart';
import 'package:pj_trip/config/app_config.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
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
    this.appLink,
  });

  final ModelTravel travel;
  final RenamePlace onRenamePlace;
  final Uri? appLink;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final localeName = localeNameOf(context);
    final days = useMemoized(
      () => travel.trips.where((trip) => trip.places.isNotEmpty).toList(),
      [travel],
    );
    final selectedDay = useState<ModelTrip?>(null);
    final selection = useMemoized(
      () => selectedDay.value == null
          ? travel
          : travel.copyWith(trips: [selectedDay.value!]),
      [travel, selectedDay.value],
    );
    final includeMemo = useState(false);
    final includeAppLink = useState(false);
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
    final canSend = days.isNotEmpty;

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
    final itinerary = buildItineraryText(
      travel: lastNameEdit == null
          ? selection
          : selection.copyWith(modifiedAt: lastNameEdit),
      dayLabel: l10n.dayLabel,
      placeLabel: l10n.placeLabel,
      localeName: localeName,
      modifiedAtLabel: l10n.shareModifiedAt,
      includeMemo: includeMemo.value,
      labelOverrides: typedLabels.value,
    );
    final text = includeAppLink.value && appLink != null
        ? '$itinerary\n\n${l10n.appTitle} $appLink'
        : itinerary;

    void onSelectDay(ModelTrip? day) {
      if (day == selectedDay.value) return;
      FocusScope.of(context).unfocus();
      selectedDay.value = day;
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
      await saveEditedLabels();
      if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return;
      Navigator.pop(context, text);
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
        crossAxisAlignment: CrossAxisAlignment.start,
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
          const SizedBox(height: AppSpacing.m),
          if (canSend)
            _PreviewBox(key: ValueKey(selectedDay.value?.id), text: text)
          else
            Text(
              l10n.shareNothingToSend,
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
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.l),
        child: SizedBox(
          width: double.infinity,
          child: SelectableText(
            text,
            key: const ValueKey('share-preview-text'),
            style: AppTextStyles.subRegular.copyWith(color: colors.ink),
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
  String appShareUrl = AppConfig.appShareUrl,
}) {
  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BotSheetSharePreview(
      travel: travel,
      onRenamePlace: onRenamePlace,
      appLink: parseAppShareLink(appShareUrl),
    ),
  );
}
