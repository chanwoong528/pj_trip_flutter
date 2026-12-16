import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/dialog_edit_travel.dart';
import 'package:pj_trip/components/ui/google_attribution.dart';
import 'package:pj_trip/components/ui/place_category_badge.dart';
import 'package:pj_trip/components/ui/place_status_chip.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/place_category.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/trip_label.dart';
import 'package:pj_trip/utils/safe_log.dart';

const int _memoMaxLines = 3;
const int _memoMaxLength = 500;
const int _labelMaxLength = 50;

/// 장소 상세 시트에서 사용자가 저장한 내용.
class PlaceDetailEdit {
  const PlaceDetailEdit({
    required this.userLabel,
    required this.memo,
    required this.visitTime,
    required this.tripId,
  });

  /// 사용자가 쓴 이름. 비어 있으면 null.
  final String? userLabel;
  final String memo;

  /// "HH:mm" 또는 미정이면 null.
  final String? visitTime;

  /// 장소가 속할 일차. 원래와 다르면 일차 이동을 뜻한다.
  final int tripId;
}

const double _dismissDragVelocity = 300;

/// 내용이 길어 스크롤될 때, 맨 위에서 이만큼 더 끌어내리면 닫기로 본다.
const double _pullDownDismissDistance = 60;

enum _DetailMenuAction { delete }

/// 저장된 장소의 이름·메모·방문 시간·일차를 고치고, 길찾기·지도 보기·삭제·다시 연결을 하는 시트.
///
/// - 상호·주소는 방금 다시 찾은 값([PlaceView.liveTitle], [PlaceView.liveAddress])만 보여 준다.
/// - 주 행동은 길찾기(연결 안 된 장소는 "다시 검색해 연결")이고, 지도 앱에서 열기는 보조다.
/// - '저장'은 바뀐 것이 있을 때만 켜지고, [onSubmit]이 성공해야 닫힌다.
///   실패하면 입력과 고른 일차를 그대로 두고 오류를 알린다.
/// - 바뀐 것이 있는데 닫으려 하면(뒤로, 바깥 탭, 아래로 밀기) '계속 편집 / 변경 버리기'를 묻는다.
///   밀어서 닫기도 묻게 하려면 이 시트를 `enableDrag: false`로 열어야 한다(시트가 직접 처리한다).
/// - 분류는 고르는 즉시 [onSaveCategory]로 저장한다('저장' 버튼과 따로).
/// - 삭제는 ⋯ 메뉴에서만, 확인을 받은 뒤 한다.
/// - 저장·삭제 중에는 닫기·편집·다른 동작을 모두 잠그고, 끝난 뒤에만 닫는다
///   (이미 시작한 쓰기를 '변경 버리기'로 되돌릴 수는 없기 때문이다).
class BotSheetPlaceDetail extends HookWidget {
  const BotSheetPlaceDetail({
    super.key,
    required this.view,
    required this.trips,
    required this.tripLabelOf,
    required this.onSubmit,
    required this.onDelete,
    required this.onSaveCategory,
    this.onDirections,
    this.onMeeting,
    this.onOpenInMap,
    this.onRelink,
  });

  final PlaceView view;
  final List<ModelTrip> trips;
  final String Function(ModelTrip trip) tripLabelOf;

  /// 변경을 한 번에 저장한다. 실패하면 예외를 던진다.
  final Future<void> Function(PlaceDetailEdit edit) onSubmit;

  /// 장소를 지운다. 실패하면 예외를 던진다.
  final Future<void> Function() onDelete;

  /// 사용자가 고른 분류를 바로 저장한다. null이면 자동으로 되돌린다. 실패하면 예외를 던진다.
  final Future<void> Function(PlaceCategory? userCategory) onSaveCategory;

  /// 링크를 만들 수 없으면(연결 안 된 장소) null.
  final VoidCallback? onDirections;
  final VoidCallback? onOpenInMap;

  /// 저장된 이름·일차·방문 시간으로 집합 공지를 연다.
  final VoidCallback? onMeeting;

  /// 다시 검색해 같은 행에 연결한다.
  final VoidCallback? onRelink;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final place = view.place;
    final originalLabel = place.userLabel ?? '';
    final labelController = useTextEditingController(text: originalLabel);
    final memoController = useTextEditingController(text: place.memo);
    final visitTime = useState<String?>(place.visitTime);
    final selectedTripId = useState(place.tripId);
    // 분류는 고르는 즉시 저장하므로, 저장에 성공한 값을 여기 둔다.
    final userCategory = useState<PlaceCategory?>(place.userCategory);
    final isBusy = useState(false);
    final hasFailed = useState(false);
    useListenable(labelController);
    useListenable(memoController);
    // 맨 위에서 끌어내린 거리. 한 번의 끌기에 닫기 요청을 한 번만 보낸다.
    final pullDownDistance = useRef(0.0);
    final hasRequestedPullDismiss = useRef(false);

