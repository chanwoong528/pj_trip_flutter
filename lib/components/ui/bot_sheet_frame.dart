import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/constant/app_theme.dart';

/// 모든 바텀시트가 공유하는 틀: bg(종이), 상단 반경 26, 손잡이, 키보드 여백.
class BotSheetFrame extends StatelessWidget {
  const BotSheetFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Material(
        color: colors.bg,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpacing.m),
              const SheetHandle(),
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}
