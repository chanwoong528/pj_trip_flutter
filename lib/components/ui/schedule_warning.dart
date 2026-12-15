import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/domain/schedule_conflicts.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 보내는 글에는 넣지 않고, 선택한 일정의 미리보기 위에만 표시한다.
class ScheduleWarning extends HookWidget {
  const ScheduleWarning({super.key, required this.travel});

  final ModelTravel travel;

  @override
  Widget build(BuildContext context) {
    final conflicts = useMemoized(() => scheduleConflictsOf(travel), [
      travel.trips,
    ]);
    // 공유 범위가 바뀌면 새 목록은 접어서 보여 준다.
    final expanded = useValueNotifier(false, [travel.trips]);
    final isExpanded = useValueListenable(expanded);
    if (conflicts.isEmpty) return const SizedBox.shrink();

    final colors = AppColors.of(context);
    final l10n = AppLocalizations.of(context);

    Widget issue(ScheduleConflict pair) {
      final reason = pair.firstTime == pair.secondTime
          ? l10n.scheduleSameTime
          : l10n.scheduleCheckOrder;
      final title = '${l10n.dayLabel(pair.tripOrder)} · $reason';
      final detail = l10n.scheduleConflictPair(
        pair.firstOrder,
        pair.firstTime,
        pair.secondOrder,
        pair.secondTime,
      );
      return Semantics(
        container: true,
        excludeSemantics: true,
        label: '$title, $detail',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTextStyles.subStrong.copyWith(color: colors.ink),
            ),
            Text(
              detail,
              style: AppTextStyles.subRegular.copyWith(color: colors.inkSub),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.m),
      padding: const EdgeInsets.all(AppSpacing.m),
      decoration: BoxDecoration(
        color: colors.coralWeak,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(CupertinoIcons.clock, color: colors.ink, size: AppSizes.icon),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                issue(conflicts.first),
                if (conflicts.length > 1)
                  Semantics(
                    expanded: isExpanded,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: colors.ink,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, AppSizes.touchTarget),
                      ),
                      onPressed: () => expanded.value = !isExpanded,
                      child: Text(
                        isExpanded
                            ? l10n.scheduleLess
                            : l10n.scheduleMore(conflicts.length - 1),
                      ),
                    ),
                  ),
                if (isExpanded)
                  for (final conflict in conflicts.skip(1))
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.s),
                      child: issue(conflict),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
