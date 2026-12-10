import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:pj_trip/components/ui/start_date_field.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

const int _travelNameMaxLength = 40;

/// 여행 정보 수정 다이얼로그의 결과.
class TravelInfoEdit {
  const TravelInfoEdit({required this.travelName, required this.startDate});

  final String travelName;
  final DateTime? startDate;
}

/// 여행 이름과 시작일을 고친다. 저장하면 [TravelInfoEdit]을 pop으로 돌려준다.
class DialogEditTravel extends HookWidget {
  const DialogEditTravel({super.key, required this.travel});

  final ModelTravel travel;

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

    void onSavePressed() {
      Navigator.pop(
        context,
        TravelInfoEdit(
          travelName: nameController.text.trim(),
          startDate: startDate.value,
        ),
      );
    }

    return AlertDialog(
      scrollable: true,
      title: Text(l10n.editTravel),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: nameController,
            maxLength: _travelNameMaxLength,
            decoration: InputDecoration(labelText: l10n.tripNameLabel),
          ),
          const SizedBox(height: 8),
          StartDateField(
            date: startDate.value,
            onChanged: (date) => startDate.value = date,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        ElevatedButton(
          onPressed: isNameEmpty ? null : onSavePressed,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// 되돌릴 수 없는 삭제 전에 한 번 묻는다. 삭제를 고르면 true.
Future<bool> showDeleteConfirmDialog(
  BuildContext context, {
  required String message,
}) async {
  final l10n = AppLocalizations.of(context);
  final isConfirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          child: Text(l10n.delete),
        ),
      ],
    ),
  );
  return isConfirmed ?? false;
}
