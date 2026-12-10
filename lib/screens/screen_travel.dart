import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:pj_trip/components/map/trip_map.dart';
import 'package:pj_trip/components/ui/custom_text_field.dart';
import 'package:pj_trip/components/ui/start_date_field.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/map_view_model.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_map.dart';
import 'package:pj_trip/services/service_search.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:pj_trip/utils/camera_math.dart';
import 'package:pj_trip/utils/geo.dart';
import 'package:pj_trip/utils/safe_log.dart';

// 여행지를 고르기 전에 지도가 보여줄 기본 위치(서울).
const double _defaultLat = 37.5665;
const double _defaultLng = 126.9780;

const double _searchResultsMaxHeight = 250;

/// 여행 만들기: 여행지(도시)를 검색해 고르고, 이름·기간·시작일을 입력한다.
class ScreenTravelHook extends HookConsumerWidget {
  const ScreenTravelHook({super.key, this.presetDestination});

  /// 홈 캐러셀에서 도시를 골라 들어온 경우 미리 선택된 여행지.
  final PlaceCandidate? presetDestination;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final serviceSearch = useMemoized(ServiceSearch.new);

    final destination = useState<PlaceCandidate?>(presetDestination);
    final searchController = useTextEditingController();
    final travelNameController = useTextEditingController(
      text: presetDestination?.title ?? '',
    );
    final daysController = useTextEditingController();
    final startDate = useState<DateTime?>(null);
    final searchResults = useState<List<PlaceCandidate>>([]);
    final isSearching = useState(false);
    final isSaving = useState(false);

    void showMessage(String message, {bool isError = false}) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : null,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    // Nominatim 정책상 타이핑마다가 아니라 검색을 제출했을 때만 호출한다.
    Future<void> onSearchCity() async {
      final query = searchController.text.trim();
      if (query.isEmpty) return;

      FocusManager.instance.primaryFocus?.unfocus();
      isSearching.value = true;
      try {
        final results = await serviceSearch.searchCity(
          query,
          languageCode: Localizations.localeOf(context).languageCode,
        );
        if (!context.mounted) return;
        searchResults.value = results;
        if (results.isEmpty) showMessage(l10n.noSearchResults);
      } on SearchException catch (error) {
        debugPrint('City search failed: $error');
        showMessage(l10n.searchFailed, isError: true);
      } finally {
        if (context.mounted) isSearching.value = false;
      }
    }

    void onSelectCity(PlaceCandidate city) {
      destination.value = city;
      searchResults.value = [];
      travelNameController.text = city.title;
    }

    Future<void> onCreateTravel() async {
      final selectedDestination = destination.value;
      final travelName = travelNameController.text.trim();
      final dayCount = int.tryParse(daysController.text.trim());

      if (selectedDestination == null ||
          travelName.isEmpty ||
          dayCount == null) {
        showMessage(l10n.enterInfo, isError: true);
        return;
      }
      final isDayCountInRange =
          dayCount >= minTripDays && dayCount <= maxTripDays;
      if (!isDayCountInRange) {
        showMessage(l10n.invalidDays(minTripDays, maxTripDays), isError: true);
        return;
      }

      isSaving.value = true;
      try {
        final travelId = await ref
            .read(travelRepositoryProvider)
            .createTravel(
              travelName: travelName,
              destination: selectedDestination,
              dayCount: dayCount,
              startDate: startDate.value,
            );
        await ref.read(currentTravelProvider.notifier).selectById(travelId);
        if (!context.mounted) return;

        showMessage(l10n.successCreate);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ScreenMapHook()),
        );
      } catch (error) {
        logErrorSafely('Failed to create travel', error);
        showMessage(l10n.errorOccurred, isError: true);
        if (context.mounted) isSaving.value = false;
      }
    }

    final selectedDestination = destination.value;
    final mapLat = selectedDestination?.lat ?? _defaultLat;
    final mapLng = selectedDestination?.lng ?? _defaultLng;
    // 여행지가 바뀔 때만 새 카메라 명령을 만든다(리빌드마다 지도가 움직이지 않도록).
    final camera = useMemoized(
      () => MapCamera(lat: mapLat, lng: mapLng, zoom: cityZoom),
      [mapLat, mapLng],
    );
    final searchedMarker = useMemoized(
      () => selectedDestination == null
          ? null
          : SearchedMarker.fromCandidate(selectedDestination),
      [selectedDestination],
    );

    final cardShadow = [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.1),
        blurRadius: 20,
        offset: const Offset(0, 4),
      ),
    ];

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: CircleAvatar(
            backgroundColor: theme.cardColor,
            child: BackButton(color: theme.iconTheme.color),
          ),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: TripMap(
              isKorea: isInKorea(mapLat, mapLng),
              camera: camera,
              searchedMarker: searchedMarker,
            ),
          ),

          // 여행지 검색
          Positioned(
            top: MediaQuery.paddingOf(context).top + kToolbarHeight + 8,
            left: 20,
            right: 20,
            child: Column(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: cardShadow,
                  ),
                  child: CustomTextField(
                    controller: searchController,
                    hintText: l10n.whereTo,
                    prefixIcon: Icons.search_rounded,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => onSearchCity(),
                    suffixIcon: isSearching.value
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : IconButton(
                            onPressed: onSearchCity,
                            tooltip: l10n.whereTo,
                            icon: const Icon(Icons.arrow_forward_rounded),
                          ),
                  ),
                ),
                if (searchResults.value.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    constraints: const BoxConstraints(
                      maxHeight: _searchResultsMaxHeight,
                    ),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: cardShadow,
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: ListView.separated(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        itemCount: searchResults.value.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final city = searchResults.value[index];
                          return ListTile(
                            leading: Icon(
                              Icons.location_on_outlined,
                              color: theme.primaryColor,
                            ),
                            title: Text(city.title),
                            subtitle: city.address.isEmpty
                                ? null
                                : Text(
                                    city.address,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                            onTap: () => onSelectCity(city),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // 여행 정보 입력
          if (selectedDestination != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  24,
                  24,
                  24,
                  24 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(32),
                  ),
                  boxShadow: cardShadow,
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedDestination.title,
                        style: theme.textTheme.titleLarge,
                      ),
                      if (selectedDestination.address.isNotEmpty)
                        Text(
                          selectedDestination.address,
                          style: theme.textTheme.bodySmall,
                        ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        controller: travelNameController,
                        hintText: l10n.tripNameLabel,
                        prefixIcon: Icons.edit_outlined,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: daysController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        style: theme.textTheme.bodyMedium,
                        decoration: InputDecoration(
                          hintText: l10n.howManyDays,
                          prefixIcon: Icon(
                            Icons.calendar_today_rounded,
                            color: theme.hintColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      StartDateField(
                        date: startDate.value,
                        onChanged: (date) => startDate.value = date,
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: isSaving.value ? null : onCreateTravel,
                          child: isSaving.value
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(l10n.createTrip),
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
