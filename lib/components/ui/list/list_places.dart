import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/place_status_chip.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 한 일차의 장소 목록. 드래그로 순서를 바꾸고, 탭하면 상세를 연다.
///
/// 저장값(이름·시각·메모·순서)으로 바로 그리고, 다시 찾은 상호·주소가 오면 채운다.
class ListPlaces extends StatelessWidget {
  const ListPlaces({
    super.key,
    required this.places,
    required this.onTapPlace,
    required this.onRemovePlace,
    required this.onReorder,
  });

  final List<PlaceView> places;
  final ValueChanged<PlaceView> onTapPlace;
  final ValueChanged<PlaceView> onRemovePlace;

  /// (이전 위치, 새 위치). 새 위치는 항목을 뺀 뒤의 인덱스다.
  final void Function(int oldIndex, int newIndex) onReorder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    if (places.isEmpty) {
      return Center(
        child: Text(
          l10n.noPlacesYet,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor),
        ),
      );
    }

    return ReorderableListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      buildDefaultDragHandles: false,
      itemCount: places.length,
      onReorderItem: (oldIndex, newIndex) {
        if (newIndex == oldIndex) return;
        onReorder(oldIndex, newIndex);
      },
      proxyDecorator: (child, index, animation) {
        return Material(
          elevation: 4,
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: child,
        );
      },
      itemBuilder: (context, index) {
        final place = places[index];
        return _PlaceTile(
          key: ValueKey(place.place.id),
          index: index,
          view: place,
          onTap: () => onTapPlace(place),
          onRemove: () => onRemovePlace(place),
        );
      },
    );
  }
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({
    super.key,
    required this.index,
    required this.view,
    required this.onTap,
    required this.onRemove,
  });

  final int index;
  final PlaceView view;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    final place = view.place;

    // 시간·메모가 있으면 그것을, 없으면 실시간 주소를 보조 줄에 보여준다.
    // 위치를 다시 연결해야 하면 그 안내가 먼저다.
    final detailParts = [
      if (place.visitTime != null) place.visitTime!,
      if (place.memo.isNotEmpty) place.memo,
    ];
    final subtitle = (() {
      if (view.status == PlaceStatus.unlinked) {
        return [l10n.relinkNeeded, ...detailParts].join(' · ');
      }
      if (detailParts.isNotEmpty) return detailParts.join(' · ');
      return view.liveAddress ?? '';
    })();

    // ListTile의 잉크 효과가 보이도록 배경은 Container가 아니라 Material로 칠한다.
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: theme.cardTheme.color,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.1)),
        ),
        child: ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 4,
          ),
          leading: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${index + 1}',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          title: Row(
            children: [
              Flexible(
                child: Text(
                  view.displayTitle(l10n.placeLabel),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              PlaceStatusChip(status: view.status),
            ],
          ),
          subtitle: subtitle.isEmpty
              ? null
              : Text(
                  subtitle,
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: onRemove,
                tooltip: l10n.delete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: theme.colorScheme.error,
                  size: 20,
                ),
              ),
              ReorderableDragStartListener(
                index: index,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    Icons.drag_handle_rounded,
                    color: theme.hintColor,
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
