import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/photo/photo_day.dart';
import 'package:pj_trip/components/ui/photo/photo_file_image.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:pj_trip/utils/safe_log.dart';
import 'package:pj_trip/utils/trip_label.dart';

const _jpegMimeType = 'image/jpeg';

/// 사진을 좌우로 넘기며 보고, 공유·일차에서 제거를 한다.
/// 상단은 `‹` / "1일차 · 2/6" / [사진 공유] / [일차에서 제거](휴지통).
/// 사진은 일차에만 속하므로 장소는 보여 주지 않는다.
class ScreenPhotoViewer extends ConsumerStatefulWidget {
  const ScreenPhotoViewer({
    super.key,
    required this.day,
    required this.photos,
    required this.initialIndex,
  });

  final PhotoDay day;
  final List<ModelPhoto> photos;
  final int initialIndex;

  @override
  ConsumerState<ScreenPhotoViewer> createState() => _ScreenPhotoViewerState();
}

class _ScreenPhotoViewerState extends ConsumerState<ScreenPhotoViewer> {
  late final List<ModelPhoto> _photos = [...widget.photos];
  late int _currentIndex = widget.initialIndex;
  late final PageController _pageController = PageController(
    initialPage: widget.initialIndex,
  );
  bool _isBusy = false;

  ModelPhoto get _currentPhoto => _photos[_currentIndex];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _runExclusively(Future<void> Function() action) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await action();
    } catch (error) {
      logErrorSafely('Photo viewer action failed', error);
      if (mounted) {
        showAppSnackBar(
          context,
          AppLocalizations.of(context).photoError,
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        invalidatePhotoProviders(ref.invalidate);
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _onShare() {
    return _runExclusively(() async {
      final shareOrigin = globalRectOf(context);
      final photoFile = await ref
          .read(photoRepositoryProvider)
          .file(_currentPhoto.filePath);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(photoFile.path, mimeType: _jpegMimeType)],
          sharePositionOrigin: shareOrigin,
        ),
      );
    });
  }

  Future<void> _onRemove() {
    return _runExclusively(() async {
      final isConfirmed = await _confirmRemove();
      if (!isConfirmed) return;

      await ref.read(photoRepositoryProvider).remove(_currentPhoto);
      if (!mounted) return;
      _photos.removeAt(_currentIndex);
      if (_photos.isEmpty) {
        Navigator.pop(context);
        return;
      }
      _currentIndex = _currentIndex.clamp(0, _photos.length - 1);
      _pageController.jumpToPage(_currentIndex);
    });
  }

  Future<bool> _confirmRemove() async {
    final l10n = AppLocalizations.of(context);
    final isConfirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(
          l10n.photoRemovePrompt,
          style: AppTextStyles.headline.copyWith(
            color: AppColors.of(dialogContext).ink,
          ),
        ),
        actions: [
          DialogButtonRow(
            cancelLabel: l10n.cancel,
            onCancel: () => Navigator.pop(dialogContext, false),
            confirmLabel: l10n.photoRemove,
            onConfirm: () => Navigator.pop(dialogContext, true),
            isDanger: true,
          ),
        ],
      ),
    );
    return isConfirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    if (_photos.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final day = widget.day;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.photoViewerTitle(
            day.tripOrder,
            _currentIndex + 1,
            _photos.length,
          ),
        ),
        actions: [
          IconButton(
            tooltip: l10n.photoShare,
            onPressed: _isBusy ? null : _onShare,
            icon: const Icon(CupertinoIcons.share),
          ),
          // 툴팁이 접근성 이름("일차에서 제거")도 된다.
          IconButton(
            tooltip: l10n.photoRemove,
            onPressed: _isBusy ? null : _onRemove,
            icon: const Icon(CupertinoIcons.trash),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: PageView.builder(
          controller: _pageController,
          itemCount: _photos.length,
          physics: _isBusy ? const NeverScrollableScrollPhysics() : null,
          onPageChanged: (index) => setState(() => _currentIndex = index),
          itemBuilder: (context, index) => PhotoFileImage.full(
            key: ValueKey(_photos[index].id),
            relativePath: _photos[index].filePath,
            semanticLabel: l10n.photoLabel(
              day.tripOrder,
              index + 1,
              _photos.length,
            ),
          ),
        ),
      ),
    );
  }
}
