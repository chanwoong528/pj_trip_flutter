import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 미리보기 본문이 시트를 넘치지 않게 하는 최대 높이.
const double _previewMaxHeight = 320;

/// 공유 직전에 실제로 보낼 본문을 그대로 보여 주는 시트.
///
/// 화면에 보이는 글과 보내는 글이 같도록 [buildText]의 결과 하나만 쓴다.
/// 메모는 기본으로 빼고, [hasMemo]일 때만 "메모 포함" 스위치를 보여 준다.
/// "보내기"를 누르면 보낼 본문으로 닫히고, 그냥 닫으면 null을 돌려준다.
class BotSheetSharePreview extends HookWidget {
  const BotSheetSharePreview({
    super.key,
    required this.buildText,
    required this.hasMemo,
  });

  final String Function({required bool includeMemo}) buildText;
  final bool hasMemo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final includeMemo = useState(false);
    final text = buildText(includeMemo: includeMemo.value);

    return BotSheetFrame(
      child: Padding(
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
            const SizedBox(height: AppSpacing.m),
            _PreviewBox(text: text),
            if (hasMemo) ...[
              const SizedBox(height: AppSpacing.m),
              _MemoSwitch(
                value: includeMemo.value,
                onChanged: (value) => includeMemo.value = value,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              onPressed: () => Navigator.pop(context, text),
              icon: CupertinoIcons.share,
              label: l10n.shareSend,
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewBox extends StatelessWidget {
  const _PreviewBox({required this.text});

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

class _MemoSwitch extends StatelessWidget {
  const _MemoSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      value: value,
      onChanged: onChanged,
      activeTrackColor: colors.coral,
      title: Text(
        l10n.shareIncludeMemo,
        style: AppTextStyles.body.copyWith(color: colors.ink),
      ),
      subtitle: Text(
        l10n.shareIncludeMemoHelper,
        style: AppTextStyles.caption.copyWith(color: colors.inkSub),
      ),
    );
  }
}

/// 미리보기 시트를 띄우고, 사용자가 "보내기"를 누르면 보낼 본문을 돌려준다.
Future<String?> showSharePreview(
  BuildContext context, {
  required String Function({required bool includeMemo}) buildText,
  required bool hasMemo,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) =>
        BotSheetSharePreview(buildText: buildText, hasMemo: hasMemo),
  );
}
