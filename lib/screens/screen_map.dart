import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:pj_trip/components/map/trip_map.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_meeting.dart';
import 'package:pj_trip/components/ui/bot_sheet_place_detail.dart';
import 'package:pj_trip/components/ui/bot_sheet_place_quick.dart';
import 'package:pj_trip/components/ui/bot_sheet_save_place.dart';
import 'package:pj_trip/components/ui/bot_sheet_searched_places.dart';
import 'package:pj_trip/components/ui/bot_sheet_share_preview.dart';
import 'package:pj_trip/components/ui/day_pill_row.dart';
import 'package:pj_trip/components/ui/day_stop_card.dart';
import 'package:pj_trip/components/ui/dialog_edit_travel.dart';
import 'package:pj_trip/components/ui/list/list_places.dart';
import 'package:pj_trip/components/ui/map_top_bar.dart';
import 'package:pj_trip/components/ui/photo/photo_day.dart';
import 'package:pj_trip/components/ui/photo/photo_day_footer.dart';
import 'package:pj_trip/components/ui/photo/photo_jump.dart';
import 'package:pj_trip/components/ui/pin_route_sketch.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/db/planning_store.dart';
import 'package:pj_trip/screens/screen_wishlist.dart';
import 'package:pj_trip/domain/day_focus.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/map_pin.dart';
import 'package:pj_trip/domain/map_view_model.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/domain/route_advice.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_day_route.dart';
import 'package:pj_trip/screens/screen_course_plan.dart';
import 'package:pj_trip/screens/screen_day_timing.dart';
import 'package:pj_trip/screens/screen_go.dart';
import 'package:pj_trip/screens/screen_journal.dart';
import 'package:pj_trip/screens/screen_manual_pin.dart';
import 'package:pj_trip/screens/screen_search.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';
import 'package:pj_trip/services/service_navigation.dart';
import 'package:pj_trip/services/service_search.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/map_sdk.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:pj_trip/store/pods_place_view.dart';
import 'package:pj_trip/utils/camera_math.dart';
import 'package:pj_trip/utils/city_code.dart';
import 'package:pj_trip/utils/guarded_save.dart';
import 'package:pj_trip/utils/route_distance.dart';
import 'package:pj_trip/utils/search_error_message.dart';
import 'package:pj_trip/utils/trip_label.dart';
import 'package:pj_trip/utils/safe_log.dart';

/// 펼친 패널 높이(화면 비율). 작은 화면(667pt)·글자 1.5배에서도 첫 장소 행이 보이는 값.
/// 접힌 패널은 머리와 일차 칩, 선택한 장소 카드 높이만큼만 차지한다.
const double _panelExpandedHeightFraction = 0.60;
const Duration _panelResizeDuration = Duration(milliseconds: 150);

/// 패널 머리를 이보다 빠르게 위·아래로 밀면 펼치거나 접는다.
const double _panelDragVelocity = 200;

/// 칩 줄과 장소 목록 사이 경계선 두께.
const double _panelDividerThickness = 1;

/// 지도 위 검색 바 위 간격과 그 아래 안내(배지)의 간격.
const double _searchBarTopGap = AppSpacing.s;
const double _badgeGap = AppSpacing.s;

/// 앱을 사용하는 동안 일차마다 마지막에 직접 선택한 장소만 기억한다.
/// 공유·백업할 일정과 방문 기록은 그대로 둔다.
final _selectedStop = StateProvider.family<int?, int>((ref, tripId) => null);

class ScreenMapHook extends ConsumerWidget {
  const ScreenMapHook({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final travel = ref.watch(currentTravelProvider);

    final hasTrips = travel != null && travel.trips.isNotEmpty;
    return hasTrips
        ? _TravelMapView(key: ValueKey(travel.id), travel: travel)
        : const _NoTravelView();
  }
}

class _NoTravelView extends StatelessWidget {
  const _NoTravelView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Text(
          AppLocalizations.of(context).noTravelInfo,
          style: AppTextStyles.body.copyWith(
            color: AppColors.of(context).inkSub,
          ),
        ),
      ),
    );
  }
}

/// 장소를 다시 찾을 때 필요한 여행 단위 값.
class _ResolveScope {
  const _ResolveScope({required this.center, required this.languageCode});

  /// 여행지(OpenStreetMap) 중심. 카카오 재검색의 기준점이다.
  final GeoPoint center;
  final String languageCode;

