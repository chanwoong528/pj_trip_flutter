import 'package:flutter/material.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 편집 결과를 돌려주는 명시적 완료와, 뒤로 가기로 편집을 버리는 동작을 구분한다.
class GuardDraft<T> extends StatelessWidget {
  const GuardDraft({
    super.key,
    required this.dirty,
    this.onStop,
    required this.child,
  });
  final bool dirty;
  final VoidCallback? onStop;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope<T>(
    canPop: !dirty && onStop == null,
    onPopInvokedWithResult: (didPop, result) async {
      if (didPop) return;
      onStop?.call();
      final l = AppLocalizations.of(context);
      if (dirty) {
        final discard = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            scrollable: true,
            title: Text(l.discardChangesTitle),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(l.keepEditing),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(l.discardChanges),
              ),
            ],
          ),
        );
        if (discard != true) return;
      }
      if (context.mounted) Navigator.pop(context);
    },
    child: child,
  );
}
