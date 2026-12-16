import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/photo/photo_actions.dart';
import 'package:pj_trip/components/ui/photo/photo_day.dart';
import 'package:pj_trip/components/ui/photo/photo_selection_tile.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/db/photo_repository.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/safe_log.dart';

/// 이 화면을 열 때 보였던 일차 사진만 대상으로 삼는다.
/// 선택을 바꿔도 일차 사진이나 촬영 초안은 바뀌지 않는다.
class ScreenPhotoShare extends StatefulWidget {
  const ScreenPhotoShare({super.key, required this.day, required this.photos});

  final PhotoDay day;
  final List<ModelPhoto> photos;

  @override
  State<ScreenPhotoShare> createState() => _ScreenPhotoShareState();
}

class _ScreenPhotoShareState extends State<ScreenPhotoShare> {
  late final _photos = widget.photos
      .where((photo) => photo.tripId == widget.day.tripId)
      .toList(growable: false);
  final _excluded = <String>{};
  bool _isSharing = false;

  void _toggle(String id) {
    setState(() {
      if (!_excluded.add(id)) _excluded.remove(id);
    });
  }

  void _toggleAll() {
    setState(() {
      if (_excluded.isEmpty) {
        _excluded.addAll(_photos.map((photo) => photo.id));
      } else {
        _excluded.clear();
      }
    });
  }

  Future<void> _share(BuildContext button) async {
    if (_isSharing) return;
    final selected = [
      for (final photo in _photos)
        if (!_excluded.contains(photo.id)) photo,
    ];
    if (selected.isEmpty) return;
    setState(() => _isSharing = true);
    try {
      final shared = await sharePhotoSelection(button, widget.day, selected);
      if (shared && mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    } on PhotoShareUnavailable catch (error) {
      if (!mounted) return;
      final index = _photos.indexWhere((photo) => photo.id == error.photoId);
      showAppSnackBar(
        context,
        AppLocalizations.of(context).photoShareMissing(index + 1),
        isError: true,
      );
    } catch (error) {
      logErrorSafely('Failed to share day photos', error);
      if (mounted) {
        showAppSnackBar(
          context,
          AppLocalizations.of(context).photoShareError,
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Widget _photoSelection(AppLocalizations l10n) {
    const padding = EdgeInsets.symmetric(
      horizontal: AppSpacing.screen,
      vertical: AppSpacing.s,
    );
    final single = _photos.length == 1;
    Widget tile(int index) {
      final photo = _photos[index];
      return PhotoSelectionTile(
        key: ValueKey(photo.id),
        relativePath: photo.filePath,
        showFullPhoto: single,
        isSelected: !_excluded.contains(photo.id),
        semanticLabel: l10n.photoLabel(
          widget.day.tripOrder,
          index + 1,
          _photos.length,
        ),
        onToggle: _isSharing ? null : () => _toggle(photo.id),
      );
    }

    if (single) {
      return Padding(
        padding: padding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSizes.touchTarget,
              minHeight: AppSizes.touchTarget,
            ),
            child: tile(0),
          ),
        ),
      );
    }
    return GridView.builder(
      padding: padding,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 210,
        mainAxisSpacing: AppSpacing.s,
        crossAxisSpacing: AppSpacing.s,
      ),
      itemCount: _photos.length,
      itemBuilder: (context, index) => tile(index),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final day = widget.day;
    final count = _photos.length - _excluded.length;

    return PopScope(
      canPop: !_isSharing,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.photoShareTitle)),
        body: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  left: AppSpacing.screen,
                  right: AppSpacing.screen - AppSpacing.m,
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        day.headline(l10n),
                        style: AppTextStyles.headline,
                      ),
                    ),
                    TextButton(
                      onPressed: _isSharing ? null : _toggleAll,
                      child: Text(
                        _excluded.isEmpty
                            ? l10n.photoDeselectAll
                            : l10n.photoSelectAll,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: _photoSelection(l10n)),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.screen),
                child: Builder(
                  builder: (button) => PrimaryButton(
                    label: l10n.photoShareCount(count),
                    icon: CupertinoIcons.share,
                    isLoading: _isSharing,
                    onPressed: count == 0 ? null : () => _share(button),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
