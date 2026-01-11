import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

import 'package:pj_trip/components/map/map_google.dart';
import 'package:pj_trip/components/map/map_naver_hook.dart';
import 'package:pj_trip/components/ui/custom_text_field.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/service_db.dart';
import 'package:pj_trip/domain/location.dart';
import 'package:pj_trip/screens/screen_map.dart';
import 'package:pj_trip/services/service_search.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/pods_camera.dart';
import 'package:pj_trip/store/pods_searched_marker.dart';
import 'package:pj_trip/utils/camera_math.dart';

class ScreenTravelHook extends HookConsumerWidget {
  final String? travelName;
  final double? initialLat;
  final double? initialLng;

  const ScreenTravelHook({
    super.key,
    this.travelName,
    this.initialLat,
    this.initialLng,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final serviceSearch = ServiceSearch();
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final travelNameController = useTextEditingController();
    final daysController = useTextEditingController();

    final searchResults = useState<List<Location>>([]);

    final targetLocation = useState<Location>(
      Location(address: '', title: '', lng: 126.9780, lat: 37.5665),
    );
    final isLoading = useState<bool>(false);
    final debounceTimer = useRef<Timer?>(null);

    Future<void> searchPlace(String query) async {
      if (query.isEmpty) {
        searchResults.value = [];
        return;
      }

      debounceTimer.value?.cancel();
      debounceTimer.value = Timer(const Duration(milliseconds: 800), () async {
        if (query.isNotEmpty) {
          try {
            final results = await serviceSearch.searchPlaceNominatim(query);
            searchResults.value = results;
          } catch (e) {
            debugPrint('Search error: $e');
          }
        }
      });
    }

    void onTapSearchedCity(Location place) {
      targetLocation.value = place;
      searchResults.value = [];
      FocusManager.instance.primaryFocus?.unfocus();

      ref
          .read(cameraProvider.notifier)
          .setCameraLocation(place.lat.toDouble(), place.lng.toDouble());

      ref
          .read(markerProvider.notifier)
          .setMarkerLocation(
            place.lat.toDouble(),
            place.lng.toDouble(),
            'searched_marker',
            place.title,
          );
    }

    Future<void> addTravelToDB() async {
      if (travelNameController.text.isEmpty || daysController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.enterInfo),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      isLoading.value = true;
      try {
        final database = await ServiceDB.getDatabase();

        final travelId = await database.insert('travel', {
          'travelName': travelNameController.text,
          'placeName': targetLocation.value.title,
          'lat': targetLocation.value.lat,
          'lng': targetLocation.value.lng,
          'boundsHighLongitude':
              targetLocation.value.boundingbox?.highLongitude,
          'boundsHighLatitude': targetLocation.value.boundingbox?.highLatitude,
          'boundsLowLongitude': targetLocation.value.boundingbox?.lowLongitude,
          'boundsLowLatitude': targetLocation.value.boundingbox?.lowLatitude,
        });

        final batch = database.batch();
        final days = int.tryParse(daysController.text) ?? 1;
        for (int i = 0; i < days; i++) {
          batch.insert('trip', {
            'travelId': travelId,
            'tripName': '${travelNameController.text} Day ${i + 1}',
            'tripOrder': i + 1,
          });
        }
        await batch.commit();

        final trips = await database.query(
          'trip',
          where: 'travelId = ?',
          whereArgs: [travelId],
        );

        final targetTravel = ModelTravel(
          id: travelId,
          travelName: travelNameController.text,
          placeName: targetLocation.value.title,
          lat: targetLocation.value.lat,
          lng: targetLocation.value.lng,
          bounds: Bounds(
            highLatitude: targetLocation.value.boundingbox?.highLatitude ?? 0.0,
            lowLatitude: targetLocation.value.boundingbox?.lowLatitude ?? 0.0,
            highLongitude:
                targetLocation.value.boundingbox?.highLongitude ?? 0.0,
            lowLongitude: targetLocation.value.boundingbox?.lowLongitude ?? 0.0,
          ),
          trips: trips
              .map(
                (e) => ModelTrip(
                  id: e['id'] as int,
                  travelId: e['travelId'] as int,
                  tripName: e['tripName'] as String,
                  tripOrder: e['tripOrder'] as num,
                ),
              )
              .toList(),
        );

        ref.read(currentTravelProvider.notifier).setCurrentTravel(targetTravel);

        if (context.mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const ScreenMapHook()),
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.successCreate),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (e) {
        debugPrint('DB Error: $e');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      } finally {
        isLoading.value = false;
      }
    }

    useEffect(() {
      if (initialLat != null && initialLng != null && travelName != null) {
        // If we have precise coordinates, use them immediately
        final place = Location(
          address: '', // Address will be fetched asynchronously or left empty
          title: travelName!,
          lat: initialLat!,
          lng: initialLng!,
        );
        targetLocation.value = place;
        travelNameController.text = travelName!;

        // Immediate camera update
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref
              .read(cameraProvider.notifier)
              .setCameraLocation(initialLat!, initialLng!);
        });
      } else if (travelName != null) {
        // Fallback to name-based search if no coordinates
        travelNameController.text = travelName!;
        searchPlace(travelName!);
      }
      return null;
    }, [travelName, initialLat, initialLng]);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.only(left: 16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 8,
              ),
            ],
          ),
          child: IconButton(
            icon: Icon(Icons.arrow_back, color: theme.iconTheme.color),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      body: Stack(
        children: [
          // Map Background
          Positioned.fill(
            child: isLocationInKorea(targetLocation.value)
                ? MapNaverHook(
                    initialCamera: CameraModel(
                      lat: targetLocation.value.lat.toDouble(),
                      lng: targetLocation.value.lng.toDouble(),
                      zoom: 12,
                    ),
                  )
                : MapGoogleHook(
                    initialCamera: CameraModel(
                      lat: targetLocation.value.lat.toDouble(),
                      lng: targetLocation.value.lng.toDouble(),
                      zoom: 12,
                    ),
                  ),
          ),

          // Search Card
          Positioned(
            top: 100,
            left: 20,
            right: 20,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(5),
                  child: CustomTextField(
                    controller: travelNameController,
                    hintText: l10n.whereTo,
                    prefixIcon: Icons.search_rounded,
                    onChanged: searchPlace,
                  ),
                ),
                if (searchResults.value.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 20,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    constraints: const BoxConstraints(maxHeight: 250),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: ListView.separated(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        itemCount: searchResults.value.length,
                        separatorBuilder: (context, index) => Divider(
                          height: 1,
                          color: theme.dividerColor.withValues(alpha: 0.1),
                        ),
                        itemBuilder: (context, index) {
                          final item = searchResults.value[index];
                          return ListTile(
                            leading: Icon(
                              Icons.location_on_outlined,
                              color: theme.primaryColor,
                            ),
                            title: Text(
                              item.title.isNotEmpty ? item.title : 'Unknown',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              item.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                            onTap: () => onTapSearchedCity(item),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Bottom Sheet for Details
          if (targetLocation.value.title.isNotEmpty)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(32),
                    topRight: Radius.circular(32),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 20,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        targetLocation.value.title,
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        targetLocation.value.address,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 24),
                      CustomTextField(
                        controller: daysController,
                        hintText: l10n.howManyDays,
                        prefixIcon: Icons.calendar_today_rounded,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: isLoading.value ? null : addTravelToDB,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          child: isLoading.value
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  l10n.createTrip,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: Colors.white,
                                    fontSize: 16,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
