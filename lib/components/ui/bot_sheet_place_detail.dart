import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/google_attribution.dart';
import 'package:pj_trip/components/ui/place_status_chip.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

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

/// 저장된 장소의 이름·메모·방문 시간·일차를 고치고, 길찾기·지도 보기·삭제·다시 연결을 하는 시트.
///
/// 상호·주소는 방금 다시 찾은 값([PlaceView.liveTitle], [PlaceView.liveAddress])만 보여 준다.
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
  final ValueChanged<PlaceDetailEdit> onSubmit;
  final VoidCallback onDelete;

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
    final labelController = useTextEditingController(
      text: place.userLabel ?? '',
    );
    final memoController = useTextEditingController(text: place.memo);
    final visitTime = useState<String?>(place.visitTime);
    final selectedTripId = useState(place.tripId);

    Future<void> onPickTime() async {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: _parseTime(visitTime.value) ?? TimeOfDay.now(),
      );
      if (pickedTime == null) return;
      visitTime.value = _formatTime(pickedTime);
    }

    void onSavePressed() {
      final label = labelController.text.trim();
      onSubmit(
        PlaceDetailEdit(
          userLabel: label.isEmpty ? null : label,
          memo: memoController.text.trim(),
          visitTime: visitTime.value,
          tripId: selectedTripId.value,
        ),
      );
      Navigator.pop(context);
    }

    void onDeletePressed() {
      onDelete();
      Navigator.pop(context);
    }

    return BotSheetFrame(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PlaceHeader(view: view),
            const SizedBox(height: 16),
            TextField(
              controller: labelController,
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
                  child: InputDecorator(
                    decoration: InputDecoration(labelText: l10n.visitTime),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: onPickTime,
                            child: Text(
                              visitTime.value ?? l10n.visitTimeNotSet,
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                        ),
                        if (visitTime.value != null)
                          InkWell(
                            onTap: () => visitTime.value = null,
                            child: Tooltip(
                              message: l10n.clearTime,
                              child: const Icon(Icons.close, size: 18),
                            ),
                          ),
                      ],
                    ),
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
                    onChanged: (tripId) {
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
              maxLines: _memoMaxLines,
              maxLength: _memoMaxLength,
              decoration: InputDecoration(
                labelText: l10n.memo,
                hintText: l10n.memoHint,
                alignLabelWithHint: true,
              ),
            ),
            if (onOpenInMap != null || onRelink != null) ...[
              Wrap(
                spacing: 8,
                children: [
                  if (onOpenInMap != null)
                    TextButton.icon(
                      onPressed: onOpenInMap,
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: Text(_openInMapLabel(place.provider, l10n)),
                    ),
                  if (onRelink != null)
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        onRelink!();
                      },
                      icon: const Icon(Icons.manage_search_rounded, size: 18),
                      label: Text(l10n.relinkPlace),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  onPressed: onDeletePressed,
                  tooltip: l10n.delete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: theme.colorScheme.error,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDirections,
                    icon: const Icon(Icons.directions),
                    label: Text(l10n.directions),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onSavePressed,
                    child: Text(l10n.save),
                  ),
                ),
              ],
            ),
          ],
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
