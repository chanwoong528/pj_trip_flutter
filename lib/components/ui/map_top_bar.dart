import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// [일정 공유] 알약의 보이는 높이. 터치 영역은 Material 기본 패딩으로 48이 된다.
const double _shareButtonHeight = 36;
const double _shareIconSize = 16;
const double _searchIconSize = 20;
const double _searchTextSize = 16;
const double _searchLabelWidth = 94;

/// 검색창 영역과 [일정 공유] 사이 간격. 검색 실행 버튼으로 읽히지 않게 띄운다.
const double _searchToShareGap = AppSpacing.m;

enum _MapMenuAction { travelMode, wishlist, editTravel, deleteDay }

/// 지도 위 떠 있는 바: `‹` / 장소 검색 / [일정 공유] / `⋯`.
/// `⋯` 메뉴에서도 여행 모드와 여행 편집에 접근한다.
class MapTopBar extends StatelessWidget {
  const MapTopBar({
    super.key,
    required this.onBack,
    required this.onSearch,
    required this.onShare,
    this.onTravelMode,
    this.onWishlist,
    required this.onEditTravel,
    required this.onDeleteDay,
  });

  final VoidCallback onBack;
  final VoidCallback onSearch;
  final VoidCallback onShare;
  final VoidCallback? onTravelMode, onWishlist;
  final VoidCallback onEditTravel;

  /// 일차를 더 줄일 수 없으면 null(메뉴 항목이 비활성).
  final VoidCallback? onDeleteDay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final canDeleteDay = onDeleteDay != null;

    void onSelectMenu(_MapMenuAction action) {
      switch (action) {
        case _MapMenuAction.travelMode:
          onTravelMode?.call();
        case _MapMenuAction.wishlist:
          onWishlist?.call();
        case _MapMenuAction.editTravel:
          onEditTravel();
        case _MapMenuAction.deleteDay:
          onDeleteDay?.call();
      }
    }

    return FloatingSurface(
      height: AppSizes.floatingBarHeight,
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: const Icon(CupertinoIcons.chevron_back),
          ),
          Expanded(child: _SearchEntry(onSearch: onSearch)),
          const SizedBox(width: _searchToShareGap),
          _ShareItineraryButton(onPressed: onShare),
          PopupMenuButton<_MapMenuAction>(
            tooltip: l10n.more,
            icon: Icon(CupertinoIcons.ellipsis, color: colors.ink),
            onSelected: onSelectMenu,
            itemBuilder: (context) => [
              if (onTravelMode != null)
                PopupMenuItem(
                  value: _MapMenuAction.travelMode,
                  child: Text(l10n.goMode),
                ),
              if (onWishlist != null)
                PopupMenuItem(
                  value: _MapMenuAction.wishlist,
                  child: Text(l10n.wishTitle),
                ),
              PopupMenuItem(
                value: _MapMenuAction.editTravel,
                child: Text(l10n.editTravel),
              ),
              PopupMenuItem(
                value: _MapMenuAction.deleteDay,
                enabled: canDeleteDay,
                child: Text(
                  l10n.deleteDay,
                  style: TextStyle(
                    color: canDeleteDay ? colors.danger : colors.inkMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 돋보기와 "장소 검색" 자리 글자. 누르면 검색 화면을 연다.
class _SearchEntry extends StatelessWidget {
  const _SearchEntry({required this.onSearch});

  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    return Semantics(
      button: true,
      label: l10n.searchPlace,
      // 안쪽 탭 영역의 동작이 제외되므로 여기서 직접 연결한다.
      onTap: onSearch,
      excludeSemantics: true,
      child: Pressable(
        onTap: onSearch,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: SizedBox(
          height: AppSizes.touchTarget,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final icon = Icon(
                CupertinoIcons.search,
                size: _searchIconSize,
                color: colors.inkMuted,
              );
              final labelWidth = MediaQuery.textScalerOf(
                context,
              ).scale(_searchLabelWidth);
              if (constraints.maxWidth <
                  _searchIconSize + AppSpacing.s + labelWidth) {
                return Tooltip(
                  message: l10n.searchPlace,
                  child: Center(child: icon),
                );
              }
              return Row(
                children: [
                  icon,
                  const SizedBox(width: AppSpacing.s),
                  Expanded(
                    child: Text(
                      l10n.searchPlace,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.body.copyWith(
                        fontSize: _searchTextSize,
                        color: colors.inkMuted,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 아이콘과 라벨이 있는 작은 ink 알약. 보이는 높이 36, 터치 영역 48.
class _ShareItineraryButton extends StatelessWidget {
  const _ShareItineraryButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    if (MediaQuery.textScalerOf(context).scale(14) > 21) {
      return IconButton.filled(
        onPressed: onPressed,
        tooltip: l10n.shareItinerary,
        style: IconButton.styleFrom(
          backgroundColor: colors.ink,
          foregroundColor: colors.onInk,
        ),
        icon: const Icon(CupertinoIcons.share),
      );
    }

    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: colors.ink,
        foregroundColor: colors.onInk,
        minimumSize: const Size(0, _shareButtonHeight),
        maximumSize: const Size(double.infinity, _shareButtonHeight),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
        tapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
        textStyle: AppTextStyles.subStrong,
        iconSize: _shareIconSize,
        shape: const StadiumBorder(),
        elevation: 0,
      ),
      icon: const Icon(CupertinoIcons.share),
      label: Text(l10n.shareItinerary, maxLines: 1),
    );
  }
}
