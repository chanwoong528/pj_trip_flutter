import 'package:flutter/cupertino.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/google_attribution.dart';
import 'package:pj_trip/components/ui/list/list_places.dart';
import 'package:pj_trip/components/ui/place_category_badge.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 지도 마커를 눌렀을 때 뜨는 작은 시트: 분류 배지 + "① 제목" + 방문 시간,
/// 분류 · 주소 한 줄, 길찾기와 집합 공지, 자세히 보기.
///
/// 어제 마커를 눌렀으면 [previousDayOrder]로 "1일차 마지막 장소" 안내를 제목 위에 붙인다.
class BotSheetPlaceQuick extends StatelessWidget {
  const BotSheetPlaceQuick({
    super.key,
    required this.view,
    required this.onShowDetail,
    this.onDirections,
    this.onMeeting,
    this.previousDayOrder,
  });

  final PlaceView view;

  /// 상세 시트를 연다(이 시트를 닫고 바꿔 여는 것은 부른 쪽이 한다).
  final VoidCallback onShowDetail;

  /// 길찾기 링크를 만들 수 없으면 null(버튼을 숨긴다).
  final VoidCallback? onDirections;

  /// 이 시트를 유지한 채 선택한 장소의 집합 공지를 연다.
  final VoidCallback? onMeeting;

  /// 앞 일차 장소면 그 일차 번호. 오늘 장소면 null.
  final int? previousDayOrder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final title = view.displayTitle(l10n.placeLabel);
    final visitTime = view.place.visitTime;
    final dayOrder = previousDayOrder;
    final isPreviousDay = dayOrder != null;

    // 목록 부제와 같은 규칙: 다시 연결이 필요하면 그 안내, 아니면 실시간 주소.
    final addressText = view.status == PlaceStatus.unlinked
        ? l10n.relinkNeeded
        : view.liveAddress;
    final subtitle = [
      placeViewCategoryLabel(view, l10n),
      ?addressText,
    ].join(' · ');
    final showsGoogleAttribution =
        view.place.provider == PlaceProvider.google &&
        (view.liveTitle != null || view.liveAddress != null);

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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (dayOrder != null) ...[
              Text(
                l10n.previousDayLastPlace(dayOrder),
                style: AppTextStyles.caption.copyWith(color: colors.inkMuted),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            Row(
              children: [
                ExcludeSemantics(
                  child: PlaceCategoryBadge(look: placeViewCategoryLook(view)),
                ),
                const SizedBox(width: AppSpacing.s),
                Expanded(
                  child: Semantics(
                    header: true,
                    // 어제 장소는 오늘 순번과 헷갈리지 않게 번호를 붙이지 않는다.
                    label: isPreviousDay ? title : '${view.order}. $title',
                    child: ExcludeSemantics(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            if (!isPreviousDay)
                              TextSpan(
                                text: '${circledNumber(view.order)} ',
                                style: TextStyle(color: colors.coralText),
                              ),
                            TextSpan(text: title),
                          ],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.panelTitle.copyWith(
                          color: colors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
                if (visitTime != null) ...[
                  const SizedBox(width: AppSpacing.s),
                  if (view.place.timeLocked) ...[
                    Icon(
                      CupertinoIcons.lock_fill,
                      semanticLabel: l10n.mapTimeLocked,
                      size: 15,
                      color: colors.inkSub,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Text(
                    visitTime,
                    style: AppTextStyles.monoTime.copyWith(color: colors.ink),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.subRegular.copyWith(color: colors.inkSub),
            ),
            if (showsGoogleAttribution) ...[
              const SizedBox(height: AppSpacing.xs),
              const Align(
                alignment: Alignment.centerLeft,
                child: GoogleAttribution(),
              ),
            ],
            const SizedBox(height: AppSpacing.l),
            if (onDirections != null) ...[
              PrimaryButton(
                onPressed: onDirections,
                icon: CupertinoIcons.arrow_turn_up_right,
                label: l10n.directions,
              ),
              const SizedBox(height: AppSpacing.s),
            ],
            Row(
              children: [
                if (onMeeting != null) ...[
                  Expanded(
                    child: WeakButton(
                      onPressed: onMeeting,
                      icon: CupertinoIcons.person_2,
                      label: l10n.meetingAction,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s),
                ],
                Expanded(
                  child: WeakButton(
                    onPressed: onShowDetail,
                    icon: CupertinoIcons.info,
                    label: l10n.showPlaceDetail,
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
