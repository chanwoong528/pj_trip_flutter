import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:pj_trip/components/map/trip_map.dart';
import 'package:pj_trip/components/ui/bot_sheet_place_detail.dart';
import 'package:pj_trip/components/ui/bot_sheet_save_place.dart';
import 'package:pj_trip/components/ui/bot_sheet_searched_places.dart';
import 'package:pj_trip/components/ui/dialog_edit_travel.dart';
import 'package:pj_trip/components/ui/list/list_places.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/map_pin.dart';
import 'package:pj_trip/domain/map_view_model.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_manual_pin.dart';
import 'package:pj_trip/screens/screen_search.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';
import 'package:pj_trip/services/service_navigation.dart';
import 'package:pj_trip/services/service_search.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/pods_place_view.dart';
import 'package:pj_trip/utils/camera_math.dart';
import 'package:pj_trip/utils/guarded_save.dart';
import 'package:pj_trip/utils/trip_label.dart';
import 'package:pj_trip/utils/safe_log.dart';

const double _panelCollapsedHeightFraction = 0.25;
const double _panelExpandedHeightFraction = 0.45;
const Duration _panelResizeDuration = Duration(milliseconds: 150);

// 일차가 이보다 많으면 탭을 가로 스크롤로 바꾼다.
const int _maxFixedTabCount = 4;

enum _MapMenuAction { editTravel, manualPin, addDay, deleteDay }

/// 지도 위 검색 바 높이와 그 아래 안내(배지)의 간격.
const double _searchBarHeight = 50;
const double _searchBarTopGap = 10;
const double _badgeGap = 8;

class ScreenMapHook extends ConsumerWidget {
  const ScreenMapHook({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final travel = ref.watch(currentTravelProvider);

    final hasTrips = travel != null && travel.trips.isNotEmpty;
    return hasTrips ? _TravelMapView(travel: travel) : const _NoTravelView();
  }
}

class _NoTravelView extends StatelessWidget {
  const _NoTravelView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(child: Text(AppLocalizations.of(context).noTravelInfo)),
    );
  }
}

/// 장소를 다시 찾을 때 필요한 여행 단위 값.
class _ResolveScope {
  const _ResolveScope({required this.center, required this.languageCode});

  /// 여행지(OpenStreetMap) 중심. 카카오 재검색의 기준점이다.
  final GeoPoint center;
  final String languageCode;

  /// 목록·지도용 요청. 사용자 이름이 있으면 상호는 필요 없다(구글은 좌표만 조회).
  ResolveRequest requestFor(ModelPlace place, {bool? needTitle}) {
    return ResolveRequest.of(
      place,
      needTitle: needTitle ?? place.userLabel == null,
      center: center,
      languageCode: languageCode,
    );
  }
}

PlaceResolution? _resolutionOf(AsyncValue<PlaceResolution> value) {
  return switch (value) {
    AsyncData(:final value) => value,
    AsyncError() => const LookupFailed(),
    _ => null,
  };
}

/// 일차의 장소들을 저장값으로 바로 만들고, 다시 찾은 결과가 오면 채운다.
List<PlaceView> _watchPlaceViews(
  WidgetRef ref,
  List<ModelPlace> places,
  _ResolveScope scope,
) {
  return [
    for (final (index, place) in places.indexed)
      PlaceView(
        place: place,
        order: index + 1,
        resolution: _resolutionOf(
          ref.watch(placeResolutionProvider(scope.requestFor(place))),
        ),
      ),
  ];
}

class _TravelMapView extends HookConsumerWidget {
  const _TravelMapView({required this.travel});

  final ModelTravel travel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final localeName = localeNameOf(context);
    final currentTravel = ref.read(currentTravelProvider.notifier);
    final serviceSearch = ref.watch(serviceSearchProvider);
    final scope = _ResolveScope(
      center: GeoPoint(travel.lat, travel.lng),
      languageCode: Localizations.localeOf(context).languageCode,
    );

