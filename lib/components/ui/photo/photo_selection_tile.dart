import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/photo/photo_file_image.dart';
import 'package:pj_trip/constant/app_theme.dart';

/// 선택을 뺀 사진의 불투명도.
const double _unselectedPhotoOpacity = 0.45;

/// 격자 한 칸(화면 절반) 정도의 폭으로 디코드한다.
const _tileDecodeWidth = 600;

/// 선택 목록의 사진 한 장. 탭하면 선택이 바뀐다. 선택을 뺀 사진은 흐리게 보인다.
class PhotoSelectionTile extends StatelessWidget {
  const PhotoSelectionTile({
    super.key,
    required this.relativePath,
    required this.isSelected,
    required this.semanticLabel,
    required this.onToggle,
    this.showFullPhoto = false,
  });

  final String relativePath;
  final bool isSelected;
  final String semanticLabel;
  final VoidCallback? onToggle;
  final bool showFullPhoto;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Semantics(
      excludeSemantics: true,
      label: semanticLabel,
      button: true,
      enabled: onToggle != null,
      onTap: onToggle,
      selected: isSelected,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.chip),
        child: Material(
          color: colors.bgDeep,
          child: InkWell(
            onTap: onToggle,
            child: Stack(
              fit: showFullPhoto ? StackFit.passthrough : StackFit.expand,
              children: [
                Opacity(
                  opacity: isSelected ? 1 : _unselectedPhotoOpacity,
                  child: showFullPhoto
                      ? PhotoFileImage.full(
                          relativePath: relativePath,
                          semanticLabel: semanticLabel,
                        )
                      : PhotoFileImage.cover(
                          relativePath: relativePath,
                          semanticLabel: semanticLabel,
                          decodeWidth: _tileDecodeWidth,
                        ),
                ),
                Positioned(
                  top: AppSpacing.xs,
                  right: AppSpacing.xs,
                  child: _SelectionBadge(isSelected: isSelected),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 사진 위 선택 표시. 사진 색과 상관없이 보이도록 흰 테두리와 그림자를 둔다.
class _SelectionBadge extends StatelessWidget {
  const _SelectionBadge({required this.isSelected});

  final bool isSelected;

  static const double _size = 26;
  static const double _borderWidth = 2;
  static const double _iconSize = 16;
  static const double _shadowBlur = 4;
  static const Color _unselectedFill = Color(0x66000000);
  static const Color _shadow = Color(0x40000000);
  static const Color _borderColor = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSelected ? colors.ink : _unselectedFill,
        border: Border.all(color: _borderColor, width: _borderWidth),
        boxShadow: const [BoxShadow(color: _shadow, blurRadius: _shadowBlur)],
      ),
      child: isSelected
          ? Icon(Icons.check, size: _iconSize, color: colors.onInk)
          : null,
    );
  }
}
