import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:pj_trip/constant/app_theme.dart';

import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 장소를 다시 찾지 못한 이유를 짧게 보여 주는 칩. 정상·로딩 중이면 아무것도 그리지 않는다.
class PlaceStatusChip extends StatelessWidget {
  const PlaceStatusChip({super.key, required this.status});

  final PlaceStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    final (label, icon) = switch (status) {
      PlaceStatus.offline => (l10n.statusOffline, CupertinoIcons.wifi_slash),
      PlaceStatus.notFound => (
        l10n.statusNotFound,
        CupertinoIcons.location_slash,
      ),
      PlaceStatus.quotaExceeded => (
        l10n.statusQuotaExceeded,
        CupertinoIcons.hourglass,
      ),
      PlaceStatus.unlinked => (l10n.statusUnlinked, Icons.link_off_rounded),
      PlaceStatus.nameOnly => (
        l10n.statusNameOnly,
        CupertinoIcons.text_alignleft,
      ),
      PlaceStatus.failed => (
        l10n.statusFailed,
        CupertinoIcons.exclamationmark_circle,
      ),
      PlaceStatus.loading || PlaceStatus.ready => (null, null),
    };
    if (label == null || icon == null) return const SizedBox.shrink();

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: colors.bgDeep,
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: colors.inkMuted),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                label,
                style: AppTextStyles.micro.copyWith(color: colors.inkMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 상세 시트에 보여 줄 상태 설명. 설명할 것이 없으면 null.
String? placeStatusHint(PlaceStatus status, AppLocalizations l10n) {
  return switch (status) {
    PlaceStatus.offline => l10n.statusOfflineHint,
    PlaceStatus.notFound => l10n.statusNotFoundHint,
    PlaceStatus.quotaExceeded => l10n.statusQuotaExceededHint,
    PlaceStatus.unlinked => l10n.relinkNeeded,
    PlaceStatus.nameOnly => l10n.statusNameOnlyHint,
    PlaceStatus.failed => l10n.statusFailedHint,
    PlaceStatus.loading || PlaceStatus.ready => null,
  };
}
