import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/photo/photo_actions.dart';
import 'package:pj_trip/components/ui/photo/photo_day.dart';
import 'package:pj_trip/components/ui/photo/photo_file_image.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 일차 사진 줄의 썸네일 크기.
const dayPhotoThumbnailSize = 72.0;

/// 일차 화면 장소 목록 아래의 사진 줄: "PHOTOS · N" 라벨과 가로 썸네일.
/// 사진이 없으면 그리지 않는다.
class DayPhotoStrip extends StatelessWidget {
  const DayPhotoStrip({super.key, required this.day, required this.photos});

  final PhotoDay day;
  final List<ModelPhoto> photos;

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    // 좌우 여백은 라벨과 목록 안쪽에 따로 준다. 썸네일이 화면 끝까지 스크롤되게 하려는 것이다.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: Text(
              l10n.photoStripLabel(photos.length),
              style: AppTextStyles.monoLabel.copyWith(color: colors.inkMuted),
            ),
          ),
          const SizedBox(height: AppSpacing.s),
          PhotoThumbnailRow(
            day: day,
            photos: photos,
            thumbnailSize: dayPhotoThumbnailSize,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
          ),
        ],
      ),
    );
  }
}

/// 가로 썸네일 줄. 탭하면 그 사진부터 보기 화면을 연다.
class PhotoThumbnailRow extends StatelessWidget {
  const PhotoThumbnailRow({
    super.key,
    required this.day,
    required this.photos,
    required this.thumbnailSize,
    this.padding = EdgeInsets.zero,
  });

  final PhotoDay day;
  final List<ModelPhoto> photos;
  final double thumbnailSize;

  /// 목록 안쪽 여백. 화면 끝까지 스크롤되게 하려면 바깥 Padding 대신 이것을 쓴다.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void onOpenPhoto(int index) => openPhotoViewer(context, day, photos, index);

    return SizedBox(
      height: thumbnailSize,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: photos.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
        itemBuilder: (context, index) {
          final photo = photos[index];
          return _PhotoThumbnailTile(
            key: ValueKey(photo.id),
            photo: photo,
            size: thumbnailSize,
            semanticLabel: l10n.photoLabel(
              day.tripOrder,
              index + 1,
              photos.length,
            ),
            onTap: () => onOpenPhoto(index),
          );
        },
      ),
    );
  }
}

/// 둥근 모서리 썸네일 한 칸. 잉크 효과가 보이도록 자체 Material을 둔다.
class _ThumbnailFrame extends StatelessWidget {
  const _ThumbnailFrame({
    required this.size,
    required this.semanticLabel,
    required this.onTap,
    required this.child,
  });

  final double size;
  final String semanticLabel;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.chip),
        child: Material(
          color: AppColors.of(context).bgDeep,
          child: InkWell(
            onTap: onTap,
            child: SizedBox.square(dimension: size, child: child),
          ),
        ),
      ),
    );
  }
}

class _PhotoThumbnailTile extends StatelessWidget {
  const _PhotoThumbnailTile({
    super.key,
    required this.photo,
    required this.size,
    required this.semanticLabel,
    required this.onTap,
  });

  final ModelPhoto photo;
  final double size;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _ThumbnailFrame(
      size: size,
      semanticLabel: semanticLabel,
      onTap: onTap,
      child: PhotoFileImage.thumbnail(
        relativePath: photo.filePath,
        semanticLabel: semanticLabel,
        size: size,
      ),
    );
  }
}