  /// 기본은 목록·지도용 요청이다. 상세 화면은 실시간 이름도 요청한다.
  ResolveRequest requestFor(ModelPlace place, {bool? needTitle}) {
    return ResolveRequest.of(
      place,
      needTitle: needTitle,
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

/// 앞 일차 장소를 **뒤에서부터** 하나씩 다시 찾는 지연 목록.
/// [previousDayLastPinOf]가 그릴 장소를 찾는 즉시 멈추므로, 앞쪽 장소는 조회하지 않는다.
/// 목록과 같은 요청([_ResolveScope.requestFor])을 써서 이미 찾은 결과·진행 중 요청을 그대로 쓴다.
Iterable<PlaceView> _watchPlaceViewsFromLast(
  WidgetRef ref,
  List<ModelPlace> places,
  _ResolveScope scope,
) {
  return places.indexed.toList().reversed.map(
    (entry) => PlaceView(
      place: entry.$2,
      order: entry.$1 + 1,
      resolution: _resolutionOf(
        ref.watch(placeResolutionProvider(scope.requestFor(entry.$2))),
      ),
    ),
  );
}

class _TravelMapView extends HookConsumerWidget {
  const _TravelMapView({super.key, required this.travel});

  final ModelTravel travel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final localeName = localeNameOf(context);
    final currentTravel = ref.read(currentTravelProvider.notifier);
    final planning = ref.watch(planningStoreProvider);
    final screenPadding = MediaQuery.paddingOf(context);
    final searchBarBottom =
        screenPadding.top + _searchBarTopGap + AppSizes.floatingBarHeight;
    final mapViewFailed = useState(false);
    final serviceSearch = ref.watch(serviceSearchProvider);
    final scope = _ResolveScope(
      center: GeoPoint(travel.lat, travel.lng),
      languageCode: Localizations.localeOf(context).languageCode,
    );

    // 일차를 삭제해 개수가 줄어도 범위를 벗어나지 않도록 항상 보정해서 쓴다.
    final tripCount = travel.trips.length;
    // 홈에서 장소를 찾은 경우 해당 일차의 목록을 바로 연다. 평소에는 오늘 일차부터 연다.
    final initialTripId = ModalRoute.settingsOf(context)?.arguments;
    final requestedIndex = initialTripId is int
        ? travel.trips.indexWhere((trip) => trip.id == initialTripId)
        : -1;
    final selectedTabIndex = useState(
      requestedIndex >= 0
          ? requestedIndex
          : travel.dayIndexOn(DateTime.now()) ?? 0,
    );
    final isAddingDay = useState(false);
    final safeTabIndex = selectedTabIndex.value.clamp(0, tripCount - 1);
    final tabController = useTabController(
      initialLength: tripCount,
      initialIndex: safeTabIndex,
      keys: [tripCount],
    );
    final selectedTrip = travel.trips[safeTabIndex];
    final appliedOrder = useState<ModelTrip?>(null);
    final selectedViews = _watchPlaceViews(ref, selectedTrip.places, scope);
    final selection = _selectedStop(selectedTrip.id);
    final selectedStopId = ref.watch(selection);
    final focus = DayFocus.resolve(selectedTrip.places, selectedStopId);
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
    // 화면을 이동하거나 패널을 펼칠 때 같은 좌표의 동선을 다시 계산하지 않는다.
    final routePoints = [
      for (final view in selectedViews)
        drawablePointOf(view, isKakaoMap: isKakaoMap),
    ];
    final advice = useMemoized(
      () => isResolutionSettled
          ? suggestDayOrder(
              selectedTrip.places,
              routePoints,
              settings: selectedTrip.plan,
              weekday: travel.dateOfTrip(selectedTrip.tripOrder)?.weekday,
            )
          : null,
      [selectedTrip, travel.startDate, isResolutionSettled, ...routePoints],
    );

    // 2일차 이상이면 바로 앞 일차의 마지막 장소를 "어제" 마커로 그려 동선을 잇는다.
    final previousTrip = safeTabIndex > 0
        ? travel.trips[safeTabIndex - 1]
        : null;
    final previousDay = previousTrip == null
        ? null
        : previousDayLastPinOf(
            _watchPlaceViewsFromLast(ref, previousTrip.places, scope),
            l10n.placeLabel,
            isKakaoMap: isKakaoMap,
            dayOrder: previousTrip.tripOrder,
          );
    final previousDayPin = previousDay?.pin;
    final travelCenter = GeoPoint(travel.lat, travel.lng);

    // 일차의 기본 카메라: 좌표가 있는 장소들이 모두 보이게, 없으면 여행지를 본다.
    // 일차가 바뀌거나 다시 찾기가 끝났을 때만 다시 계산해서 지도가 튀지 않게 한다.
    // 핀 유무와 여행 좌표도 키에 넣어, 마지막 핀이 사라지거나 여행지를 바꾸면 여행 좌표로 돌아간다.
    // 어제 핀도 담는다(오늘 핀이 없으면 어제 핀 + 여행지).
    final hasPins = selectedPins.isNotEmpty;
    final tripCamera = useMemoized(
      () =>
          fitCameraToPoints(
            tripCameraPointsOf(
              selectedPins,
              previousDayPin: previousDayPin,
              travelCenter: travelCenter,
            ),
          ) ??
          MapCamera(lat: travel.lat, lng: travel.lng, zoom: cityZoom),
      [
        selectedTrip.id,
        isResolutionSettled,
        hasPins,
        if (isResolutionSettled) ...selectedPins.map((pin) => pin.point),
        previousDayPin?.point,
        travel.lat,
        travel.lng,
      ],
    );
    // 사용자가 특정 장소로 이동시킨 카메라. 그 일차를 보는 동안만 유효하다.
    final focusedCamera = useState<({int tripId, MapCamera camera})?>(null);
    final focused = focusedCamera.value;
    final isFocusedOnSelectedTrip =
        focused != null && focused.tripId == selectedTrip.id;
    final camera = isFocusedOnSelectedTrip ? focused.camera : tripCamera;

    // 같은 일차에서 마지막 핀이 사라지면(장소 삭제·다른 일차로 이동) 그 장소에 맞춘 초점을 버린다.
    // 빌드 중에는 상태를 바꿀 수 없어 다음 프레임에 바꾼다.
    final previousHasPins = usePrevious(hasPins);
    final previousTripId = usePrevious(selectedTrip.id);
    final didLoseLastPin =
        previousHasPins == true &&
        !hasPins &&
        isResolutionSettled &&
        previousTripId == selectedTrip.id;
    useEffect(() {
      if (!didLoseLastPin) return null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) focusedCamera.value = null;
      });
      return null;
    }, [didLoseLastPin]);

