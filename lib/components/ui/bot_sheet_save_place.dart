import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/day_choice_chips.dart';
import 'package:pj_trip/components/ui/google_attribution.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/safe_log.dart';

const int _labelMaxLength = 50;

/// 검색·선택한 장소를 보여주고 어느 일차에 저장할지 고르게 하는 시트.
///
/// 상호·주소는 미리보기일 뿐 저장하지 않는다. "내가 부를 이름"은 빈칸으로 시작하고,
/// 상호는 placeholder로만 보여 준다(API 값을 기본값으로 채우지 않는다).
/// 저장할 일차는 칩으로 항상 보이고, 버튼에도 "N일차에 추가"로 적는다.
/// 저장할 수 없는 후보(국내 길게 누르기 주소 미리보기)는 "직접 핀 찍기"로 안내한다.
class BotSheetSavePlace extends HookWidget {
  const BotSheetSavePlace({
    super.key,
    required this.candidate,
    required this.trips,
    required this.initialTripId,
    required this.tripLabelOf,
    required this.onSave,
    required this.onDirections,
    this.onManualPin,
  });

  final PlaceCandidate candidate;
  final List<ModelTrip> trips;
  final int initialTripId;
  final String Function(ModelTrip trip) tripLabelOf;

  /// 사용자가 쓴 이름(비어 있으면 null)과 고른 일차를 받아 저장한다.
  final Future<void> Function(String? userLabel, int tripId) onSave;
  final VoidCallback? onDirections;

  /// 저장할 수 없는 후보일 때 보여 주는 "직접 핀 찍기" 동작.
  final VoidCallback? onManualPin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isSaving = useState(false);
    final labelController = useTextEditingController();
    final selectedTripId = useState(initialTripId);
    final selectedTrip =
        trips.where((trip) => trip.id == selectedTripId.value).firstOrNull ??
        trips.first;

    Future<void> onSavePressed() async {
      isSaving.value = true;
      final label = labelController.text.trim();
      try {
        await onSave(label.isEmpty ? null : label, selectedTrip.id);
        if (context.mounted) Navigator.pop(context);
      } catch (error) {
        logErrorSafely('Failed to save place', error);
        if (!context.mounted) return;
        isSaving.value = false;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.errorOccurred)));
      }
    }

    return BotSheetFrame(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(candidate.title, style: theme.textTheme.titleLarge),
            if (candidate.address.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(candidate.address, style: theme.textTheme.bodySmall),
            ],
            if (candidate.provider == PlaceProvider.google) ...[
              const SizedBox(height: 8),
              const GoogleAttribution(),
            ],
            const SizedBox(height: 16),
            if (candidate.isSavable) ...[
              DayChoiceChips(
                trips: trips,
                selectedTripId: selectedTrip.id,
                tripLabelOf: tripLabelOf,
                onSelected: (tripId) => selectedTripId.value = tripId,
              ),
              const SizedBox(height: 12),
              _SavableFields(
                hintTitle: candidate.title,
                labelController: labelController,
              ),
            ] else
              _NoticeText(text: l10n.longPressKoreaNotice),
            const SizedBox(height: 20),
            Row(
              children: [
                if (onDirections != null) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onDirections,
                      icon: const Icon(Icons.directions),
                      label: Text(l10n.directions),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: candidate.isSavable
                      ? ElevatedButton.icon(
                          onPressed: isSaving.value ? null : onSavePressed,
                          icon: const Icon(Icons.bookmark_border),
                          label: Text(l10n.addToDay(selectedTrip.tripOrder)),
                        )
                      : ElevatedButton.icon(
                          onPressed: onManualPin == null
                              ? null
                              : () {
                                  Navigator.pop(context);
                                  onManualPin!();
                                },
                          icon: const Icon(Icons.push_pin_outlined),
                          label: Text(l10n.manualPin),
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

class _SavableFields extends StatelessWidget {
  const _SavableFields({
    required this.hintTitle,
    required this.labelController,
  });

  final String hintTitle;
  final TextEditingController labelController;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: labelController,
          maxLength: _labelMaxLength,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: l10n.myLabel,
            // API 상호는 placeholder로만 보여 준다. 입력값으로 채우지 않는다.
            hintText: hintTitle,
            helperText: l10n.myLabelHelper,
          ),
        ),
        const SizedBox(height: 4),
        _NoticeText(text: l10n.saveOnlineNotice),
      ],
    );
  }
}

class _NoticeText extends StatelessWidget {
  const _NoticeText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, size: 16, color: theme.hintColor),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.hintColor),
          ),
        ),
      ],
    );
  }
}
