import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/start_date_field.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/safe_log.dart';

const int _travelNameMaxLength = 40;

/// 여행 정보 수정 다이얼로그의 결과.
class TravelInfoEdit {
  const TravelInfoEdit({required this.travelName, required this.startDate});

  final String travelName;
  final DateTime? startDate;
}

/// 여행 이름과 시작일을 고친다. 저장하면 [TravelInfoEdit]을 pop으로 돌려준다.
///
/// [onSubmit]이 있으면 다이얼로그 안에서 저장하고, 성공해야 닫힌다.
/// 실패하면 입력값을 그대로 두고 오류를 보여 주어 다시 시도할 수 있게 한다.
/// 저장 중에는 닫기와 편집을 잠근다.
class DialogEditTravel extends HookWidget {
  const DialogEditTravel({super.key, required this.travel, this.onSubmit});

  final ModelTravel travel;

  /// 편집값을 저장한다. 실패하면 예외를 던진다.
  final Future<void> Function(TravelInfoEdit edit)? onSubmit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final nameController = useTextEditingController(text: travel.travelName);
    final startDate = useState<DateTime?>(travel.startDate);
    // 이름이 비면 저장 버튼을 막기 위해 입력 변화를 구독한다.
    final isNameEmpty = useListenableSelector(
      nameController,
      () => nameController.text.trim().isEmpty,
    );

    final isSaving = useState(false);
    final hasFailed = useState(false);
    final isEditable = !isSaving.value;

    Future<void> onSavePressed() async {
      if (isSaving.value || nameController.text.trim().isEmpty) return;
      final edit = TravelInfoEdit(
        travelName: nameController.text.trim(),
        startDate: startDate.value,
      );
      final submit = onSubmit;
      if (submit == null) {
        Navigator.pop(context, edit);
        return;
      }

      isSaving.value = true;
      hasFailed.value = false;
      try {
        await submit(edit);
      } catch (error) {
        logErrorSafely('Failed to update travel', error);
        if (!context.mounted) return;
        isSaving.value = false;
        hasFailed.value = true;
        return;
      }
      if (context.mounted) Navigator.pop(context, edit);
    }

    final colors = AppColors.of(context);

    return PopScope(
      canPop: isEditable,
      child: AlertDialog(
        scrollable: true,
        title: Text(l10n.editTravel),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FieldLabel(
              label: l10n.tripNameLabel,
              child: TextField(
                controller: nameController,
                enabled: isEditable,
                maxLength: _travelNameMaxLength,
                style: AppTextStyles.body.copyWith(color: colors.ink),
                decoration: const InputDecoration(counterText: ''),
              ),
            ),
            const SizedBox(height: AppSpacing.l),
            IgnorePointer(
              ignoring: !isEditable,
              child: StartDateField(
                date: startDate.value,
                onChanged: (date) => startDate.value = date,
              ),
            ),
            if (hasFailed.value) ...[
              const SizedBox(height: AppSpacing.s),
              Text(
                l10n.errorOccurred,
                style: AppTextStyles.caption.copyWith(color: colors.danger),
              ),
            ],
          ],
        ),
        actions: [
          DialogButtonRow(
            cancelLabel: l10n.cancel,
            onCancel: isEditable ? () => Navigator.pop(context) : null,
            confirmLabel: l10n.save,
            onConfirm: isNameEmpty || !isEditable ? null : onSavePressed,
          ),
        ],
      ),
    );
  }
}

/// 되돌릴 수 없는 삭제 전에 한 번 묻는다. 삭제를 고르면 true.
Future<bool> showDeleteConfirmDialog(
  BuildContext context, {
  required String message,
  Future<int> Function()? countUnsavedPhotos,
}) async {
  final l10n = AppLocalizations.of(context);
  var unsaved = 0;
  if (countUnsavedPhotos != null) {
    try {
      unsaved = await countUnsavedPhotos();
    } catch (error) {
      logErrorSafely('Failed to count unsaved photos', error);
      if (context.mounted) {
        showAppSnackBar(context, l10n.errorOccurred, isError: true);
      }
      return false;
    }
    if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) {
      return false;
    }
  }
  final isConfirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      content: Text(
        [
          message,
          if (unsaved > 0) l10n.photoDeleteUnsavedWarning(unsaved),
        ].join('\n'),
        style: AppTextStyles.headline.copyWith(
          color: AppColors.of(context).ink,
        ),
      ),
      actions: [
        DialogButtonRow(
          cancelLabel: l10n.cancel,
          onCancel: () => Navigator.pop(context, false),
          confirmLabel: l10n.delete,
          onConfirm: () => Navigator.pop(context, true),
          isDanger: true,
        ),
      ],
    ),
  );
  return isConfirmed ?? false;
}