    // 일차를 삭제해 개수가 줄어도 범위를 벗어나지 않도록 항상 보정해서 쓴다.
    final tripCount = travel.trips.length;
    final selectedTabIndex = useState(0);
    final safeTabIndex = selectedTabIndex.value.clamp(0, tripCount - 1);
    final tabController = useTabController(
      initialLength: tripCount,
      initialIndex: safeTabIndex,
      keys: [tripCount],
    );
    final selectedTrip = travel.trips[safeTabIndex];
    final selectedViews = _watchPlaceViews(ref, selectedTrip.places, scope);
    // 카카오 응답 좌표는 카카오 지도에만, 구글 좌표는 구글 지도에만 넘긴다.
    final isKakaoMap = travel.isInKorea;
    final selectedPins = mapPinsOf(
      selectedViews,
      l10n.placeLabel,
      isKakaoMap: isKakaoMap,
    );
    final isResolutionSettled = selectedViews.every(
      (view) => view.status != PlaceStatus.loading,
    );

    // 일차의 기본 카메라: 좌표가 있는 장소들이 모두 보이게, 없으면 여행지를 본다.
    // 일차가 바뀌거나 다시 찾기가 끝났을 때만 다시 계산해서 지도가 튀지 않게 한다.
    final tripCamera = useMemoized(
      () =>
          fitCameraToPoints([for (final pin in selectedPins) pin.point]) ??
          MapCamera(lat: travel.lat, lng: travel.lng, zoom: cityZoom),
      [selectedTrip.id, isResolutionSettled],
    );
    // 사용자가 특정 장소로 이동시킨 카메라. 그 일차를 보는 동안만 유효하다.
    final focusedCamera = useState<({int tripId, MapCamera camera})?>(null);
    final focused = focusedCamera.value;
    final isFocusedOnSelectedTrip =
        focused != null && focused.tripId == selectedTrip.id;
    final camera = isFocusedOnSelectedTrip ? focused.camera : tripCamera;

    final searchedMarker = useState<SearchedMarker?>(null);
    final isPanelExpanded = useState(false);

    useEffect(() {
      void onTabChanged() {
        if (selectedTabIndex.value == tabController.index) return;
        selectedTabIndex.value = tabController.index;
        focusedCamera.value = null;
      }

      tabController.addListener(onTabChanged);
      return () => tabController.removeListener(onTabChanged);
    }, [tabController]);

    String tripLabelOf(ModelTrip trip) {
      return formatTripLabel(
        dayLabel: l10n.dayLabel(trip.tripOrder),
        date: travel.dateOfTrip(trip.tripOrder),
        localeName: localeName,
      );
    }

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

    /// DB 변경을 실행하고, 실패하면 사용자에게 알린다.
    Future<void> runMutation(Future<void> Function() mutation) async {
      try {
        await mutation();
      } catch (error) {
        logErrorSafely('Travel mutation failed', error);
        showMessage(l10n.errorOccurred, isError: true);
      }
    }

    void moveCameraTo(double lat, double lng) {
      focusedCamera.value = (
        tripId: selectedTrip.id,
        camera: MapCamera(lat: lat, lng: lng, zoom: placeZoom),
      );
    }

    /// 장소를 다른 일차에 담았으면 그 일차 탭으로 옮겨 결과가 보이게 한다.
    void selectTrip(int tripId) {
      final index = travel.trips.indexWhere((trip) => trip.id == tripId);
      if (index < 0 || index == tabController.index) return;
      tabController.animateTo(index);
    }

    Future<void> onOpenMapUri(Uri? uri) async {
      final isOpened = await openMapUri(uri);
      if (!isOpened) showMessage(l10n.directionsFailed, isError: true);
    }

    /// 방금 고른 검색 결과를 메모리 캐시에 넣어, 저장 직후 추가 호출 없이 표시한다.
    /// 구글 좌표는 약관이 허용한 29일 캐시 파일에도 넣는다.
    Future<void> rememberPickedCandidate(PlaceCandidate candidate) async {
      final provider = candidate.provider;
      final placeId = candidate.providerPlaceId;
      if (provider == null || placeId == null) return;

      final point = GeoPoint(candidate.lat, candidate.lng);
      ref
          .read(sessionPlaceCacheProvider)
          .put(
            provider,
            placeId,
            ResolvedPlace(
              title: candidate.title,
              address: candidate.address,
              point: point,
              fetchedAt: DateTime.now(),
            ),
            languageCode: scope.languageCode,
          );
      if (provider != PlaceProvider.google) return;
      try {
        await ref.read(googleCoordCacheProvider).put(placeId, point);
      } catch (error) {
        logErrorSafely('Failed to cache a Google coordinate', error);
      }
    }

