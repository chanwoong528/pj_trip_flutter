import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/photo/photo_actions.dart';
import 'package:pj_trip/components/ui/photo/photo_day.dart';
import 'package:pj_trip/components/ui/photo/photo_file_image.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:pj_trip/utils/safe_log.dart';

const _reviewGridColumns = 2;

/// 선택을 뺀 사진의 불투명도.
const double _unselectedPhotoOpacity = 0.45;

/// 격자 한 칸(화면 절반) 정도의 폭으로 디코드한다.
const _reviewDecodeWidth = 600;

/// 찍은 사진 선택 목록. 처음에는 모두 선택돼 있고, 선택한 것만 일차에 넣는다.
/// 뒤로 가도 선택은 초안에 남는다. 사진은 일차에만 속하므로 장소는 고르지 않는다.
class ScreenPhotoReview extends ConsumerStatefulWidget {
  const ScreenPhotoReview({super.key, required this.day});

  final PhotoDay day;

  @override
  ConsumerState<ScreenPhotoReview> createState() => _ScreenPhotoReviewState();
}

class _ScreenPhotoReviewState extends ConsumerState<ScreenPhotoReview> {
  bool _isBusy = false;

  Future<void> _runExclusively(Future<void> Function() action) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await action();
    } catch (error) {
      logErrorSafely('Photo review action failed', error);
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

  Future<void> _onToggle(ModelPhotoDraft draft) {
    return _runExclusively(
      () => ref
          .read(photoRepositoryProvider)
          .setDraftSelected(draft.id, isSelected: !draft.isSelected),
    );
  }

  Future<void> _onImportMore() {
    return _runExclusively(
      () => importDayPhotos(context, widget.day, review: true),
    );
  }

  Future<void> _onCommit(List<ModelPhotoDraft> drafts) {
    return _runExclusively(() async {
      final l10n = AppLocalizations.of(context);
      final result = await ref
          .read(photoRepositoryProvider)
          .commitReview(drafts);
      if (!mounted) return;

      final isAllSucceeded = result.succeeded == result.total;
      showAppSnackBar(
        context,
        isAllSucceeded
            ? l10n.photoSuccess(result.succeeded, widget.day.tripOrder)
            : l10n.photoPartial(result.total, result.succeeded),
      );
      if (isAllSucceeded) Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final day = widget.day;
    final l10n = AppLocalizations.of(context);
    final drafts =
        ref.watch(dayPhotoDraftsProvider(day.tripId)).valueOrNull ?? const [];
    final selectedCount = drafts.where((draft) => draft.isSelected).length;

    return PopScope(
      canPop: !_isBusy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.photoAdd),
          actions: [
            TextButton(
              onPressed: _isBusy ? null : _onImportMore,
              child: Text(l10n.photoMore),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: GridView.count(
                  crossAxisCount: _reviewGridColumns,
                  padding: const EdgeInsets.all(AppSpacing.screen),
                  mainAxisSpacing: AppSpacing.s,
                  crossAxisSpacing: AppSpacing.s,
                  children: [
                    for (final (index, draft) in drafts.indexed)
                      _ReviewTile(
                        key: ValueKey(draft.id),
                        draft: draft,
                        semanticLabel: l10n.photoLabel(
                          day.tripOrder,
                          index + 1,
                          drafts.length,
                        ),
                        isBusy: _isBusy,
                        onToggle: () => _onToggle(draft),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.screen),
                child: PrimaryButton(
                  label: l10n.photoConfirm(day.tripOrder, selectedCount),
                  onPressed: _isBusy || drafts.isEmpty
                      ? null
                      : () => _onCommit(drafts),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 선택 목록의 사진 한 장: 탭하면 선택이 바뀐다. 선택을 뺀 사진은 흐리게 보인다.
class _ReviewTile extends StatelessWidget {
  const _ReviewTile({
    super.key,
    required this.draft,
    required this.semanticLabel,
    required this.isBusy,
    required this.onToggle,
  });

  final ModelPhotoDraft draft;
  final String semanticLabel;
  final bool isBusy;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Semantics(
      button: true,
      selected: draft.isSelected,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.chip),
        child: Material(
          color: colors.bgDeep,
          child: InkWell(
            onTap: isBusy ? null : onToggle,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Opacity(
                  opacity: draft.isSelected ? 1 : _unselectedPhotoOpacity,
                  child: PhotoFileImage.cover(
                    relativePath: draft.filePath,
                    semanticLabel: semanticLabel,
                    decodeWidth: _reviewDecodeWidth,
                  ),
                ),
                Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    child: _SelectionBadge(isSelected: draft.isSelected),
                  ),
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
  static const Color _onBadge = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSelected ? colors.ink : _unselectedFill,
        border: Border.all(color: _onBadge, width: _borderWidth),
        boxShadow: const [BoxShadow(color: _shadow, blurRadius: _shadowBlur)],
      ),
      child: isSelected
          ? const Icon(Icons.check, size: _iconSize, color: _onBadge)
          : null,
    );
  }
}
