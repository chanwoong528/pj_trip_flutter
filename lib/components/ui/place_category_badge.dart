import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/pill_chip.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/domain/place_category.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 분류 배지 지름과 그 안의 아이콘 크기.
const double kPlaceCategoryBadgeSize = 28;
const double _badgeIconSize = 16;
const double _chipIconSize = 16;

/// 분류마다 보여 줄 아이콘.
IconData placeCategoryIcon(PlaceCategory category) {
  return switch (category) {
    PlaceCategory.food => Icons.restaurant_rounded,
    PlaceCategory.drink => Icons.local_cafe_rounded,
    PlaceCategory.sight => Icons.photo_camera_rounded,
    PlaceCategory.stay => Icons.bed_rounded,
    PlaceCategory.shop => Icons.shopping_bag_rounded,
    PlaceCategory.move => Icons.train_rounded,
    PlaceCategory.etc => Icons.place_rounded,
  };
}

/// 사용자 분류가 없는 직접 핀의 아이콘.
const IconData _manualPinIcon = CupertinoIcons.pin_fill;

/// 분류 이름("먹거리").
String placeCategoryLabel(PlaceCategory category, AppLocalizations l10n) {
  return switch (category) {
    PlaceCategory.food => l10n.placeCategoryFood,
    PlaceCategory.drink => l10n.placeCategoryDrink,
    PlaceCategory.sight => l10n.placeCategorySight,
    PlaceCategory.stay => l10n.placeCategoryStay,
    PlaceCategory.shop => l10n.placeCategoryShop,
    PlaceCategory.move => l10n.placeCategoryMove,
    PlaceCategory.etc => l10n.placeCategoryEtc,
  };
}

/// 장소에 보여 줄 분류 이름. 자동이면 "자동 · 볼거리"처럼 붙인다([showsAuto]가 true일 때).
String placeViewCategoryLabel(
  PlaceView view,
  AppLocalizations l10n, {
  bool showsAuto = false,
}) {
  final label = placeCategoryLabel(view.displayCategory, l10n);
  if (!showsAuto || !view.isCategoryAutomatic) return label;
  return l10n.placeCategoryAuto(label);
}

/// 분류마다 쓰는 색. 목록 배지와 지도 마커가 같이 쓴다.
Color placeCategoryColor(PlaceCategory category) {
  return switch (category) {
    PlaceCategory.food => AppPalette.categoryFood,
    PlaceCategory.drink => AppPalette.categoryDrink,
    PlaceCategory.sight => AppPalette.categorySight,
    PlaceCategory.stay => AppPalette.categoryStay,
    PlaceCategory.shop => AppPalette.categoryShop,
    PlaceCategory.move => AppPalette.categoryMove,
    PlaceCategory.etc => AppPalette.categoryEtc,
  };
}

/// 분류 하나를 그릴 아이콘과 색.
class PlaceCategoryLook {
  const PlaceCategoryLook({required this.icon, required this.color});

  final IconData icon;
  final Color color;
}

/// 분류 모양. 분류를 고르지 않은 직접 핀이면 기타 색의 핀 아이콘.
/// 목록 배지와 지도 마커가 같은 규칙을 쓴다.
PlaceCategoryLook categoryLookFor(
  PlaceCategory category, {
  required bool showsPinIcon,
}) {
  if (showsPinIcon) {
    return const PlaceCategoryLook(
      icon: _manualPinIcon,
      color: AppPalette.categoryEtc,
    );
  }
  return PlaceCategoryLook(
    icon: placeCategoryIcon(category),
    color: placeCategoryColor(category),
  );
}

/// 장소의 분류 모양(사용자 분류 → 실시간 카카오 분류 → 기본).
PlaceCategoryLook placeViewCategoryLook(PlaceView view) {
  return categoryLookFor(view.displayCategory, showsPinIcon: view.showsPinIcon);
}

/// 분류 색으로 채운 작은 원에 흰 아이콘. 읽어 주는 글은 부모가 맡는다.
class PlaceCategoryBadge extends StatelessWidget {
  const PlaceCategoryBadge({super.key, required this.look});

  final PlaceCategoryLook look;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: kPlaceCategoryBadgeSize,
        height: kPlaceCategoryBadgeSize,
        decoration: BoxDecoration(color: look.color, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: Icon(look.icon, size: _badgeIconSize, color: AppPalette.white),
      ),
    );
  }
}

/// 분류 고르기 시트의 결과. [category]가 null이면 "자동으로 두기"다.
class PlaceCategoryChoice {
  const PlaceCategoryChoice(this.category);

  final PlaceCategory? category;
}

/// 분류 고르기 시트를 연다. 닫기만 하면 null.
Future<PlaceCategoryChoice?> showPlaceCategoryPicker(
  BuildContext context, {
  required PlaceCategory? selected,
}) {
  return showModalBottomSheet<PlaceCategoryChoice>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _PlaceCategoryPickerSheet(selected: selected),
  );
}

/// 맨 위 "자동으로 두기"와 분류 칩 7개. 고르면 바로 닫으며 결과를 돌려준다.
class _PlaceCategoryPickerSheet extends StatelessWidget {
  const _PlaceCategoryPickerSheet({required this.selected});

  /// 지금 사용자 분류. 자동이면 null.
  final PlaceCategory? selected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    void onChoose(PlaceCategory? category) {
      Navigator.pop(context, PlaceCategoryChoice(category));
    }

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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.placeCategoryPickerTitle,
                style: AppTextStyles.headline.copyWith(color: colors.ink),
              ),
            ),
            const SizedBox(height: AppSpacing.l),
            PillChip(
              label: l10n.placeCategoryKeepAuto,
              isSelected: selected == null,
              onSelected: () => onChoose(null),
            ),
            const SizedBox(height: AppSpacing.m),
            Wrap(
              spacing: AppSpacing.s,
              runSpacing: AppSpacing.s,
              children: [
                for (final category in PlaceCategory.values)
                  _CategoryChip(
                    category: category,
                    isSelected: selected == category,
                    onSelected: () => onChoose(category),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 아이콘이 붙은 분류 칩. 선택 상태는 [ChoiceChip]이 읽어 준다.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.category,
    required this.isSelected,
    required this.onSelected,
  });

  final PlaceCategory category;
  final bool isSelected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final foreground = isSelected ? colors.onInk : colors.inkSub;

    // 고르지 않은 칩은 아이콘을 분류 색으로 칠해 목록·지도와 같은 색을 미리 보여 준다.
    final iconColor = isSelected ? foreground : placeCategoryColor(category);

    return ChoiceChip(
      avatar: Icon(
        placeCategoryIcon(category),
        size: _chipIconSize,
        color: iconColor,
      ),
      label: Text(placeCategoryLabel(category, l10n)),
      labelStyle: AppTextStyles.body.copyWith(color: foreground),
      selected: isSelected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      color: WidgetStatePropertyAll(
        isSelected ? colors.ink : Colors.transparent,
      ),
      side: BorderSide(
        color: isSelected ? colors.ink : colors.lineStrong,
        width: 1.5,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}
