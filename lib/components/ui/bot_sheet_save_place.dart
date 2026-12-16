import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/day_choice_chips.dart';
import 'package:pj_trip/components/ui/google_attribution.dart';
import 'package:pj_trip/constant/app_theme.dart';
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
    this.onWishlist,
    this.tripChipLabelOf,
  });

  final PlaceCandidate candidate;
  final List<ModelTrip> trips;
  final int initialTripId;
  final String Function(ModelTrip trip) tripLabelOf;

  /// 일차 칩에 보이는 "DAY 01" 표기. 없으면 [tripLabelOf]를 그대로 보여 준다.
  final String Function(ModelTrip trip)? tripChipLabelOf;

  /// 사용자가 쓴 이름(비어 있으면 null)과 고른 일차를 받아 저장한다.
  final Future<void> Function(String? userLabel, int tripId) onSave;
  final VoidCallback? onDirections;

  /// 저장할 수 없는 후보일 때 보여 주는 "직접 핀 찍기" 동작.
  final VoidCallback? onManualPin;
  final Future<void> Function(String? label)? onWishlist;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final isSaving = useState(false);
    final saveFailed = useState(false);
    final labelController = useTextEditingController();
    final selectedTripId = useState(initialTripId);
    final selectedTrip =
        trips.where((trip) => trip.id == selectedTripId.value).firstOrNull ??
        trips.first;

    final typed = useListenableSelector(
      labelController,
      () => labelController.text.trim(),
    );
    Future<void> onSavePressed({bool wishlist = false}) async {
      if (isSaving.value) return;
      isSaving.value = true;
      saveFailed.value = false;
      final label = labelController.text.trim();
      try {
        if (wishlist) {
          await onWishlist!(label.isEmpty ? null : label);
        } else {
          await onSave(label.isEmpty ? null : label, selectedTrip.id);
        }
        if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.pop(context);
        }
      } catch (error) {
        logErrorSafely('Failed to save place', error);
        if (!context.mounted) return;
        isSaving.value = false;
        saveFailed.value = true;
      }
    }

    final saveButton = candidate.isSavable
        ? PrimaryButton(
            onPressed: onSavePressed,
            isLoading: isSaving.value,
            label: l10n.addToDay(selectedTrip.tripOrder),
          )
        : PrimaryButton(
            onPressed: onManualPin == null
                ? null
                : () {
                    Navigator.pop(context);
                    onManualPin!();
                  },
            icon: CupertinoIcons.pin,
            label: l10n.manualPin,
          );

    return BotSheetFrame(
      child: SingleChildScrollView(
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
              candidate.title,
              style: AppTextStyles.cityTitle.copyWith(color: colors.ink),
            ),
            if (candidate.address.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                candidate.address,
                style: AppTextStyles.subRegular.copyWith(color: colors.inkSub),
              ),
            ],
            if (candidate.provider == PlaceProvider.google) ...[
              const SizedBox(height: AppSpacing.xs),
              const GoogleAttribution(),
            ],
            const SizedBox(height: AppSpacing.xl),
            if (candidate.isSavable) ...[
              DayChoiceChips(
                trips: trips,
                selectedTripId: selectedTrip.id,
                tripLabelOf: tripLabelOf,
                chipLabelOf: tripChipLabelOf,
                onSelected: (tripId) {
                  if (!isSaving.value) selectedTripId.value = tripId;
                },
              ),
              const SizedBox(height: AppSpacing.l),
              _SavableFields(
                hintTitle: candidate.title,
                labelController: labelController,
                enabled: !isSaving.value,
              ),
            ] else
              _NoticeText(text: l10n.longPressKoreaNotice),
            const SizedBox(height: AppSpacing.xxl),
            if (saveFailed.value) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  l10n.errorOccurred,
                  style: AppTextStyles.caption.copyWith(color: colors.danger),
                ),
              ),
              const SizedBox(height: AppSpacing.s),
            ],
            // 화면을 끝내는 행동(담기)은 주 버튼, 길찾기는 부가 행동이라 글자 버튼이다.
            saveButton,
            if (onWishlist != null && candidate.isSavable)
              Center(
                child: TextButton.icon(
                  key: const ValueKey('save-candidate'),
                  onPressed:
                      isSaving.value ||
                          (typed.isEmpty &&
                              (candidate.userQuery?.trim().isEmpty ?? true))
                      ? null
                      : () => onSavePressed(wishlist: true),
                  icon: const Icon(CupertinoIcons.bookmark, size: 17),
                  label: Text(
                    typed.isEmpty &&
                            (candidate.userQuery?.trim().isEmpty ?? true)
                        ? l10n.wishNameRequired
                        : l10n.wishStore,
                  ),
                ),
              ),
            if (onDirections != null)
              Center(
                child: TextButton.icon(
                  onPressed: isSaving.value ? null : onDirections,
                  icon: const Icon(CupertinoIcons.arrow_turn_up_right),
                  label: Text(l10n.directions),
                ),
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
    required this.enabled,
  });

  final String hintTitle;
  final TextEditingController labelController;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(
          label: l10n.myLabel,
          child: TextField(
            enabled: enabled,
            controller: labelController,
            maxLength: _labelMaxLength,
            textInputAction: TextInputAction.done,
            style: AppTextStyles.body.copyWith(color: colors.ink),
            decoration: InputDecoration(
              // API 상호는 placeholder로만 보여 준다. 입력값으로 채우지 않는다.
              hintText: hintTitle,
              helperText: l10n.myLabelHelper,
              counterText: '',
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.m),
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
    final colors = AppColors.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(
            CupertinoIcons.info_circle,
            size: 15,
            color: colors.inkMuted,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.caption.copyWith(color: colors.inkMuted),
          ),
        ),
      ],
    );
  }
}
