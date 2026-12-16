import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/dialog_edit_travel.dart';
import 'package:pj_trip/components/ui/photo/photo_actions.dart';
import 'package:pj_trip/components/ui/photo/photo_day.dart';
import 'package:pj_trip/components/ui/photo/photo_thumbnails.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:pj_trip/utils/safe_log.dart';

/// 글자 버튼 안쪽 좌우 여백. 버튼 글자를 화면 여백(20)에 맞출 때 덜어 낸다.
const double _textButtonInset = AppSpacing.m;

/// 일차 장소 목록 끝의 사진 섹션.
///
/// 머리("PHOTOS · N" + [공유] [사진 넣기]) → 복구 상태(고르지 않은 사진·사진첩 저장 실패) → 사진 줄.
/// 사진도 초안도 없으면 머리만 보여 준다.
class PhotoDayFooter extends ConsumerStatefulWidget {
  const PhotoDayFooter({super.key, required this.day, this.onJournal});

  final PhotoDay day;
  final VoidCallback? onJournal;

  @override
  ConsumerState<PhotoDayFooter> createState() => _PhotoDayFooterState();
}

class _PhotoDayFooterState extends ConsumerState<PhotoDayFooter> {
  bool _isBusy = false;

  Future<void> _runExclusively(Future<void> Function() action) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await action();
    } catch (error) {
      logErrorSafely('Photo footer action failed', error);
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

  @override
  Widget build(BuildContext context) {
    final day = widget.day;
    final photos =
        ref.watch(dayPhotosProvider(day.tripId)).valueOrNull ?? const [];
    final drafts =
        ref.watch(dayPhotoDraftsProvider(day.tripId)).valueOrNull ?? const [];
    final unsaved =
        ref.watch(dayUnsavedPhotosProvider(day.tripId)).valueOrNull ?? const [];
    final hasRecovery = drafts.isNotEmpty || unsaved.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PhotoSectionHeader(
            onJournal: _isBusy ? null : widget.onJournal,
            photoCount: photos.length,
            onSharePhotos: _isBusy
                ? null
                : () => openPhotoShare(context, day, photos),
            onAddPhotos: _isBusy
                ? null
                : () => _runExclusively(() => startAddPhotos(context, day)),
          ),
          if (hasRecovery)
            _PhotoRecoveryNotice(
              draftCount: drafts.length,
              unsavedCount: unsaved.length,
              isBusy: _isBusy,
              onResume: () =>
                  _runExclusively(() => openPhotoReview(context, day)),
              onRetry: () => _runExclusively(() => _retryGallery(unsaved)),
              onDiscard: () =>
                  _runExclusively(() => _discardDrafts(drafts, unsaved)),
            ),
          if (photos.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s),
              child: PhotoThumbnailRow(
                day: day,
                photos: photos,
                thumbnailSize: dayPhotoThumbnailSize,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screen,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _retryGallery(List<ModelPhotoDraft> unsaved) async {
    final repository = ref.read(photoRepositoryProvider);
    for (final draft in unsaved) {
      await repository.saveGallery(draft, isRetry: true);
    }
  }

  /// 사진첩에 원본이 있는 초안은 바로 버린다. 사진첩에 없는 원본은 영구히 사라지므로
  /// 따로 확인을 받은 뒤에만 지운다.
  Future<void> _discardDrafts(
    List<ModelPhotoDraft> drafts,
    List<ModelPhotoDraft> unsaved,
  ) async {
    final repository = ref.read(photoRepositoryProvider);
    final safeDrafts = drafts.where((draft) => !draft.galleryState.isUnsaved);
    for (final draft in safeDrafts) {
      await repository.discard(draft);
    }
    if (unsaved.isEmpty || !mounted) return;

    final isConfirmed = await showDeleteConfirmDialog(
      context,
      message: AppLocalizations.of(
        context,
      ).photoDiscardUnsavedPrompt(unsaved.length),
    );
    if (!isConfirmed) return;
    for (final draft in unsaved) {
      await repository.deleteUnsavedOriginal(draft);
    }
  }
}

/// 확정 사진이 있을 때만 [공유]를 표시한다. 큰 글자에서는 버튼이 다음 줄로 흐른다.
class _PhotoSectionHeader extends StatelessWidget {
  const _PhotoSectionHeader({
    required this.onJournal,
    required this.photoCount,
    required this.onSharePhotos,
    required this.onAddPhotos,
  });

  final int photoCount;
  final VoidCallback? onJournal;
  final VoidCallback? onSharePhotos;
  final VoidCallback? onAddPhotos;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final label = photoCount > 0
        ? l10n.photoStripLabel(photoCount)
        : l10n.photoSectionLabel;
    final width = MediaQuery.sizeOf(context).width;
    final scaler = MediaQuery.textScalerOf(context);
    final compact = photoCount > 0 && onJournal != null;
    final inset = compact ? AppSpacing.s : _textButtonInset;

    Widget action({
      required IconData icon,
      required String text,
      required VoidCallback? onPressed,
      required double minLabelWidth,
      String? tooltip,
    }) {
      if (width < scaler.scale(minLabelWidth)) {
        return IconButton(
          onPressed: onPressed,
          tooltip: tooltip ?? text,
          icon: Icon(icon),
        );
      }
      final button = TextButton.icon(
        onPressed: onPressed,
        style: compact
            ? TextButton.styleFrom(
                padding: EdgeInsets.all(inset),
                textStyle: AppTextStyles.subStrong,
              )
            : null,
        icon: Icon(icon),
        label: Text(text),
      );
      return tooltip == null
          ? button
          : Tooltip(message: tooltip, child: button);
    }

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.screen,
        right: AppSpacing.screen - inset,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            header: true,
            child: Text(
              label,
              style: AppTextStyles.monoLabel.copyWith(color: colors.inkMuted),
            ),
          ),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (onJournal != null)
                action(
                  icon: CupertinoIcons.book,
                  text: l10n.journalShort,
                  tooltip: l10n.journalName,
                  onPressed: onJournal,
                  minLabelWidth: 350,
                ),
              if (photoCount > 0)
                action(
                  icon: CupertinoIcons.share,
                  text: l10n.share,
                  tooltip: l10n.photoShareTitle,
                  onPressed: onSharePhotos,
                  minLabelWidth: 220,
                ),
              action(
                icon: CupertinoIcons.camera,
                text: l10n.photoAdd,
                onPressed: onAddPhotos,
                minLabelWidth: 245,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 머리 바로 아래 복구 상태: 상황 문장과 라벨 버튼([이어서 고르기] [다시 시도] [버리기]).
class _PhotoRecoveryNotice extends StatelessWidget {
  const _PhotoRecoveryNotice({
    required this.draftCount,
    required this.unsavedCount,
    required this.isBusy,
    required this.onResume,
    required this.onRetry,
    required this.onDiscard,
  });

  final int draftCount;
  final int unsavedCount;
  final bool isBusy;
  final VoidCallback onResume;
  final VoidCallback onRetry;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final messageStyle = AppTextStyles.sub.copyWith(color: colors.inkSub);

    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.screen,
        right: AppSpacing.screen,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (draftCount > 0)
            Text(l10n.photoDraftPending(draftCount), style: messageStyle),
          if (unsavedCount > 0)
            Text(l10n.photoUnsavedPending(unsavedCount), style: messageStyle),
          // 첫 버튼의 글자를 문장 시작선에 맞춘다.
          Transform.translate(
            offset: const Offset(-_textButtonInset, 0),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (draftCount > 0)
                  TextButton(
                    onPressed: isBusy ? null : onResume,
                    child: Text(l10n.photoResumeShort),
                  ),
                if (unsavedCount > 0)
                  TextButton(
                    onPressed: isBusy ? null : onRetry,
                    child: Text(l10n.retry),
                  ),
                TextButton(
                  onPressed: isBusy ? null : onDiscard,
                  style: TextButton.styleFrom(foregroundColor: colors.inkSub),
                  child: Text(l10n.photoDiscardShort),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
