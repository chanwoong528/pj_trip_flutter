import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:pj_trip/constant/app_theme.dart';

/// 티켓 상단의 노선·일정 코드.
class TicketCodeLabel extends StatelessWidget {
  const TicketCodeLabel(this.code, {super.key});

  final String code;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ColoredBox(
          color: colors.coral,
          child: const SizedBox(width: AppSpacing.xs, height: AppSpacing.m),
        ),
        const SizedBox(width: AppSpacing.s),
        Flexible(
          child: Text(
            code,
            style: AppTextStyles.monoLabelLarge.copyWith(color: colors.inkSub),
          ),
        ),
      ],
    );
  }
}

/// 시트 상단 손잡이 36×4.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSizes.handleWidth,
      height: AppSizes.handleHeight,
      decoration: BoxDecoration(
        color: AppColors.of(context).lineStrong,
        borderRadius: BorderRadius.circular(AppSizes.handleHeight / 2),
      ),
    );
  }
}

/// 지도 위에서는 지도 무늬가 글자와 섞이지 않는 불투명한 검색 바를 쓴다.
class FloatingSurface extends StatelessWidget {
  const FloatingSurface({super.key, required this.child, this.height});

  final Widget child;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final barHeight = height;
    final radius = BorderRadius.circular(
      barHeight == null ? AppRadius.card : barHeight / 2,
    );
    final dark = Theme.brightnessOf(context) == Brightness.dark;
    return Container(
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.floating,
        color: colors.ticket,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: colors.ink.withValues(alpha: dark ? 0.14 : 0.08),
          width: 0.75,
        ),
      ),
      // 안쪽 TextField·IconButton이 Material 조상을 찾을 수 있게 한다.
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

/// 리스트 행 사이 구분선. 왼쪽은 텍스트 시작점부터, 오른쪽은 화면 여백까지.
class InsetDivider extends StatelessWidget {
  const InsetDivider({super.key, this.indent = AppSpacing.screen});

  final double indent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: indent, right: AppSpacing.screen),
      child: Divider(
        height: 1,
        thickness: 0.5,
        color: AppColors.of(context).line,
      ),
    );
  }
}

/// 가운데 안내: 큰 이모지(또는 아이콘) + 제목 + 설명.
class EmptyNotice extends StatelessWidget {
  const EmptyNotice({
    super.key,
    required this.title,
    this.emoji,
    this.description,
    this.footer,
  });

  final String title;
  final String? emoji;
  final String? description;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screen,
        vertical: AppSpacing.xxl * 2,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (emoji != null) ...[
            ExcludeSemantics(child: Text(emoji!, style: AppTextStyles.emoji)),
            const SizedBox(height: AppSpacing.l),
          ],
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.headline.copyWith(color: colors.ink),
          ),
          if (description != null) ...[
            const SizedBox(height: AppSpacing.s),
            Text(
              description!,
              textAlign: TextAlign.center,
              style: AppTextStyles.subRegular.copyWith(color: colors.inkSub),
            ),
          ],
          if (footer != null) ...[
            const SizedBox(height: AppSpacing.l),
            footer!,
          ],
        ],
      ),
    );
  }
}

/// 스낵바가 떠 있는 시간. [취소] 같은 동작이 있어도 이 시간이 지나면 닫힌다.
const Duration appSnackBarDuration = Duration(seconds: 4);

/// 떠 있는 스낵바. 오류는 같은 모양에 빨간 느낌표를 붙인다.
///
/// Flutter는 동작 버튼이 있는 스낵바를 기본으로 계속 띄워 두므로(`persist`)
/// 직접 꺼서, 아래 패널의 버튼을 오래 가리지 않게 한다.
void showAppSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
  SnackBarAction? action,
  bool replaceCurrent = false,
}) {
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  if (replaceCurrent) messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      action: action,
      duration: appSnackBarDuration,
      persist: false,
      content: Row(
        children: [
          if (isError) ...[
            const Icon(
              CupertinoIcons.exclamationmark_circle_fill,
              color: AppPalette.danger,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.s),
          ],
          Expanded(child: Text(message)),
        ],
      ),
    ),
  );
}
