import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:pj_trip/services/service_place.dart';
import 'package:pj_trip/store/current_places/pods_current_places.dart';

class ListPlaces extends HookConsumerWidget {
  const ListPlaces({super.key, required this.onRemovePlace});

  final Function(int) onRemovePlace;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentPlaces = ref.watch(currentPlacesProvider);

    if (currentPlaces.isEmpty) {
      return Center(
        child: Text(
          'No places added yet',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: Theme.of(context).hintColor),
        ),
      );
    }

    useEffect(() {
      final tempList = currentPlaces
          .asMap()
          .entries
          .map((entry) => entry.value.copyWith(placeOrder: entry.key))
          .toList();

      ServicePlace.updatePlaceOrder(tempList).then((_) {});
      return null;
    }, [currentPlaces]);

    void onReorder(int oldIndex, int newIndex) {
      if (oldIndex < newIndex) {
        newIndex -= 1;
      }
      ref
          .read(currentPlacesProvider.notifier)
          .removeCurrentPlaceByIndex(oldIndex);
      ref
          .read(currentPlacesProvider.notifier)
          .addCurrentPlaceByIndex(newIndex, currentPlaces[oldIndex]);
    }

    return ReorderableListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      onReorder: onReorder,
      proxyDecorator: (child, index, animation) {
        return Material(
          elevation: 4,
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: child,
        );
      },
      children: [
        for (int index = 0; index < currentPlaces.length; index++)
          Container(
            key: Key('${currentPlaces[index].id}'),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 4,
              ),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              title: Text(
                currentPlaces[index].placeName.replaceAll(
                  RegExp(r'<[^>]*>'),
                  '',
                ),
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () => onRemovePlace(currentPlaces[index].id),
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: Theme.of(context).colorScheme.error,
                      size: 20,
                    ),
                  ),
                  ReorderableDragStartListener(
                    index: index,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        Icons.drag_handle_rounded,
                        color: Theme.of(context).hintColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
