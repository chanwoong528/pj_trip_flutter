import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/photo/photo_actions.dart';
import 'package:pj_trip/components/ui/photo/photo_day.dart';
import 'package:pj_trip/components/ui/photo/photo_file_image.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:pj_trip/utils/safe_log.dart';

/// 사진을 좌우로 넘기며 보고, 공유·일차에서 제거를 한다.
/// 상단은 `‹` / "1일차 · 2/6" / [사진 공유] / [일차에서 제거](휴지통).
/// 사진은 일차에 속하고, 같은 날의 장소를 개인 검색용으로 연결할 수 있다.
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

  String _name(int index) {
    final label = widget.day.trip.places[index].userGivenName?.trim() ?? '';
    return label.isEmpty
        ? AppLocalizations.of(context).placeLabel(index + 1)
        : label;
  }

  Future<void> _pickPlace() => _runExclusively(() async {
    final photo = _currentPhoto;
    final index = _currentIndex;
    final l = AppLocalizations.of(context);
    final places = widget.day.trip.places;
    final result = await showModalBottomSheet<({int? id})>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) => BotSheetFrame(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.l,
            AppSpacing.screen,
            AppSpacing.l,
          ),
          shrinkWrap: true,
          children: [
            Text(l.photoLinkPlace, style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.s),
            Text(
              l.photoPlaceHint,
              style: AppTextStyles.subRegular.copyWith(
                color: AppColors.of(sheet).inkSub,
              ),
            ),
            const SizedBox(height: AppSpacing.m),
            for (final (i, place) in places.indexed)
              ListTile(
                key: ValueKey('photo-tag-${place.id}'),
                contentPadding: EdgeInsets.zero,
                selected: photo.placeId == place.id,
                leading: Text('${i + 1}', style: AppTextStyles.headline),
                title: Text(_name(i)),
                trailing: photo.placeId == place.id
                    ? const Icon(CupertinoIcons.check_mark)
                    : null,
                onTap: () => Navigator.pop(sheet, (id: place.id)),
              ),
            if (photo.placeId != null)
              TextButton(
                key: const ValueKey('photo-untag'),
                onPressed: () => Navigator.pop(sheet, (id: null)),
                child: Text(l.photoUnlinkPlace),
              ),
          ],
        ),
      ),
    );
    if (!mounted || result == null || result.id == photo.placeId) return;
    final next = await ref
        .read(photoRepositoryProvider)
        .label(photo, result.id);
    if (mounted) setState(() => _photos[index] = next);
  });

  Future<void> _onShare() {
    return _runExclusively(() async {
      await sharePhotoSelection(context, widget.day, [_currentPhoto]);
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
    final labelIndex = day.trip.places.indexWhere(
      (p) => p.id == _currentPhoto.placeId,
    );

    return Scaffold(
      bottomNavigationBar: day.trip.places.isEmpty
          ? null
          : SafeArea(
              top: false,
              minimum: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screen,
                vertical: AppSpacing.s,
              ),
              child: TextButton.icon(
                key: const ValueKey('photo-tag'),
                onPressed: _isBusy ? null : _pickPlace,
                icon: Icon(
                  labelIndex < 0
                      ? CupertinoIcons.tag
                      : CupertinoIcons.location_solid,
                  size: 18,
                ),
                label: Text(
                  labelIndex < 0
                      ? l10n.photoLinkPlace
                      : l10n.photoPlaceNamed(_name(labelIndex)),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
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