    final isDirty =
        labelController.text.trim() != originalLabel ||
        memoController.text.trim() != place.memo ||
        visitTime.value != place.visitTime ||
        selectedTripId.value != place.tripId;
    final canSave = isDirty && !isBusy.value;

    void showError() {
      hasFailed.value = true;
      showAppSnackBar(context, l10n.errorOccurred, isError: true);
    }

    /// 바뀐 것이 없거나 사용자가 버리기로 하면 true.
    Future<bool> confirmLeave() async {
      if (!isDirty) return true;
      return _confirmDiscard(context);
    }

    Future<void> onPickTime() async {
      if (isBusy.value) return;
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: _parseTime(visitTime.value) ?? TimeOfDay.now(),
      );
      if (pickedTime == null) return;
      visitTime.value = _formatTime(pickedTime);
    }

    Future<void> onPickCategory() async {
      if (isBusy.value) return;
      final choice = await showPlaceCategoryPicker(
        context,
        selected: userCategory.value,
      );
      if (choice == null || !context.mounted) return;
      if (choice.category == userCategory.value) return;

      isBusy.value = true;
      hasFailed.value = false;
      try {
        await onSaveCategory(choice.category);
      } catch (error) {
        logErrorSafely('Failed to save place category', error);
        if (!context.mounted) return;
        isBusy.value = false;
        showError();
        return;
      }
      if (!context.mounted) return;
      userCategory.value = choice.category;
      isBusy.value = false;
    }

    Future<void> onSavePressed() async {
      if (!canSave || isBusy.value) return;
      final label = labelController.text.trim();
      isBusy.value = true;
      hasFailed.value = false;
      try {
        await onSubmit(
          PlaceDetailEdit(
            userLabel: label.isEmpty ? null : label,
            memo: memoController.text.trim(),
            visitTime: visitTime.value,
            tripId: selectedTripId.value,
          ),
        );
      } catch (error) {
        logErrorSafely('Failed to save place detail', error);
        if (!context.mounted) return;
        isBusy.value = false;
        showError();
        return;
      }
      if (context.mounted) Navigator.pop(context);
    }

    Future<void> onDeletePressed() async {
      final dayOrder = trips
          .where((trip) => trip.id == place.tripId)
          .firstOrNull
          ?.tripOrder;
      final isConfirmed = await showDeleteConfirmDialog(
        context,
        message: l10n.deletePlaceConfirm(
          view.displayTitle(l10n.placeLabel),
          dayOrder ?? view.order,
        ),
      );
      if (!isConfirmed || !context.mounted) return;

      isBusy.value = true;
      hasFailed.value = false;
      try {
        await onDelete();
      } catch (error) {
        logErrorSafely('Failed to delete place', error);
        if (!context.mounted) return;
        isBusy.value = false;
        showError();
        return;
      }
      if (context.mounted) Navigator.pop(context);
    }

    Future<void> onRelinkPressed() async {
      if (!await confirmLeave() || !context.mounted) return;
      Navigator.pop(context);
      onRelink!();
    }

    Future<void> onPopBlocked(bool didPop, Object? result) async {
      // 저장 중이면 닫지 않는다. 저장이 끝나면 시트가 스스로 닫힌다.
      if (didPop || isBusy.value) return;
      if (!await _confirmDiscard(context) || !context.mounted) return;
      Navigator.pop(context);
    }

    // 내용이 길면 안쪽 스크롤이 세로 끌기를 가져가므로, 맨 위에서 더 끌어내리면 닫기로 처리한다.
    // Android(끝에서 멈춤)는 overscroll, iOS(튕김)는 음수 위치로 알 수 있다.
    bool onScrollNotification(ScrollNotification notification) {
      if (notification is ScrollStartNotification) {
        pullDownDistance.value = 0;
        hasRequestedPullDismiss.value = false;
        return false;
      }
      final pulledDistance = switch (notification) {
        OverscrollNotification(:final overscroll, :final dragDetails)
            when dragDetails != null && overscroll < 0 =>
          pullDownDistance.value - overscroll,
        ScrollUpdateNotification(:final metrics, :final dragDetails)
            when dragDetails != null && metrics.pixels < 0 =>
          -metrics.pixels,
        _ => null,
      };
      if (pulledDistance == null) return false;
      pullDownDistance.value = pulledDistance;
      final shouldDismiss =
          pulledDistance > _pullDownDismissDistance &&
          !hasRequestedPullDismiss.value;
      if (shouldDismiss) {
        hasRequestedPullDismiss.value = true;
        Navigator.maybePop(context);
      }
      return false;
    }

    void onDragEnd(DragEndDetails details) {
      final isDismissGesture =
          (details.primaryVelocity ?? 0) > _dismissDragVelocity;
      if (isDismissGesture) Navigator.maybePop(context);
    }

    final primaryAction = (() {
      if (onDirections != null) {
        return PrimaryButton(
          onPressed: onDirections,
          icon: CupertinoIcons.arrow_turn_up_right,
          label: l10n.directions,
        );
      }
      if (onRelink != null) {
        return PrimaryButton(
          onPressed: isBusy.value ? null : onRelinkPressed,
          icon: CupertinoIcons.search,
          label: view.status == PlaceStatus.nameOnly
              ? l10n.connectPlace
              : l10n.relinkPlace,
        );
      }
      return null;
    })();

    final isEditable = !isBusy.value;

    return PopScope(
      canPop: !isDirty && !isBusy.value,
      onPopInvokedWithResult: onPopBlocked,
      child: GestureDetector(
        onVerticalDragEnd: onDragEnd,
        child: BotSheetFrame(
          child: NotificationListener<ScrollNotification>(
            onNotification: onScrollNotification,
            child: SingleChildScrollView(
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _PlaceHeader(
                          view: view,
                          dayOrder: trips
                              .where((trip) => trip.id == view.place.tripId)
                              .firstOrNull
                              ?.tripOrder,
                        ),
                      ),
                      PopupMenuButton<_DetailMenuAction>(
                        tooltip: l10n.more,
                        enabled: !isBusy.value,
                        icon: Icon(
                          CupertinoIcons.ellipsis,
                          color: colors.inkMuted,
                        ),
                        onSelected: (action) => switch (action) {
                          _DetailMenuAction.delete => onDeletePressed(),
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: _DetailMenuAction.delete,
                            child: Text(
                              l10n.delete,
                              style: TextStyle(color: colors.danger),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      if (primaryAction != null) Expanded(child: primaryAction),
                      if (primaryAction != null && onMeeting != null)
                        const SizedBox(width: AppSpacing.s),
                      if (onMeeting != null)
                        Expanded(
                          child: WeakButton(
                            onPressed: isDirty || isBusy.value
                                ? null
                                : onMeeting,
                            icon: CupertinoIcons.person_2,
                            label: l10n.meetingAction,
                          ),
                        ),
                    ],
                  ),
                  if (onMeeting != null && isDirty) ...[
                    const SizedBox(height: AppSpacing.s),
                    Text(
                      l10n.meetingSaveFirst,
                      style: AppTextStyles.caption.copyWith(
                        color: colors.inkSub,
                      ),
                    ),
                  ],
                  if (onOpenInMap != null)
                    Center(
                      child: TextButton(
                        onPressed: onOpenInMap,
                        child: Text(_openInMapLabel(place.provider, l10n)),
                      ),
                    ),
                  if (onDirections != null && onRelink != null)
                    Center(
                      child: TextButton(
                        onPressed: isBusy.value ? null : onRelinkPressed,
                        child: Text(l10n.relinkPlace),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.l),
                  FieldLabel(
                    label: l10n.myLabel,
                    child: TextField(
                      controller: labelController,
                      enabled: isEditable,
                      maxLength: _labelMaxLength,
                      style: AppTextStyles.body.copyWith(color: colors.ink),
                      decoration: InputDecoration(
                        // 실시간 상호는 placeholder로만 보여 준다.
                        hintText: view.liveTitle ?? l10n.placeLabel(view.order),
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.l),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: FieldLabel(
                          label:
                              place.timeEstimated &&
                                  place.visitTime == visitTime.value
                              ? l10n.paceEstimateLabel
                              : l10n.visitTime,
                          child: _VisitTimeField(
                            visitTime:
                                place.timeEstimated &&
                                    place.visitTime == visitTime.value &&
                                    selectedTripId.value != place.tripId
                                ? null
                                : visitTime.value,
                            isEnabled: isEditable,
                            onPick: onPickTime,
                            onClear: () => visitTime.value = null,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.m),
                      Expanded(
                        child: FieldLabel(
                          label: l10n.moveToDay,
                          child: DropdownButtonFormField<int>(
                            initialValue: selectedTripId.value,
                            isExpanded: true,
                            icon: Icon(
                              CupertinoIcons.chevron_down,
                              size: 16,
                              color: colors.inkMuted,
                            ),
                            dropdownColor: colors.ticket,
                            borderRadius: BorderRadius.circular(
                              AppRadius.control,
                            ),
                            style: AppTextStyles.body.copyWith(
                              color: colors.ink,
                            ),
                            items: [
                              for (final trip in trips)
                                DropdownMenuItem(
                                  value: trip.id,
                                  child: Text(
                                    tripLabelOf(trip),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: !isEditable
                                ? null
                                : (tripId) {
                                    if (tripId == null) return;
                                    selectedTripId.value = tripId;
                                  },
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (place.timeEstimated &&
                      place.visitTime == visitTime.value &&
                      selectedTripId.value != place.tripId)
                    Text(
                      l10n.pacePlaceShift,
                      style: AppTextStyles.caption.copyWith(
                        color: colors.inkSub,
                      ),
                    ),
                  if (place.timeLocked) ...[
                    const SizedBox(height: AppSpacing.s),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          CupertinoIcons.lock_fill,
                          size: 15,
                          color: colors.inkSub,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            l10n.timingDetailLock,
                            style: AppTextStyles.caption.copyWith(
                              color: colors.inkSub,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.l),
                  FieldLabel(
                    label: l10n.placeCategory,
                    child: _CategoryField(
                      userCategory: userCategory.value,
                      liveCategory: view.liveCategory,
                      showsPinIcon:
                          userCategory.value == null &&
                          place.provider == PlaceProvider.pin,
                      isEnabled: isEditable,
                      onPick: onPickCategory,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.l),
                  FieldLabel(
                    label: l10n.memo,
                    child: TextField(
                      controller: memoController,
                      enabled: isEditable,
                      maxLines: _memoMaxLines,
                      maxLength: _memoMaxLength,
                      style: AppTextStyles.body.copyWith(color: colors.ink),
                      decoration: InputDecoration(
                        hintText: l10n.memoHint,
                        counterText: '',
                      ),
                    ),
                  ),
                  if (hasFailed.value) ...[
                    const SizedBox(height: AppSpacing.s),
                    Text(
                      l10n.errorOccurred,
                      style: AppTextStyles.caption.copyWith(
                        color: colors.danger,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xxl),
                  // 테스트가 이 버튼을 OutlinedButton으로 찾으므로 종류는 두고 모양만 Primary로 맞춘다.
                  // 바뀐 것이 없으면 비활성(bgGrouped + textMuted)으로 보인다.
                  SizedBox(
                    height: AppSizes.primaryButtonHeight,
                    child: OutlinedButton(
                      style: AppButtonStyles.primary(colors),
                      onPressed: canSave ? onSavePressed : null,
                      child: Text(l10n.save),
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

/// "계속 편집 / 변경 버리기". 버리기를 고르면 true.
Future<bool> _confirmDiscard(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final isDiscarded = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(
        l10n.discardChangesTitle,
        style: AppTextStyles.headline.copyWith(
          color: AppColors.of(context).ink,
        ),
      ),
      actions: [
        DialogButtonRow(
          cancelLabel: l10n.keepEditing,
          onCancel: () => Navigator.pop(context, false),
          confirmLabel: l10n.discardChanges,
          onConfirm: () => Navigator.pop(context, true),
          isDanger: true,
        ),
      ],
    ),
  );
  return isDiscarded ?? false;
}

class _VisitTimeField extends StatelessWidget {
  const _VisitTimeField({
    required this.visitTime,
    required this.isEnabled,
    required this.onPick,
    required this.onClear,
  });

  final String? visitTime;
  final bool isEnabled;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    return Semantics(
      button: true,
      child: Pressable(
        onTap: isEnabled ? onPick : null,
        color: colors.ticket,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: colors.line),
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          height: AppSizes.inputHeight,
          child: Row(
            children: [
              const SizedBox(width: AppSpacing.l),
              Expanded(
                child: Text(
                  visitTime ?? l10n.visitTimeNotSet,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(
                    color: visitTime == null ? colors.inkMuted : colors.ink,
                  ),
                ),
              ),
              if (visitTime != null)
                IconButton(
                  onPressed: isEnabled ? onClear : null,
                  tooltip: l10n.clearTime,
                  icon: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    size: 18,
                    color: colors.inkMuted,
                  ),
                )
              else
                const SizedBox(width: AppSpacing.l),
            ],
          ),
        ),
      ),
    );
  }
}

/// 지금 보이는 분류(자동이면 "자동 · 볼거리"). 누르면 분류 고르기 시트를 연다.
class _CategoryField extends StatelessWidget {
  const _CategoryField({
    required this.userCategory,
    required this.liveCategory,
    required this.showsPinIcon,
    required this.isEnabled,
    required this.onPick,
  });

  /// 사용자가 고른 분류. 자동이면 null.
  final PlaceCategory? userCategory;

  /// 카카오에서 방금 받은 분류(표시 전용).
  final PlaceCategory? liveCategory;

  /// 사용자 분류가 없는 직접 핀이면 핀 아이콘을 쓴다.
  final bool showsPinIcon;
  final bool isEnabled;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final category = userCategory ?? liveCategory ?? PlaceCategory.etc;
    final categoryLabel = placeCategoryLabel(category, l10n);
    final shownLabel = userCategory == null
        ? l10n.placeCategoryAuto(categoryLabel)
        : categoryLabel;

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: l10n.placeCategoryEditSemantics(shownLabel),
      excludeSemantics: true,
      child: Pressable(
        onTap: isEnabled ? onPick : null,
        color: colors.ticket,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: colors.line),
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          height: AppSizes.inputHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
          child: Row(
            children: [
              PlaceCategoryBadge(
                look: categoryLookFor(category, showsPinIcon: showsPinIcon),
              ),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: Text(
                  shownLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(color: colors.ink),
                ),
              ),
              Icon(
                CupertinoIcons.chevron_down,
                size: 16,
                color: colors.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _openInMapLabel(PlaceProvider provider, AppLocalizations l10n) {
  return switch (provider) {
    PlaceProvider.kakao => l10n.openInKakaoMap,
    PlaceProvider.google => l10n.openInGoogleMaps,
    PlaceProvider.pin || PlaceProvider.unlinked => l10n.openInMap,
  };
}

/// 제목(사용자 이름 → 실시간 상호 → "장소 N"), 실시간 상호·주소, 상태.
class _PlaceHeader extends StatelessWidget {
  const _PlaceHeader({required this.view, required this.dayOrder});

  final PlaceView view;

  /// 장소가 담긴 일차 번호. 모르면 STOP 라벨에서 DAY를 뺀다.
  final int? dayOrder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final liveTitle = view.liveTitle;
    final liveAddress = view.liveAddress;
    final hasLabelAndLiveTitle =
        view.place.userLabel != null && liveTitle != null;
    final statusHint = placeStatusHint(view.status, l10n);
    final showsGoogleAttribution =
        view.place.provider == PlaceProvider.google &&
        (liveTitle != null || liveAddress != null);

    final stopNumber = padDayNumber(view.order);
    final stopCode = dayOrder == null
        ? 'STOP $stopNumber'
        : l10n.stopCode(stopNumber, padDayNumber(dayOrder!));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: TicketCodeLabel(stopCode)),
        const SizedBox(height: 4),
        Row(
          children: [
            Flexible(
              child: Text(
                view.displayTitle(l10n.placeLabel),
                style: AppTextStyles.cityTitle.copyWith(color: colors.ink),
              ),
            ),
            if (view.status == PlaceStatus.loading) ...[
              const SizedBox(width: 8),
              const CupertinoActivityIndicator(radius: 7),
            ],
          ],
        ),
        if (hasLabelAndLiveTitle) ...[
          const SizedBox(height: 4),
          Text(
            liveTitle,
            style: AppTextStyles.sub.copyWith(color: colors.inkSub),
          ),
        ],
        if (liveAddress != null) ...[
          const SizedBox(height: 4),
          Text(
            liveAddress,
            style: AppTextStyles.subRegular.copyWith(color: colors.inkSub),
          ),
        ],
        if (showsGoogleAttribution) ...[
          const SizedBox(height: 4),
          const GoogleAttribution(),
        ],
        if (statusHint != null) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: AppSpacing.s,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              PlaceStatusChip(status: view.status),
              Text(
                statusHint,
                style: AppTextStyles.caption.copyWith(color: colors.inkMuted),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

String _formatTime(TimeOfDay time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

TimeOfDay? _parseTime(String? time) {
  if (time == null) return null;
  final parts = time.split(':');
  if (parts.length != 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  return TimeOfDay(hour: hour, minute: minute);
}