    final searchedMarker = useState<SearchedMarker?>(null);
    final isPanelExpanded = useState(requestedIndex >= 0);
    // 선택된 일차 목록에만 붙여 "사진 N ›"로 목록 끝(사진 섹션)까지 옮긴다.
    final placeListController = useScrollController();
    final selectedDayPhotoCount =
        ref.watch(dayPhotosProvider(selectedTrip.id)).valueOrNull?.length ?? 0;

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

    /// 칩에 보이는 "DAY 01 · 3.14". 읽어 줄 때는 [tripLabelOf]를 쓴다.
    String tripChipLabelOf(ModelTrip trip) {
      return formatTripChipLabel(
        dayChip: l10n.dayChip(padDayNumber(trip.tripOrder)),
        date: travel.dateOfTrip(trip.tripOrder),
      );
    }

    void showMessage(String message, {bool isError = false}) {
      showAppSnackBar(context, message, isError: isError);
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

    /// 이미 선택된 일차 칩을 다시 누르면 지도를 그 일차 위치로 되돌린다.
    /// 지도를 손으로 옮긴 뒤에도 다시 움직이도록 새 카메라 값을 준다.
    void onRecenterTrip() {
      focusedCamera.value = (
        tripId: selectedTrip.id,
        camera: MapCamera(
          lat: tripCamera.lat,
          lng: tripCamera.lng,
          zoom: tripCamera.zoom,
        ),
      );
    }

    Future<void> onJumpToPhotos() async {
      final shouldWaitForPanel = !isPanelExpanded.value;
      isPanelExpanded.value = true;
      // 접혀 있었으면 목록이 만들어지고 패널이 다 펼쳐진 뒤에 옮긴다.
      if (shouldWaitForPanel) await Future<void>.delayed(_panelResizeDuration);
      if (!context.mounted) return;
      await scrollToListEnd(
        placeListController,
        animate: !MediaQuery.disableAnimationsOf(context),
      );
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
              category: candidate.category,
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
          if (pin == null) {
            isPanelExpanded.value = true;
          } else {
            moveCameraTo(pin.lat, pin.lng);
          }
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
          onWishlist: planning == null
              ? null
              : (label) async {
                  await planning.add(travel.id, [
                    CourseStop(
                      NewPlace.fromCandidate(candidate, userLabel: label),
                    ),
                  ]);
                  if (context.mounted) showMessage(l10n.wishSaved);
                },
          candidate: candidate,
          trips: travel.trips,
          initialTripId: tripId ?? selectedTrip.id,
          tripLabelOf: tripLabelOf,
          tripChipLabelOf: tripChipLabelOf,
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

    Future<int?> chooseCandidates(int initial) async {
      final current = ref.read(currentTravelProvider);
      if (planning == null || current == null || current.id != travel.id) {
        return null;
      }
      return openWishlist(
        context,
        travel: current,
        firstDayId: initial,
        store: planning,
        add: currentTravel.appendPlannedDays,
      );
    }

    Future<void> onSearchPlace() async {
      final addedDayByPlace = <int, int>{};
      final exit = await Navigator.push<SearchExit>(
        context,
        MaterialPageRoute(
          builder: (context) => ScreenSearchHook(
            travel: travel,
            addTarget: SearchAddTarget(
              trips: travel.trips,
              initialTripId: selectedTrip.id,
              tripLabelOf: tripLabelOf,
              tripChipLabelOf: tripChipLabelOf,
              onAdd: (candidate, tripId, userLabel) async {
                final placeId = await addSearchedPlace(
                  candidate,
                  tripId,
                  userLabel,
                );
                addedDayByPlace[placeId] = tripId;
                return placeId;
              },
              onAddName: (name, tripId) async {
                final placeId = await currentTravel.addPlaceReturningId(
                  tripId,
                  NewPlace.nameOnly(name),
                );
                addedDayByPlace[placeId] = tripId;
                return placeId;
              },
              onAddCourse: currentTravel.appendCourseDay,
              onWishlist: planning == null ? null : chooseCandidates,
              onUndo: (placeId) async {
                await currentTravel.deletePlace(placeId);
                addedDayByPlace.remove(placeId);
              },
              directionsOf: directionsOfCandidate,
            ),
          ),
        ),
      );
      if (!context.mounted) return;
      final addedTripId =
          (exit is SearchViewItinerary ? exit.courseTripId : null) ??
          addedDayByPlace.values.lastOrNull;
      if (addedTripId != null) {
        focusedCamera.value = null;
        selectTrip(addedTripId);
      }

      switch (exit) {
        case SearchViewItinerary():
          isPanelExpanded.value = true;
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
        logErrorSafely('Map long-press search failed', error);
        showMessage(searchErrorMessage(l10n, error), isError: true);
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

    Future<void> openMeeting(BuildContext sheetContext, int placeId) async {
      var edited = false;
      await showMeetingNotice(
        sheetContext,
        travel: travel,
        placeId: placeId,
        onSchedule: (before, after) async {
          await currentTravel.saveSchedule(before, after);
          edited = true;
        },
        onSaveTimes:
            ({
              required travelId,
              required tripId,
              required expected,
              required changes,
              required expectedLocks,
              required lockChanges,
              required expectedEstimates,
              required estimates,
            }) async {
              await currentTravel.updateDayTimes(
                travelId: travelId,
                tripId: tripId,
                expected: expected,
                changes: changes,
                expectedLocks: expectedLocks,
                lockChanges: lockChanges,
                expectedEstimates: expectedEstimates,
                estimates: estimates,
              );
              edited = true;
            },
      );
      // 저장 전 시각으로 열린 상세 시트가 새 값을 다시 덮어쓰지 않게 한다.
      if (edited &&
          sheetContext.mounted &&
          ModalRoute.of(sheetContext)?.isCurrent == true) {
        Navigator.pop(sheetContext);
      }
    }

    void selectStop(PlaceView view) {
      if (view.place.tripId == selectedTrip.id) {
        ref.read(selection.notifier).state = view.place.id;
      }
      final point = drawablePointOf(view, isKakaoMap: isKakaoMap);
      if (point != null) {
        moveCameraTo(point.lat, point.lng);
      } else {
        // 위치 미정 장소를 고르면 앞서 보던 목적지에 계속 확대해 두지 않는다.
        focusedCamera.value = null;
      }
    }

    void onTapPlace(PlaceView view) {
      final place = view.place;
      selectStop(view);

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
              onMeeting: () => openMeeting(context, place.id),
              onDelete: () => currentTravel.deletePlace(place.id),
              onSaveCategory: (userCategory) =>
                  currentTravel.updatePlaceCategory(place.id, userCategory),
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

    /// 마커를 누르면 그 장소로 옮기고 빠른 동작 시트를 띄운다.
    /// [자세히 보기]를 누르면 시트를 닫고 상세 시트를 연다(앞 일차 장소는 그 일차 기준).
    Future<void> onTapPin(MapPin pin) async {
      final view = pin.isPreviousDay
          ? previousDay?.view
          : selectedViews.where((view) => view.place.id == pin.id).firstOrNull;
      if (view == null) return;
      if (!pin.isPreviousDay) {
        ref.read(selection.notifier).state = view.place.id;
      }
      moveCameraTo(pin.point.lat, pin.point.lng);

      // 외부 URL에는 사용자 이름이나 "장소"만 넣는다(API 상호 금지).
      final directionsUri = PlaceLinkTarget.ofPlace(
        view.place,
        fallbackLabel: l10n.placeFallback,
      ).directionsUri;
      final shouldShowDetail = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheetContext) => BotSheetPlaceQuick(
          view: view,
          previousDayOrder: pin.previousDayOrder,
          onMeeting: () => openMeeting(sheetContext, view.place.id),
          onDirections: directionsUri == null
              ? null
              : () => onOpenMapUri(directionsUri),
          onShowDetail: () => Navigator.pop(sheetContext, true),
        ),
      );
      if (shouldShowDetail != true || !context.mounted) return;
      onTapPlace(view);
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
      if (isAddingDay.value) return;
      if (tripCount >= maxTripDays) {
        showMessage(l10n.maxDaysReached(maxTripDays), isError: true);
        return;
      }
      isAddingDay.value = true;
      try {
        await currentTravel.addTrip();
        if (!context.mounted) return;
        final count = ref.read(currentTravelProvider)?.trips.length ?? 0;
        if (count > tripCount) {
          selectedTabIndex.value = count - 1;
          focusedCamera.value = null;
        }
      } catch (error) {
        logErrorSafely('Failed to add a day', error);
        showMessage(l10n.errorOccurred, isError: true);
      } finally {
        if (context.mounted) isAddingDay.value = false;
      }
    }

    Future<void> onDeleteDay() async {
      final isConfirmed = await showDeleteConfirmDialog(
        context,
        message: l10n.deleteDayConfirm(selectedTrip.tripOrder),
        countUnsavedPhotos: () => ref
            .read(photoRepositoryProvider)
            .countUnsavedOfTrip(selectedTrip.id),
      );
      if (!isConfirmed || !context.mounted) return;
      await runMutation(() => currentTravel.deleteTrip(selectedTrip.id));
    }

    Future<void> onShare() async {
      if (appliedOrder.value?.id == selectedTrip.id) appliedOrder.value = null;
      final shareOrigin = globalRectOf(context);
      final text = await showSharePreview(
        context,
        travel: travel,
        initialDayId: selectedTrip.id,
        initialPlaceId: focus == null
            ? null
            : selectedTrip.places[focus.index].id,
        onSaveTimes: currentTravel.updateDayTimes,
        onSchedule: currentTravel.saveSchedule,
        onRenamePlace: currentTravel.updatePlaceLabel,
      );
      if (text == null) return;
      try {
        await shareText(
          text,
          subject: travel.travelName,
          sharePositionOrigin: shareOrigin,
        );
      } catch (error) {
        logErrorSafely('Failed to share travel', error);
        showMessage(l10n.errorOccurred, isError: true);
      }
    }

    Future<void> openTravelMode() async {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => ScreenGo(
            travelId: travel.id,
            tripId: selectedTrip.id,
            points: {
              for (final (i, p) in routePoints.indexed)
                if (p != null) selectedViews[i].place.id: p,
            },
            initialId: selectedStopId,
            onSelected: (id) {
              if (!context.mounted) return;
              ref.read(selection.notifier).state = id;
              focusedCamera.value = null;
            },
          ),
        ),
      );
    }

    // 가로로 짧은 화면에서는 지도와 검색창을 가리지 않도록 기존 목록을 쓴다.
    Widget? stopCard;
    if (!isPanelExpanded.value &&
        focus != null &&
        MediaQuery.sizeOf(context).height - screenPadding.vertical >= 480) {
      final stop = selectedViews[focus.index];
      final place = stop.place;
      final uri = PlaceLinkTarget.ofPlace(
        place,
        fallbackLabel: l10n.placeFallback,
      ).directionsUri;
      final relink = stop.needsRelink && place.provider != PlaceProvider.pin;
      stopCard = DayStopCard(
        stops: selectedViews,
        focus: focus,
        onSelect: selectStop,
        onDetail: () => onTapPlace(stop),
        // 별명으로 위치를 다시 못 찾아도 공식 ID 길찾기는 그대로 쓸 수 있다.
        onDirections: uri == null ? null : () => onOpenMapUri(uri),
        onRelink: relink ? () => onRelinkPlace(place) : null,
        onMeeting: () => showMeetingNotice(
          context,
          travel: travel,
          placeId: place.id,
          onSaveTimes: currentTravel.updateDayTimes,
          onSchedule: currentTravel.saveSchedule,
        ),
      );
    }

    final panelHeight = isPanelExpanded.value
        ? MediaQuery.sizeOf(context).height * _panelExpandedHeightFraction
        : null;
    final placeCount = travel.trips.fold<int>(
      0,
      (count, trip) => count + trip.places.length,
    );
    final panelCode = l10n.panelCode(
      cityCodeOf(
        travel.placeName.trim().isEmpty ? travel.travelName : travel.placeName,
      ),
      tripCount,
    );
    final isSelectedDayEmptyAndCollapsed =
        !isPanelExpanded.value && selectedTrip.places.isEmpty;
    final panelSemantics =
        '${l10n.tripDayCount(tripCount)} · ${l10n.tripPlaceCount(placeCount)}';
    final mappableCount = selectedViews
        .where((view) => view.status != PlaceStatus.nameOnly)
        .length;

    void compareRoute({bool insertLast = false}) {
      if (!isResolutionSettled) {
        showMessage(l10n.routeLoading);
        return;
      }
      showDayRoute(
        context,
        travel: travel,
        trip: selectedTrip,
        views: selectedViews,
        onSave: currentTravel.applyDayRoute,
        onCheck: onTapPlace,
        insertLast: insertLast,
        onOrderApplied: (saved) {
          if (context.mounted) appliedOrder.value = saved;
        },
      );
    }

    final saved = appliedOrder.value;
    final sameOrder =
        saved != null &&
        saved.id == selectedTrip.id &&
        saved.places.length == selectedTrip.places.length &&
        saved.places.indexed.every(
          (entry) => entry.$2.id == selectedTrip.places[entry.$1].id,
        );
    final unknown = routePoints.where((p) => p == null).length;
    final missingNames = selectedTrip.places
        .where(
          (p) =>
              p.provider == PlaceProvider.unlinked && p.userGivenName != null,
        )
        .toList();
    Future<void> connectMissing() async {
      final changes = await pickMissingPlaces(context, travel, missingNames);
      if (!context.mounted) return;
      if (changes.isNotEmpty) {
        await runMutation(
          () => currentTravel.connectMissingPlaces(selectedTrip, changes),
        );
      }
    }

    final routeHint = switch (advice) {
      _ when missingNames.isNotEmpty => (
        id: 'day-route-missing',
        icon: CupertinoIcons.location,
        label: l10n.coursePlanFix(missingNames.length),
        onTap: () {
          connectMissing();
        },
      ),
      _ when sameOrder => (
        id: 'share-saved-route',
        icon: CupertinoIcons.share,
        label: l10n.routeShareNew,
        onTap: () {
          onShare();
        },
      ),
      _
          when travel.dayIndexOn(DateTime.now()) == safeTabIndex &&
              !isPanelExpanded.value &&
              selectedTrip.places.any((p) => !p.visited) =>
        (
          id: 'day-go-mode',
          icon: CupertinoIcons.location_fill,
          label: l10n.goToday,
          onTap: () {
            openTravelMode();
          },
        ),
      (plan: final plan, insertLast: final insert) => (
        id: 'day-route-advice',
        icon: Icons.route_outlined,
        label: (insert ? l10n.routeInsertHint : l10n.routeAutoHint)(
          routeDistance(plan.beforeMeters! - plan.afterMeters!),
        ),
        onTap: () => compareRoute(insertLast: insert),
      ),
      _ when isResolutionSettled && unknown > 0 && selectedViews.length >= 2 =>
        (
          id: 'day-route-missing',
          icon: CupertinoIcons.location,
          label: l10n.routeLocateCount(unknown),
          onTap: () => compareRoute(),
        ),
      _ when selectedTrip.places.isNotEmpty && !isPanelExpanded.value => (
        id: 'day-go-mode',
        icon: CupertinoIcons.location_fill,
        label: l10n.goMode,
        onTap: () {
          openTravelMode();
        },
      ),
      _ => null,
    };
    final showAdvice =
        MediaQuery.sizeOf(context).height - screenPadding.vertical >= 580;

    void onPanelDragEnd(DragEndDetails details) {
      final velocity = details.primaryVelocity ?? 0;
      if (velocity < -_panelDragVelocity) isPanelExpanded.value = true;
      if (velocity > _panelDragVelocity) isPanelExpanded.value = false;
    }

    // 지도는 밝은 색이라 다크 모드에서도 상태 표시줄 글자를 어둡게 둔다.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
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
                          offlinePins:
                              selectedTrip.places.length >= 2 &&
                                  selectedTrip.places.every(
                                    (p) =>
                                        p.provider == PlaceProvider.pin &&
                                        p.pin != null,
                                  )
                              ? (height) => PinRouteSketch(
                                  key: const ValueKey('offline-pin-route'),
                                  height: height,
                                  selected: focus?.index,
                                  points: [
                                    for (final p in selectedTrip.places) p.pin!,
                                  ],
                                  onSelect: (i) => selectStop(selectedViews[i]),
                                )
                              : null,
                          previousDayPin: previousDayPin,
                          searchedMarker: searchedMarker.value,
                          onLongPressMap: onLongPressMap,
                          onTapPin: onTapPin,
                          onViewErrorChanged: (failed) =>
                              mapViewFailed.value = failed,
                          unavailablePadding: EdgeInsets.only(
                            top: searchBarBottom,
                            left: screenPadding.left,
                            right: screenPadding.right,
                          ),
                        ),
                      ),
                      // 지도 아래쪽 모서리에는 카카오·구글 로고가 있어 아무것도 올리지 않는다.
                      if (ref.watch(mapRetryProvider(travel.isInKorea)) ==
                              null &&
                          !mapViewFailed.value &&
                          isResolutionSettled &&
                          selectedPins.length < mappableCount)
                        Positioned(
                          left: screenPadding.left + AppSpacing.l,
                          right: screenPadding.right + AppSpacing.l,
                          top: searchBarBottom + _badgeGap,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: _MapPinsReadyBadge(
                              ready: selectedPins.length,
                              total: mappableCount,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                AnimatedSize(
                  duration: _panelResizeDuration,
                  alignment: Alignment.topCenter,
                  child: Container(
                    height: panelHeight,
                    decoration: BoxDecoration(
                      color: colors.bg,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppRadius.sheet),
                      ),
                      boxShadow: AppShadows.panel,
                    ),
                    child: SafeArea(
                      top: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _ItineraryHeader(
                            title: travel.travelName,
                            code: panelCode,
                            summary: panelSemantics,
                            expanded: isPanelExpanded.value,
                            onToggle: () =>
                                isPanelExpanded.value = !isPanelExpanded.value,
                            onDragEnd: onPanelDragEnd,
                            photoCount: selectedDayPhotoCount,
                            onPhotos: onJumpToPhotos,
                            onRoute: selectedViews.length < 2
                                ? null
                                : compareRoute,
                            onTiming: selectedTrip.places.isEmpty
                                ? null
                                : () => showDayTiming(
                                    context,
                                    travel: travel,
                                    tripId: selectedTrip.id,
                                    points: {
                                      for (final (i, point)
                                          in routePoints.indexed)
                                        if (point != null)
                                          selectedViews[i].place.id: point,
                                    },
                                    startId: stopCard == null
                                        ? null
                                        : selectedViews[focus!.index].place.id,
                                    onSave: currentTravel.updateDayTimes,
                                    onMove: currentTravel.applyPaceMove,
                                    onSchedule: currentTravel.saveSchedule,
                                  ),
                            days: DayPillRow(
                              trips: travel.trips,
                              selectedIndex: safeTabIndex,
                              tripLabelOf: tripLabelOf,
                              tripChipLabelOf: tripChipLabelOf,
                              onSelected: (index) =>
                                  tabController.animateTo(index),
                              onReselected: onRecenterTrip,
                              onAddDay:
                                  tripCount >= maxTripDays || isAddingDay.value
                                  ? null
                                  : onAddDay,
                            ),
                            onFirstPlace: isSelectedDayEmptyAndCollapsed
                                ? onSearchPlace
                                : null,
                          ),
                          if (showAdvice && routeHint != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.screen,
                              ),
                              child: TextButton(
                                key: ValueKey(routeHint.id),
                                style: TextButton.styleFrom(
                                  backgroundColor: colors.coralWeak,
                                  foregroundColor: colors.coralText,
                                  minimumSize: const Size.fromHeight(
                                    AppSizes.touchTarget,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.control,
                                    ),
                                  ),
                                ),
                                onPressed: routeHint.onTap,
                                child: Row(
                                  children: [
                                    Icon(routeHint.icon, size: 18),
                                    const SizedBox(width: AppSpacing.s),
                                    Expanded(
                                      child: Text(
                                        routeHint.label,
                                        style: AppTextStyles.subStrong,
                                      ),
                                    ),
                                    const Icon(
                                      CupertinoIcons.chevron_forward,
                                      size: 14,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ?stopCard,
                          if (isPanelExpanded.value) ...[
                            Divider(
                              height: _panelDividerThickness,
                              thickness: _panelDividerThickness,
                              color: colors.line,
                            ),
                            Expanded(
                              child: TabBarView(
                                controller: tabController,
                                children: [
                                  for (final (index, trip)
                                      in travel.trips.indexed)
                                    _TripPlaceList(
                                      onJournal: () => openTravelJournal(
                                        context,
                                        travel,
                                        tripId: trip.id,
                                      ),
                                      day: PhotoDay(
                                        trip: trip,
                                        date: travel.dateOfTrip(trip.tripOrder),
                                      ),
                                      places: trip.places,
                                      scope: scope,
                                      scrollController: index == safeTabIndex
                                          ? placeListController
                                          : null,
                                      onTapPlace: onTapPlace,
                                      onSearchPlace: onSearchPlace,
                                      onManualPin: () =>
                                          onManualPin(tripId: trip.id),
                                      onReorder: (oldIndex, newIndex) =>
                                          runMutation(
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
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // 상단 떠 있는 바
            Positioned(
              top: screenPadding.top + _searchBarTopGap,
              left: screenPadding.left + AppSpacing.l,
              right: screenPadding.right + AppSpacing.l,
              child: MapTopBar(
                onBack: () =>
                    Navigator.popUntil(context, ModalRoute.withName('/')),
                onSearch: onSearchPlace,
                onWishlist: planning == null
                    ? null
                    : () async {
                        final id = await chooseCandidates(selectedTrip.id);
                        if (!context.mounted || id == null) return;
                        focusedCamera.value = null;
                        selectTrip(id);
                        isPanelExpanded.value = true;
                        showMessage(l10n.wishAdded);
                      },
                onShare: onShare,
                onTravelMode: selectedTrip.places.isEmpty
                    ? null
                    : openTravelMode,
                onEditTravel: onEditTravel,
                onDeleteDay: tripCount > minTripDays ? onDeleteDay : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 펼치거나 접는 제목과 일차 선택, 사진으로 이동하는 버튼.
class _ItineraryHeader extends StatelessWidget {
  const _ItineraryHeader({
    required this.title,
    required this.code,
    required this.summary,
    required this.expanded,
    required this.onToggle,
    required this.onDragEnd,
    required this.photoCount,
    required this.onPhotos,
    required this.onRoute,
    required this.onTiming,
    required this.days,
    required this.onFirstPlace,
  });

  final String title;
  final String code;
  final String summary;
  final bool expanded;
  final VoidCallback onToggle;
  final GestureDragEndCallback onDragEnd;
  final int photoCount;
  final VoidCallback onPhotos;
  final VoidCallback? onRoute;
  final VoidCallback? onTiming;
  final DayPillRow days;
  final VoidCallback? onFirstPlace;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final material = MaterialLocalizations.of(context);
    final size = MediaQuery.sizeOf(context);
    // 높이가 짧을 때는 펼친 패널의 일차·사진·접기 버튼을 한 줄에 모아 목록 공간을 남긴다.
    final short = size.height - MediaQuery.paddingOf(context).vertical < 480;
    final compact = short && expanded;
    final titleSize = MediaQuery.textScalerOf(
      context,
    ).scale(AppTextStyles.panelTitle.fontSize!);
    final showCode =
        !short &&
        size.width >=
            12 * titleSize +
                (onTiming == null
                    ? 90
                    : onRoute == null
                    ? 172
                    : 262);
    final iconOnly =
        short || size.width < (onRoute == null ? 13 : 15) * titleSize;
    final photoButton = photoCount > 0
        ? PhotoJumpButton(photoCount: photoCount, onPressed: onPhotos)
        : null;
    final toggle = IconButton(
      onPressed: onToggle,
      tooltip: expanded
          ? material.expandedIconTapHint
          : material.collapsedIconTapHint,
      icon: Icon(
        expanded ? CupertinoIcons.chevron_down : CupertinoIcons.chevron_up,
        color: colors.inkMuted,
      ),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragEnd: onDragEnd,
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.m),
          const SheetHandle(),
          Padding(
            padding: EdgeInsets.fromLTRB(
              compact ? 0 : AppSpacing.screen,
              AppSpacing.s,
              AppSpacing.s,
              compact ? 0 : AppSpacing.m,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    label: compact ? title : null,
                    value: summary,
                    child: compact
                        ? days
                        : GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onToggle,
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.panelTitle.copyWith(
                                color: colors.ink,
                              ),
                            ),
                          ),
                  ),
                ),
                if (showCode) ...[
                  const SizedBox(width: AppSpacing.s),
                  ExcludeSemantics(
                    child: Text(
                      code,
                      style: AppTextStyles.monoLabelLarge.copyWith(
                        letterSpacing: 1,
                        color: colors.inkMuted,
                      ),
                    ),
                  ),
                ],
                if (onRoute != null)
                  if (iconOnly)
                    IconButton(
                      onPressed: onRoute,
                      tooltip: AppLocalizations.of(context).routeTitle,
                      icon: const Icon(Icons.route_outlined),
                    )
                  else
                    TextButton.icon(
                      style: AppButtonStyles.tool(colors),
                      onPressed: onRoute,
                      icon: const Icon(
                        Icons.route_outlined,
                        size: AppSizes.icon,
                      ),
                      label: Text(AppLocalizations.of(context).dayRoute),
                    ),
                if (onTiming != null)
                  if (iconOnly)
                    IconButton(
                      onPressed: onTiming,
                      tooltip: AppLocalizations.of(context).dayTiming,
                      icon: const Icon(CupertinoIcons.clock),
                    )
                  else
                    TextButton.icon(
                      style: AppButtonStyles.tool(colors),
                      onPressed: onTiming,
                      icon: const Icon(
                        CupertinoIcons.clock,
                        size: AppSizes.icon,
                      ),
                      label: Text(AppLocalizations.of(context).dayTiming),
                    ),
                if (short && photoButton != null)
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: size.width * .30),
                    child: photoButton,
                  ),
                toggle,
              ],
            ),
          ),
          if (!compact) days,
          if (onFirstPlace != null)
            CollapsedEmptyDayPrompt(onSearchPlace: onFirstPlace!),
          if (!short && photoButton != null)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(
                  right: AppSpacing.screen - AppSpacing.m,
                ),
                child: photoButton,
              ),
            )
          else
            const SizedBox(height: AppSpacing.s),
        ],
      ),
    );
  }
}

/// 한 일차의 목록. 보이는 일차의 장소만 다시 찾는다.
class _TripPlaceList extends ConsumerWidget {
  const _TripPlaceList({
    required this.onJournal,
    required this.day,
    required this.places,
    required this.scope,
    required this.scrollController,
    required this.onTapPlace,
    required this.onSearchPlace,
    required this.onManualPin,
    required this.onReorder,
  });

  final PhotoDay day;
  final VoidCallback onJournal;
  final List<ModelPlace> places;
  final _ResolveScope scope;

  /// 선택된 일차에만 붙는다(사진 섹션으로 스크롤할 때 쓴다).
  final ScrollController? scrollController;
  final ValueChanged<PlaceView> onTapPlace;
  final VoidCallback onSearchPlace;
  final VoidCallback onManualPin;
  final void Function(int oldIndex, int newIndex) onReorder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final views = _watchPlaceViews(ref, places, scope);
    return ListPlaces(
      footer: PhotoDayFooter(day: day, onJournal: onJournal),
      places: views,
      scrollController: scrollController,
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
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.m,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: colors.ticket,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: AppShadows.floating,
      ),
      child: Text(
        AppLocalizations.of(context).mapPinsReady(ready, total),
        style: AppTextStyles.caption.copyWith(color: colors.inkSub),
      ),
    );
  }
}
