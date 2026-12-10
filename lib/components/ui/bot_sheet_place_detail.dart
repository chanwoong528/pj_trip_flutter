import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/dialog_edit_travel.dart';
import 'package:pj_trip/components/ui/google_attribution.dart';
import 'package:pj_trip/components/ui/place_status_chip.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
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

enum _DetailMenuAction { delete }

/// 저장된 장소의 이름·메모·방문 시간·일차를 고치고, 길찾기·지도 보기·삭제·다시 연결을 하는 시트.
///
/// - 상호·주소는 방금 다시 찾은 값([PlaceView.liveTitle], [PlaceView.liveAddress])만 보여 준다.
/// - 주 행동은 길찾기(연결 안 된 장소는 "다시 검색해 연결")이고, 지도 앱에서 열기는 보조다.
/// - '저장'은 바뀐 것이 있을 때만 켜지고, [onSubmit]이 성공해야 닫힌다.
///   실패하면 입력과 고른 일차를 그대로 두고 오류를 알린다.
/// - 바뀐 것이 있는데 닫으려 하면(뒤로, 바깥 탭, 아래로 밀기) '계속 편집 / 변경 버리기'를 묻는다.
///   밀어서 닫기도 묻게 하려면 이 시트를 `enableDrag: false`로 열어야 한다(시트가 직접 처리한다).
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
    this.onDirections,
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

  /// 링크를 만들 수 없으면(연결 안 된 장소) null.
  final VoidCallback? onDirections;
  final VoidCallback? onOpenInMap;

  /// 다시 검색해 같은 행에 연결한다.
  final VoidCallback? onRelink;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final place = view.place;
    final originalLabel = place.userLabel ?? '';
    final labelController = useTextEditingController(text: originalLabel);
    final memoController = useTextEditingController(text: place.memo);
    final visitTime = useState<String?>(place.visitTime);
    final selectedTripId = useState(place.tripId);
    final isBusy = useState(false);
    final hasFailed = useState(false);
    useListenable(labelController);
    useListenable(memoController);

    final isDirty =
        labelController.text.trim() != originalLabel ||
        memoController.text.trim() != place.memo ||
        visitTime.value != place.visitTime ||
        selectedTripId.value != place.tripId;
    final canSave = isDirty && !isBusy.value;

    void showError() {
      hasFailed.value = true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.errorOccurred),
          backgroundColor: theme.colorScheme.error,
        ),
      );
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

    Future<void> onSavePressed() async {
      if (!canSave) return;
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

    void onDragEnd(DragEndDetails details) {
      final isDismissGesture =
          (details.primaryVelocity ?? 0) > _dismissDragVelocity;
      if (isDismissGesture) Navigator.maybePop(context);
    }

    final primaryAction = (() {
      if (onDirections != null) {
        return ElevatedButton.icon(
          onPressed: onDirections,
          icon: const Icon(Icons.directions),
          label: Text(l10n.directions),
        );
      }
      if (onRelink != null) {
        return ElevatedButton.icon(
          onPressed: isBusy.value ? null : onRelinkPressed,
          icon: const Icon(Icons.manage_search_rounded),
          label: Text(l10n.relinkPlace),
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _PlaceHeader(view: view)),
                    PopupMenuButton<_DetailMenuAction>(
                      tooltip: l10n.more,
                      enabled: !isBusy.value,
                      onSelected: (action) => switch (action) {
                        _DetailMenuAction.delete => onDeletePressed(),
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: _DetailMenuAction.delete,
                          child: Text(
                            l10n.delete,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ?primaryAction,
                if (onOpenInMap != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: onOpenInMap,
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: Text(_openInMapLabel(place.provider, l10n)),
                    ),
                  ),
                if (onDirections != null && onRelink != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: isBusy.value ? null : onRelinkPressed,
                      icon: const Icon(Icons.manage_search_rounded, size: 18),
                      label: Text(l10n.relinkPlace),
                    ),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: labelController,
                  enabled: isEditable,
                  maxLength: _labelMaxLength,
                  decoration: InputDecoration(
                    labelText: l10n.myLabel,
                    // 실시간 상호는 placeholder로만 보여 준다.
                    hintText: view.liveTitle ?? l10n.placeLabel(view.order),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _VisitTimeField(
                        visitTime: visitTime.value,
                        isEnabled: isEditable,
                        onPick: onPickTime,
                        onClear: () => visitTime.value = null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: selectedTripId.value,
                        decoration: InputDecoration(labelText: l10n.moveToDay),
                        isExpanded: true,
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
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: memoController,
                  enabled: isEditable,
                  maxLines: _memoMaxLines,
                  maxLength: _memoMaxLength,
                  decoration: InputDecoration(
                    labelText: l10n.memo,
                    hintText: l10n.memoHint,
                    alignLabelWithHint: true,
                  ),
                ),
                if (hasFailed.value) ...[
                  Text(
                    l10n.errorOccurred,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: canSave ? onSavePressed : null,
                  child: Text(l10n.save),
                ),
              ],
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
      content: Text(l10n.discardChangesTitle),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.keepEditing),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          child: Text(l10n.discardChanges),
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
    final theme = Theme.of(context);

    return InputDecorator(
      decoration: InputDecoration(labelText: l10n.visitTime),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: isEnabled ? onPick : null,
              child: Text(
                visitTime ?? l10n.visitTimeNotSet,
                style: theme.textTheme.bodyLarge,
              ),
            ),
          ),
          if (visitTime != null)
            InkWell(
              onTap: isEnabled ? onClear : null,
              child: Tooltip(
                message: l10n.clearTime,
                child: const Icon(Icons.close, size: 18),
              ),
            ),
        ],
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
  const _PlaceHeader({required this.view});

  final PlaceView view;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final liveTitle = view.liveTitle;
    final liveAddress = view.liveAddress;
    final hasLabelAndLiveTitle =
        view.place.userLabel != null && liveTitle != null;
    final statusHint = placeStatusHint(view.status, l10n);
    final showsGoogleAttribution =
        view.place.provider == PlaceProvider.google &&
        (liveTitle != null || liveAddress != null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                view.displayTitle(l10n.placeLabel),
                style: theme.textTheme.titleLarge,
              ),
            ),
            if (view.status == PlaceStatus.loading) ...[
              const SizedBox(width: 8),
              const SizedBox.square(
                dimension: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ],
          ],
        ),
        if (hasLabelAndLiveTitle) ...[
          const SizedBox(height: 4),
          Text(liveTitle, style: theme.textTheme.bodyMedium),
        ],
        if (liveAddress != null) ...[
          const SizedBox(height: 4),
          Text(liveAddress, style: theme.textTheme.bodySmall),
        ],
        if (showsGoogleAttribution) ...[
          const SizedBox(height: 4),
          const GoogleAttribution(),
        ],
        if (statusHint != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              PlaceStatusChip(status: view.status),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  statusHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.hintColor,
                  ),
                ),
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