    // ------------------------------------------------------ 장소 추가

    Future<void> onManualPin({int? tripId}) async {
      final targetTripId = tripId ?? selectedTrip.id;
      final newPlace = await Navigator.push<NewPlace>(
        context,
        MaterialPageRoute(
          builder: (context) => ScreenManualPinHook(travel: travel),
        ),
      );
      if (newPlace == null || !context.mounted) return;
      // 저장에 실패했거나 기다리는 동안 지도를 닫았으면 카메라를 옮기지 않는다.
      await saveThen(
        save: () => currentTravel.addPlace(targetTripId, newPlace),
        isActive: () => context.mounted,
        onSaved: () {
          selectTrip(targetTripId);
          final pin = newPlace.pin;
          if (pin != null) moveCameraTo(pin.lat, pin.lng);
        },
        onFailed: (error) {
          logErrorSafely('Failed to save a manual pin', error);
          showMessage(l10n.errorOccurred, isError: true);
        },
      );
    }

    Future<void> showSaveSheet(PlaceCandidate candidate, {int? tripId}) async {
      searchedMarker.value = SearchedMarker.fromCandidate(candidate);
      moveCameraTo(candidate.lat, candidate.lng);

      final directionsUri = PlaceLinkTarget.ofCandidate(
        candidate,
        fallbackLabel: l10n.placeFallback,
      )?.directionsUri;
      int? savedTripId;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => BotSheetSavePlace(
          candidate: candidate,
          trips: travel.trips,
          initialTripId: tripId ?? selectedTrip.id,
          tripLabelOf: tripLabelOf,
          onSave: (userLabel, targetTripId) async {
            final newPlace = NewPlace.fromCandidate(
              candidate,
              userLabel: userLabel,
            );
            await rememberPickedCandidate(candidate);
            await currentTravel.addPlace(targetTripId, newPlace);
            savedTripId = targetTripId;
          },
          onDirections: directionsUri == null
              ? null
              : () => onOpenMapUri(directionsUri),
          onManualPin: () => onManualPin(tripId: tripId),
        ),
      );
      if (!context.mounted) return;
      // 저장했든 닫았든 임시 마커는 치운다(저장했다면 번호 마커가 대신 그려진다).
      searchedMarker.value = null;
      final targetTripId = savedTripId;
      if (targetTripId != null) selectTrip(targetTripId);
    }

    Future<void> showCandidatesSheet(List<PlaceCandidate> candidates) async {
      final pickedCandidate = await showModalBottomSheet<PlaceCandidate>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => BotSheetSearchedPlaces(candidates: candidates),
      );
      if (pickedCandidate == null || !context.mounted) return;
      await showSaveSheet(pickedCandidate);
    }

    /// 검색 화면에서 결과를 담고 새 장소 ID를 돌려준다.
    Future<int> addSearchedPlace(
      PlaceCandidate candidate,
      int tripId,
      String? userLabel,
    ) async {
      await rememberPickedCandidate(candidate);
      return currentTravel.addPlaceReturningId(
        tripId,
        NewPlace.fromCandidate(candidate, userLabel: userLabel),
      );
    }

    VoidCallback? directionsOfCandidate(PlaceCandidate candidate) {
      final directionsUri = PlaceLinkTarget.ofCandidate(
        candidate,
        fallbackLabel: l10n.placeFallback,
      )?.directionsUri;
      if (directionsUri == null) return null;
      return () => onOpenMapUri(directionsUri);
    }

    Future<void> onSearchPlace() async {
      int? lastAddedTripId;
      final exit = await Navigator.push<SearchExit>(
        context,
        MaterialPageRoute(
          builder: (context) => ScreenSearchHook(
            travel: travel,
            addTarget: SearchAddTarget(
              trips: travel.trips,
              initialTripId: selectedTrip.id,
              tripLabelOf: tripLabelOf,
              onAdd: (candidate, tripId, userLabel) async {
                final placeId = await addSearchedPlace(
                  candidate,
                  tripId,
                  userLabel,
                );
                lastAddedTripId = tripId;
                return placeId;
              },
              onUndo: currentTravel.deletePlace,
              directionsOf: directionsOfCandidate,
            ),
          ),
        ),
      );
      if (!context.mounted) return;
      final addedTripId = lastAddedTripId;
      if (addedTripId != null) selectTrip(addedTripId);

      switch (exit) {
        case SearchManualPin(:final tripId):
          await onManualPin(tripId: tripId);
        // 담기 모드에서는 미리보기·저장을 검색 화면 안에서 끝낸다.
        case SearchPicked() || null:
          return;
      }
    }

    /// 지도를 길게 누르면 그 지점을 보여 준다.
    /// 한국(카카오)은 주소 미리보기만 하고 저장하지 않는다(검색 지도에서 찍은 좌표는 저장 불가).
    /// 해외(구글)는 주변 장소 후보를 보여 주고, 고르면 place ID만 저장한다.
    Future<void> onLongPressMap(double lat, double lng) async {
      try {
        if (travel.isInKorea) {
          final candidate = await serviceSearch.reverseGeocodeKakao(lat, lng);
          if (!context.mounted) return;
          if (candidate == null) {
            showMessage(l10n.noSearchResults);
            return;
          }
          await showSaveSheet(candidate);
          return;
        }

        final candidates = await serviceSearch.searchGoogleNearby(
          lat,
          lng,
          languageCode: Localizations.localeOf(context).languageCode,
        );
        if (!context.mounted) return;
        if (candidates.isEmpty) {
          showMessage(l10n.noSearchResults);
          return;
        }
        await showCandidatesSheet(candidates);
      } on SearchException catch (error) {
        debugPrint('Map long-press search failed: $error');
        showMessage(l10n.searchFailed, isError: true);
      }
    }

    // ------------------------------------------------------ 장소 수정

    /// 상세의 변경을 한 트랜잭션으로 저장한다. 실패하면 시트가 오류를 보여 주고 입력을 남긴다.
    Future<void> onSubmitPlaceDetail(ModelPlace place, PlaceDetailEdit edit) {
      return currentTravel.savePlaceEdit(
        place.id,
        memo: edit.memo,
        visitTime: edit.visitTime,
        userLabel: edit.userLabel,
        tripId: edit.tripId,
      );
    }

    /// 검색 화면을 그 장소 이름으로 열고, 고른 결과로 같은 행의 위치를 다시 연결한다.
    Future<void> onRelinkPlace(ModelPlace place) async {
      final exit = await Navigator.push<SearchExit>(
        context,
        MaterialPageRoute(
          builder: (context) => ScreenSearchHook(
            travel: travel,
            initialQuery: place.userLabel ?? place.userQuery ?? '',
          ),
        ),
      );
      if (exit is! SearchPicked || !context.mounted) return;
      final pickedCandidate = exit.candidate;
      if (!pickedCandidate.isSavable) return;

      await rememberPickedCandidate(pickedCandidate);
      await runMutation(
        () => currentTravel.relinkPlace(
          place.id,
          NewPlace.fromCandidate(pickedCandidate),
        ),
      );
    }

    void onTapPlace(PlaceView view) {
      final place = view.place;
      final point = drawablePointOf(view, isKakaoMap: isKakaoMap);
      if (point != null) moveCameraTo(point.lat, point.lng);

      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        // 밀어서 닫기는 시트가 직접 처리한다(변경이 있으면 버릴지 묻기 위해).
        enableDrag: false,
        builder: (context) => Consumer(
          builder: (context, ref, _) {
            // 상세에서는 사용자 이름이 있어도 실시간 상호·주소를 보여 준다.
            final detailView = PlaceView(
              place: place,
              order: view.order,
              resolution: _resolutionOf(
                ref.watch(
                  placeResolutionProvider(
                    scope.requestFor(place, needTitle: true),
                  ),
                ),
              ),
            );
            // 외부 URL에는 사용자 이름이나 "장소"만 넣는다(API 상호 금지).
            final links = PlaceLinkTarget.ofPlace(
              place,
              fallbackLabel: l10n.placeFallback,
            );
            final directionsUri = links.directionsUri;
            final viewUri = links.viewUri;
            final canRelink =
                detailView.needsRelink && place.provider != PlaceProvider.pin;

            return BotSheetPlaceDetail(
              view: detailView,
              trips: travel.trips,
              tripLabelOf: tripLabelOf,
              onSubmit: (edit) => onSubmitPlaceDetail(place, edit),
              onDelete: () => currentTravel.deletePlace(place.id),
              onDirections: directionsUri == null
                  ? null
                  : () => onOpenMapUri(directionsUri),
              onOpenInMap: viewUri == null ? null : () => onOpenMapUri(viewUri),
              onRelink: canRelink ? () => onRelinkPlace(place) : null,
            );
          },
        ),
      );
    }

    // ------------------------------------------------------ 여행·일차 수정

    // 다이얼로그 안에서 저장해, 실패해도 입력값을 남긴 채 다시 시도할 수 있게 한다.
    Future<void> onEditTravel() async {
      await showDialog<TravelInfoEdit>(
        context: context,
        builder: (context) => DialogEditTravel(
          travel: travel,
          onSubmit: (edit) => currentTravel.updateInfo(
            travelName: edit.travelName,
            startDate: edit.startDate,
          ),
        ),
      );
    }

    Future<void> onAddDay() async {
      if (tripCount >= maxTripDays) {
        showMessage(l10n.maxDaysReached(maxTripDays), isError: true);
        return;
      }
      await runMutation(currentTravel.addTrip);
    }

    Future<void> onDeleteDay() async {
      final isConfirmed = await showDeleteConfirmDialog(
        context,
        message: l10n.deleteDayConfirm(selectedTrip.tripOrder),
      );
      if (!isConfirmed) return;
      await runMutation(() => currentTravel.deleteTrip(selectedTrip.id));
    }

    Future<void> onShare() async {
      final shareOrigin = globalRectOf(context);
      try {
        await shareText(
          buildItineraryText(
            travel: travel,
            dayLabel: l10n.dayLabel,
            placeLabel: l10n.placeLabel,
            localeName: localeName,
            emptyDayText: l10n.noPlacesYet,
          ),
          subject: travel.travelName,
          sharePositionOrigin: shareOrigin,
        );
      } catch (error) {
        debugPrint('Failed to share travel: $error');
        showMessage(l10n.errorOccurred, isError: true);
      }
    }

    void onSelectMenu(_MapMenuAction action) {
      switch (action) {
        case _MapMenuAction.editTravel:
          onEditTravel();
        case _MapMenuAction.manualPin:
          onManualPin();
        case _MapMenuAction.addDay:
          onAddDay();
        case _MapMenuAction.deleteDay:
          onDeleteDay();
      }
    }

    final panelHeightFraction = isPanelExpanded.value
        ? _panelExpandedHeightFraction
        : _panelCollapsedHeightFraction;

    return Scaffold(
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: TripMap(
                        isKorea: travel.isInKorea,
                        camera: camera,
                        pins: selectedPins,
                        searchedMarker: searchedMarker.value,
                        onLongPressMap: onLongPressMap,
                      ),
                    ),
                    // 지도 아래쪽 모서리에는 카카오·구글 로고가 있어 아무것도 올리지 않는다.
                    if (isResolutionSettled &&
                        selectedPins.length < selectedViews.length)
                      Positioned(
                        left: 16,
                        top:
                            MediaQuery.paddingOf(context).top +
                            _searchBarTopGap +
                            _searchBarHeight +
                            _badgeGap,
                        child: _MapPinsReadyBadge(
                          ready: selectedPins.length,
                          total: selectedViews.length,
                        ),
                      ),
                  ],
                ),
              ),
              AnimatedContainer(
                duration: _panelResizeDuration,
                height: MediaQuery.sizeOf(context).height * panelHeightFraction,
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 20, right: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  travel.travelName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => isPanelExpanded.value =
                                  !isPanelExpanded.value,
                              tooltip: MaterialLocalizations.of(
                                context,
                              ).expandedIconTapHint,
                              icon: Icon(
                                isPanelExpanded.value
                                    ? Icons.expand_more
                                    : Icons.expand_less,
                                color: theme.hintColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: TabBar(
                              controller: tabController,
                              isScrollable: tripCount > _maxFixedTabCount,
                              tabAlignment: tripCount > _maxFixedTabCount
                                  ? TabAlignment.start
                                  : null,
                              tabs: [
                                for (final trip in travel.trips)
                                  Tab(text: tripLabelOf(trip)),
                              ],
                            ),
                          ),
                          Tooltip(
                            message: l10n.addDay,
                            child: TextButton.icon(
                              onPressed: tripCount >= maxTripDays
                                  ? null
                                  : onAddDay,
                              icon: const Icon(Icons.add, size: 18),
                              label: Text(l10n.addDayShort),
                            ),
                          ),
                        ],
                      ),
                      Expanded(
                        child: TabBarView(
                          controller: tabController,
                          children: [
                            for (final trip in travel.trips)
                              _TripPlaceList(
                                places: trip.places,
                                scope: scope,
                                onTapPlace: onTapPlace,
                                onSearchPlace: onSearchPlace,
                                onManualPin: () => onManualPin(tripId: trip.id),
                                onReorder: (oldIndex, newIndex) => runMutation(
                                  () => currentTravel.reorderPlaces(
                                    trip.id,
                                    oldIndex,
                                    newIndex,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // 상단 검색 바
          Positioned(
            top: MediaQuery.paddingOf(context).top + _searchBarTopGap,
            left: 16,
            right: 16,
            child: Material(
              color: theme.cardColor,
              elevation: 4,
              borderRadius: BorderRadius.circular(25),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                height: _searchBarHeight,
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () =>
                          Navigator.popUntil(context, ModalRoute.withName('/')),
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                      icon: const Icon(Icons.arrow_back),
                    ),
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: l10n.searchPlace,
                        // 안쪽 InkWell의 탭 동작이 제외되므로 여기서 직접 연결한다.
                        onTap: onSearchPlace,
                        excludeSemantics: true,
                        child: InkWell(
                          onTap: onSearchPlace,
                          child: Container(
                            height: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Row(
                              children: [
                                Icon(Icons.search, color: theme.hintColor),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    l10n.searchPlace,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: theme.hintColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: onShare,
                      tooltip: l10n.share,
                      icon: const Icon(Icons.ios_share),
                    ),
                    PopupMenuButton<_MapMenuAction>(
                      tooltip: l10n.more,
                      onSelected: onSelectMenu,
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: _MapMenuAction.editTravel,
                          child: Text(l10n.editTravel),
                        ),
                        PopupMenuItem(
                          value: _MapMenuAction.manualPin,
                          child: Text(l10n.manualPin),
                        ),
                        PopupMenuItem(
                          value: _MapMenuAction.addDay,
                          child: Text(l10n.addDay),
                        ),
                        PopupMenuItem(
                          value: _MapMenuAction.deleteDay,
                          enabled: tripCount > minTripDays,
                          child: Text(l10n.deleteDay),
                        ),
                      ],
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

/// 한 일차의 목록. 보이는 일차의 장소만 다시 찾는다.
class _TripPlaceList extends ConsumerWidget {
  const _TripPlaceList({
    required this.places,
    required this.scope,
    required this.onTapPlace,
    required this.onSearchPlace,
    required this.onManualPin,
    required this.onReorder,
  });

  final List<ModelPlace> places;
  final _ResolveScope scope;
  final ValueChanged<PlaceView> onTapPlace;
  final VoidCallback onSearchPlace;
  final VoidCallback onManualPin;
  final void Function(int oldIndex, int newIndex) onReorder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListPlaces(
      places: _watchPlaceViews(ref, places, scope),
      onTapPlace: onTapPlace,
      onReorder: onReorder,
      onSearchPlace: onSearchPlace,
      onManualPin: onManualPin,
    );
  }
}

/// 좌표를 아는 장소가 일부뿐일 때(오프라인, 연결 안 됨) 지도 위에 띄우는 안내.
class _MapPinsReadyBadge extends StatelessWidget {
  const _MapPinsReadyBadge({required this.ready, required this.total});

  final int ready;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.cardColor.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          AppLocalizations.of(context).mapPinsReady(ready, total),
          style: theme.textTheme.labelSmall,
        ),
      ),
    );
  }
}
