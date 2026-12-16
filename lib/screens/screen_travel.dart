import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:pj_trip/components/map/trip_map.dart';
import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/custom_text_field.dart';
import 'package:pj_trip/components/ui/start_date_field.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/constant/constant.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/map_view_model.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/db/planning_store.dart';
import 'package:pj_trip/components/ui/trip_drafts.dart';
import 'package:pj_trip/components/ui/travel_start.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/city_code.dart';
import 'package:pj_trip/screens/screen_map.dart';
import 'package:pj_trip/screens/screen_course.dart';
import 'package:pj_trip/screens/screen_course_plan.dart';
import 'package:pj_trip/services/service_search.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/map_sdk.dart';
import 'package:pj_trip/store/pods_place_view.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:pj_trip/utils/camera_math.dart';
import 'package:pj_trip/utils/geo.dart';
import 'package:pj_trip/utils/safe_log.dart';
import 'package:pj_trip/utils/search_error_message.dart';

// 여행지를 고르기 전에 지도가 보여줄 기본 위치(서울).
const double _defaultLat = 37.5665;
const double _defaultLng = 126.9780;

const double _searchResultsMaxHeight = 280;
const double _searchSidePadding = AppSpacing.l;
const double _sectionGap = AppSpacing.s;
const double _stepperValueMinWidth = 56;

/// 기간을 건드리지 않아도 만들 수 있도록 1일로 시작한다. 지도에서 일차를 쉽게 늘릴 수 있다.
const int defaultTripDays = 1;

/// 도시 이름이 로컬 목록에 정확히 일치하거나 직접 공유한 핀이 있는
/// 경우만 지도를 채운다. 장소 ID에서 좌표나 지점을 추측하지 않는다.
PlaceCandidate? courseDestination(TravelCourse course, String languageCode) {
  if (course.localCity != null) return course.localCity;
  for (final city in representativeCities) {
    if (course.city == city.name ||
        course.city.toLowerCase() == city.englishName.toLowerCase()) {
      final candidate = city.toPlaceCandidate(languageCode: languageCode);
      if (course.compatibleWith(isInKorea(candidate.lat, candidate.lng))) {
        return candidate;
      }
    }
  }
  final pin = course.stops.map((stop) => stop.place.pin).nonNulls.firstOrNull;
  if (pin == null ||
      course.city.isEmpty ||
      !course.compatibleWith(isInKorea(pin.lat, pin.lng))) {
    return null;
  }
  return PlaceCandidate(
    title: course.city,
    address: '',
    lat: pin.lat,
    lng: pin.lng,
  );
}

Future<void> startCourseTravel(
  BuildContext context, {
  TravelCourse? initial,
}) async {
  final navigator = Navigator.of(context);
  final session = CourseEditorSession();
  final course = await pickCourse(context, initial: initial, session: session);
  if (course == null || !navigator.mounted) return;
  await navigator.push<void>(
    MaterialPageRoute(
      builder: (_) => ScreenTravelHook(initialCourse: course, editor: session),
    ),
  );
}

/// [createOrReopenTravel]의 결과.
sealed class CreateTravelOutcome {
  const CreateTravelOutcome();
}

/// 저장하고 열었다.
class TravelOpened extends CreateTravelOutcome {
  const TravelOpened(this.travelId);

  final int travelId;
}

/// 저장은 됐지만 열지 못했다. 다시 시도할 때는 이 ID를 연다.
class TravelSavedButNotOpened extends CreateTravelOutcome {
  const TravelSavedButNotOpened(this.travelId);

  final int travelId;
}

/// 저장 자체가 실패했다. 아무것도 만들어지지 않았다.
class TravelCreateFailed extends CreateTravelOutcome {
  const TravelCreateFailed();
}

/// 여행을 만들고 연다. [savedTravelId]가 있으면 새로 만들지 않고 그 여행을 다시 연다.
///
/// 만들기와 열기의 실패를 나눠, 열기만 실패했을 때 다시 눌러 같은 여행이 두 번 생기지 않게 한다.
Future<CreateTravelOutcome> createOrReopenTravel({
  required int? savedTravelId,
  required Future<int> Function() create,
  required Future<void> Function(int travelId) open,
}) async {
  var travelId = savedTravelId;
  if (travelId == null) {
    try {
      travelId = await create();
    } catch (error) {
      logErrorSafely('Failed to create travel', error);
      return const TravelCreateFailed();
    }
  }

  try {
    await open(travelId);
    return TravelOpened(travelId);
  } catch (error) {
    logErrorSafely('Failed to open the created travel', error);
    return TravelSavedButNotOpened(travelId);
  }
}

/// 여행 만들기: 여행지(도시)를 검색해 고르고, 이름·기간·시작일을 입력한다.
/// 이름은 고른 도시명으로 채우고, 기간은 1일이 기본이며 시작일은 선택이다.
class ScreenTravelHook extends HookConsumerWidget {
  const ScreenTravelHook({
    super.key,
    this.presetDestination,
    this.initialCourse,
    this.editor,
  });
  final TravelCourse? initialCourse;
  final CourseEditorSession? editor;

  /// 홈 캐러셀에서 도시를 골라 들어온 경우 미리 선택된 여행지.
  final PlaceCandidate? presetDestination;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final serviceSearch = ref.watch(serviceSearchProvider);
    final languageCode = Localizations.localeOf(context).languageCode;

    final course = useState(initialCourse);
    // 일차별로 재배치하면 원문 편집 스냅샷이 없다. 잠시 뺀 결과도 생성 전에는 복원한다.
    final heldCourse = useRef<TravelCourse?>(null);
    final session = useRef(editor ?? CourseEditorSession());
    final beforePlan =
        useState<
          ({TravelCourse course, CourseEditorSession session, int days})?
        >(null);
    final destination = useState<PlaceCandidate?>(
      presetDestination ??
          (initialCourse == null
              ? null
              : courseDestination(initialCourse!, languageCode)),
    );
    final searchController = useTextEditingController();
    final searchFocus = useFocusNode();
    final query = useListenableSelector(
      searchController,
      () => searchController.text.trim(),
    );
    final latestRequestId = useRef(0);
    final travelNameController = useTextEditingController(
      text: initialCourse?.localCity != null
          ? l10n.courseCopyTitle(initialCourse!.title)
          : initialCourse?.title ?? presetDestination?.title ?? '',
    );
    // 사용자가 이름을 직접 고친 뒤에는 도시를 다시 골라도 덮어쓰지 않는다.
    final isNameEditedByUser = useRef(initialCourse?.title.isNotEmpty ?? false);
    final dayCount = useState(initialCourse?.duration ?? defaultTripDays);
    final startDate = useState<DateTime?>(null);
    final searchResults = useState<List<PlaceCandidate>>([]);
    final isSearching = useState(false);
    final isSaving = useState(false);
    // 저장은 됐지만 열지 못한 여행. 있으면 만들기 버튼이 새로 만들지 않고 이 여행을 연다.
    final savedTravelId = useState<int?>(null);
    final canEdit = !isSaving.value && savedTravelId.value == null;
    final store = ref.watch(planningStoreProvider);
    final draftKey = useState(useMemoized(PlanningStore.newKey));
    final writer = useMemoized(() => DraftWriter(store), [store]);
    final startedDraft = useRef(false);
    final originalName = useRef(travelNameController.text);
    final originalCity = useRef(destination.value);
    final draftStatus = useState<bool?>(null);
    final draftName = useListenableSelector(
      travelNameController,
      () => travelNameController.text,
    );
    useEffect(
      () {
        if (!canEdit || store == null) return null;
        // 홈의 추천 도시를 눌러 화면만 살펴본 경우 빈 초안을 만들지 않는다.
        if (!startedDraft.value &&
            identical(destination.value, originalCity.value) &&
            draftName == originalName.value &&
            identical(course.value, initialCourse) &&
            heldCourse.value == null &&
            dayCount.value == (initialCourse?.duration ?? defaultTripDays) &&
            startDate.value == null) {
          return null;
        }
        final draft = TripDraft(
          key: draftKey.value,
          name: draftName,
          days: dayCount.value,
          date: startDate.value,
          destination: destination.value,
          course: course.value ?? heldCourse.value,
          held: course.value == null && heldCourse.value != null,
        );
        if (draft.meaningful) startedDraft.value = true;
        writer.update(draft, (ok) {
          if (context.mounted) draftStatus.value = ok;
        });
        return null;
      },
      [
        store,
        draftKey.value,
        draftName,
        dayCount.value,
        startDate.value,
        destination.value,
        course.value,
        canEdit,
      ],
    );

    void showMessage(String message, {bool isError = false}) {
      showAppSnackBar(context, message, isError: isError);
    }

    void resetSearch() {
      latestRequestId.value++;
      isSearching.value = false;
      searchResults.value = const [];
    }

    // 사용자가 검색을 제출할 때만 호출하고, 입력을 바꾸면 이전 응답을 무시한다.
    Future<void> onSearchCity() async {
      final submittedQuery = searchController.text.trim();
      if (isSearching.value || !canEdit) return;
      if (submittedQuery.isEmpty) {
        searchFocus.requestFocus();
        return;
      }
      final requestId = ++latestRequestId.value;
      bool isLatest() => context.mounted && latestRequestId.value == requestId;

      FocusManager.instance.primaryFocus?.unfocus();
      isSearching.value = true;
      searchResults.value = const [];
      try {
        final results = await serviceSearch.searchCity(
          submittedQuery,
          languageCode: languageCode,
        );
        if (!isLatest()) return;
        searchResults.value = results;
        if (results.isEmpty) showMessage(l10n.noSearchResults);
      } on SearchException catch (error) {
        if (!isLatest()) return;
        logErrorSafely('City search failed', error);
        showMessage(searchErrorMessage(l10n, error), isError: true);
      } finally {
        if (isLatest()) isSearching.value = false;
      }
    }

    void onSelectCity(PlaceCandidate city) {
      if (course.value?.compatibleWith(isInKorea(city.lat, city.lng)) ==
          false) {
        showMessage(l10n.courseWrongCity, isError: true);
        return;
      }
      FocusManager.instance.primaryFocus?.unfocus();
      resetSearch();
      searchController.clear();
      beforePlan.value = null;
      destination.value = city;
      if (!isNameEditedByUser.value) travelNameController.text = city.title;
    }

    void onTravelNameChanged(String name) {
      // 이름을 모두 지우면 다시 도시명으로 자동 입력되게 한다.
      isNameEditedByUser.value = name.trim().isNotEmpty;
    }

    Future<void> arrange() async {
      final previous = course.value;
      final city = destination.value;
      if (!canEdit || previous == null || city == null) return;
      FocusScope.of(context).unfocus();
      final result = await planCourse(
        context,
        course: previous,
        city: city,
        initialDays: dayCount.value,
        startDate: startDate.value,
      );
      if (!context.mounted || result == null) return;
      beforePlan.value = (
        course: previous,
        session: session.value,
        days: dayCount.value,
      );
      session.value = CourseEditorSession();
      course.value = result;
      if (result.duration > 1) dayCount.value = result.duration;
    }

    void undoPlan() {
      final old = beforePlan.value;
      if (old == null) return;
      session.value = old.session;
      course.value = old.course;
      dayCount.value = old.days;
      beforePlan.value = null;
    }

    Future<void> editCourse() async {
      if (!canEdit) return;
      final original = course.value ?? heldCourse.value;
      final result = await pickCourse(
        context,
        initial: original,
        session: session.value,
        startWithList: original == null,
      );
      if (!context.mounted || result == null) return;
      final city = destination.value;
      if (city == null ||
          (original != null && result.city != original.city) ||
          !result.compatibleWith(isInKorea(city.lat, city.lng))) {
        resetSearch();
        searchController.clear();
        destination.value = courseDestination(result, languageCode);
      }
      if (travelNameController.text.trim() == original?.title) {
        travelNameController.text = result.title.isNotEmpty
            ? result.title
            : destination.value?.title ?? '';
        isNameEditedByUser.value = result.title.isNotEmpty;
      }
      heldCourse.value = null;
      course.value = result;
      if (result.duration > 1 || original?.duration != 1 && original != null) {
        dayCount.value = result.duration;
      }
      beforePlan.value = null;
      if (original == null &&
          (result.stops.any((s) => !s.linked) ||
              (dayCount.value > 1 && result.stops.length > 1))) {
        await arrange();
      }
    }

    Future<void> onCreateTravel() async {
      final selectedDestination = destination.value;
      if (selectedDestination == null || isSaving.value) return;

      final travelName = travelNameController.text.trim();
      if (travelName.isEmpty) {
        showMessage(l10n.enterTripName, isError: true);
        return;
      }

      // await 뒤에는 화면이 이미 닫혔을 수 있으므로 ref는 미리 읽어 둔다.
      final repository = ref.read(travelRepositoryProvider);
      final currentTravel = ref.read(currentTravelProvider.notifier);
      FocusManager.instance.primaryFocus?.unfocus();
      isSaving.value = true;
      await writer.flush;
      if (!context.mounted) return;
      final outcome = await createOrReopenTravel(
        savedTravelId: savedTravelId.value,
        create: () => course.value == null
            ? repository.createTravel(
                heldCourse: heldCourse.value,
                draftKey: store == null ? null : draftKey.value,
                travelName: travelName,
                destination: selectedDestination,
                dayCount: dayCount.value,
                startDate: startDate.value,
              )
            : repository.createFromCourse(
                draftKey: store == null ? null : draftKey.value,
                travelName: travelName,
                destination: selectedDestination,
                course: course.value!,
                dayCount: dayCount.value,
                startDate: startDate.value,
              ),
        // 화면이 닫혔어도 홈 목록은 갱신되도록 커밋 직후 바로 다시 읽는다(목록 무효화 포함).
        open: currentTravel.selectById,
      );
      if (!context.mounted) return;

      switch (outcome) {
        case TravelOpened():
          // 이전 안내가 지도 하단의 첫 장소 검색 버튼을 가리지 않게 한다.
          ScaffoldMessenger.of(context).clearSnackBars();
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const ScreenMapHook()),
          );
        case TravelSavedButNotOpened(:final travelId):
          // 다시 누르면 새로 만들지 않고 이 여행을 다시 연다.
          savedTravelId.value = travelId;
          isSaving.value = false;
          showMessage(l10n.travelSavedOpenFailed, isError: true);
        case TravelCreateFailed():
          isSaving.value = false;
          showMessage(l10n.errorOccurred, isError: true);
      }
    }

    final selectedDestination = destination.value;
    final unlinked = course.value?.stops.where((s) => !s.linked).length ?? 0;
    final review = course.value == null
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WeakButton(
                key: const ValueKey('review-trip-course'),
                onPressed: canEdit ? editCourse : null,
                icon: CupertinoIcons.list_bullet,
                label: l10n.courseSummary(
                  l10n.tripDayCount(dayCount.value),
                  course.value!.stops.length,
                ),
              ),
              if (course.value!.duration == 1 && dayCount.value > 1)
                Text(
                  l10n.courseFirstDayOnly,
                  style: AppTextStyles.caption.copyWith(color: colors.inkSub),
                ),
              if (unlinked > 0 ||
                  (course.value!.duration == 1 &&
                      course.value!.stops.length > 1))
                TextButton.icon(
                  key: const ValueKey('arrange-course'),
                  onPressed: canEdit ? arrange : null,
                  icon: const Icon(Icons.route_outlined),
                  label: Text(
                    unlinked > 0
                        ? l10n.coursePlanFix(unlinked)
                        : l10n.coursePlanAgain,
                  ),
                ),
              if (beforePlan.value != null)
                TextButton(
                  onPressed: canEdit ? undoPlan : null,
                  child: Text(l10n.coursePlanUndo),
                ),
              if (initialCourse == null)
                TextButton(
                  key: const ValueKey('set-aside-course'),
                  onPressed: canEdit
                      ? () {
                          beforePlan.value = null;
                          heldCourse.value = course.value;
                          course.value = null;
                        }
                      : null,
                  child: Text(l10n.courseSetAside),
                ),
            ],
          );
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

    // 지도 상단 바와 같은 떠 있는 검색 바: [뒤로][검색 입력][검색 실행].
    final searchBar = FloatingSurface(
      height: CustomTextField.floatingHeight(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: const Icon(CupertinoIcons.chevron_back),
          ),
          Expanded(
            child: CustomTextField(
              controller: searchController,
              focusNode: searchFocus,
              hintText: l10n.whereTo,
              enabled: canEdit,
              onChanged: (_) => resetSearch(),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).deleteButtonTooltip,
                      icon: const Icon(
                        CupertinoIcons.xmark_circle_fill,
                        size: 18,
                      ),
                      onPressed: () {
                        searchController.clear();
                        resetSearch();
                        searchFocus.requestFocus();
                      },
                    ),
              isFilled: false,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onSearchCity(),
            ),
          ),
          if (isSearching.value)
            const SizedBox.square(
              dimension: AppSizes.touchTarget,
              child: CupertinoActivityIndicator(),
            )
          else
            IconButton(
              onPressed: canEdit ? onSearchCity : null,
              tooltip: l10n.whereTo,
              icon: Icon(CupertinoIcons.search, color: colors.inkSub),
            ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
    );

    // 기본 여행지는 기기에 있어 통신이 끊겨도 선택할 수 있다.
    final quickCities = representativeCities
        .where(
          (city) =>
              city.name.contains(query) ||
              city.englishName.toLowerCase().contains(query.toLowerCase()),
        )
        .toList();
    final searchResultList = ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: _searchResultsMaxHeight),
      child: FloatingSurface(
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          shrinkWrap: true,
          itemCount: searchResults.value.length,
          separatorBuilder: (context, index) =>
              const InsetDivider(indent: AppSpacing.l),
          itemBuilder: (context, index) {
            final city = searchResults.value[index];
            return Pressable(
              onTap: () => onSelectCity(city),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.l,
                  vertical: AppSpacing.m,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      city.title,
                      style: AppTextStyles.rowTitle.copyWith(color: colors.ink),
                    ),
                    if (city.address.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        city.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          color: colors.inkMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );

    final domestic = isInKorea(mapLat, mapLng);
    final viewFailed = useState(false);
    final mapOffline =
        ref.watch(mapRetryProvider(domestic)) != null ||
        (domestic && viewFailed.value);
    final searching =
        query.isNotEmpty || MediaQuery.viewInsetsOf(context).bottom > 0;
    // 지도가 없을 때는 장소 목록, 임시 저장, 도시 선택을 한 번에 스크롤한다.
    // 아래 시트가 큰 글씨나 작은 화면에서 첫 버튼을 가리지 않게 한다.
    final inlineOptions =
        mapOffline && !searching && selectedDestination == null;
    final quickOptions =
        (selectedDestination == null || query.isNotEmpty) &&
            searchResults.value.isEmpty &&
            quickCities.isNotEmpty
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (store != null &&
                  selectedDestination == null &&
                  query.isEmpty &&
                  course.value == null &&
                  heldCourse.value == null)
                TripDrafts(
                  store: store,
                  onRestore: (draft) {
                    resetSearch();
                    searchController.clear();
                    FocusScope.of(context).unfocus();
                    draftKey.value = draft.key;
                    travelNameController.text = draft.name;
                    isNameEditedByUser.value = true;
                    destination.value = draft.destination;
                    dayCount.value = draft.days;
                    startDate.value = draft.date;
                    session.value = CourseEditorSession();
                    heldCourse.value = draft.held ? draft.course : null;
                    course.value = draft.held ? null : draft.course;
                    beforePlan.value = null;
                    showMessage(l10n.draftRestored);
                  },
                ),
              if (review != null) ...[
                review,
                const SizedBox(height: AppSpacing.m),
              ],
              FieldLabel(
                label: review == null
                    ? l10n.quickDestinations
                    : l10n.coursePickCity,
                child: Wrap(
                  spacing: AppSpacing.s,
                  children: [
                    for (final city in quickCities)
                      ActionChip(
                        label: Text(city.nameFor(languageCode)),
                        onPressed: () => onSelectCity(
                          city.toPlaceCandidate(languageCode: languageCode),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          )
        : null;

    // 지도는 밝은 색이라 다크 모드에서도 상태 표시줄 글자를 어둡게 둔다.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        // 키보드가 올라오면 본문이 줄어들고, 입력 시트는 그 안에서 스크롤된다.
        resizeToAvoidBottomInset: true,
        body: Stack(
          children: [
            Positioned.fill(
              child: TripMap(
                isKorea: domestic,
                onViewErrorChanged: (failed) => viewFailed.value = failed,
                camera: camera,
                searchedMarker: searchedMarker,
                unavailableBuilder: (retry) => TravelStart(
                  retry: retry,
                  destination: selectedDestination,
                  course: course.value,
                  onChoose: canEdit ? onSelectCity : null,
                  onList: canEdit ? editCourse : null,
                  searchHeight:
                      CustomTextField.floatingHeight(context) + _sectionGap * 2,
                  searching: searching,
                  options: inlineOptions ? quickOptions : null,
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: _sectionGap),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: _searchSidePadding,
                    ),
                    child: searchBar,
                  ),
                  const SizedBox(height: _sectionGap),
                  // 검색창 아래 남은 공간. 입력 시트는 이 안에서만 커지므로
                  // 키보드가 올라와도 뒤로 버튼·검색창을 덮지 않는다.
                  Expanded(
                    child: Stack(
                      children: [
                        if (selectedDestination != null && query.isEmpty)
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: _FormSheet(
                              child: TravelCreateForm(
                                draftStatus: draftStatus.value,
                                courseSummary: review,
                                heldCount: heldCourse.value?.stops.length ?? 0,
                                onStartList: canEdit ? editCourse : null,
                                destination: selectedDestination,
                                nameController: travelNameController,
                                onNameChanged: onTravelNameChanged,
                                dayCount: dayCount.value,
                                onDayCountChanged: (count) =>
                                    dayCount.value = count,
                                startDate: startDate.value,
                                onStartDateChanged: (date) =>
                                    startDate.value = date,
                                isSaving: isSaving.value,
                                isSavedButNotOpened:
                                    savedTravelId.value != null,
                                onSubmit: onCreateTravel,
                              ),
                            ),
                          ),
                        if (quickOptions != null && !inlineOptions)
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: _FormSheet(child: quickOptions),
                          ),
                        if (searchResults.value.isNotEmpty)
                          Align(
                            alignment: Alignment.topCenter,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: _searchSidePadding,
                              ),
                              child: searchResultList,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 지도 위 아래쪽 입력 시트. 내용이 남은 공간보다 길면 스크롤된다.
class _FormSheet extends StatelessWidget {
  const _FormSheet({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
        boxShadow: AppShadows.panel,
      ),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.xxl,
          AppSpacing.screen,
          AppSpacing.m + MediaQuery.paddingOf(context).bottom,
        ),
        child: child,
      ),
    );
  }
}

/// 여행 만들기 입력: 여행지, 이름, 기간(스테퍼), 시작일(선택, 접힘), 만들기 버튼.
/// 스크롤 가능한 부모 안에 두는 것을 전제로 높이를 내용에 맞춘다.
class TravelCreateForm extends HookWidget {
  const TravelCreateForm({
    super.key,
    this.courseSummary,
    this.draftStatus,
    this.onStartList,
    this.heldCount = 0,
    required this.destination,
    required this.nameController,
    required this.onNameChanged,
    required this.dayCount,
    required this.onDayCountChanged,
    required this.startDate,
    required this.onStartDateChanged,
    required this.isSaving,
    this.isSavedButNotOpened = false,
    required this.onSubmit,
  });

  final PlaceCandidate destination;
  final Widget? courseSummary;
  final bool? draftStatus;
  final VoidCallback? onStartList;
  final int heldCount;
  final TextEditingController nameController;

  /// 사용자가 이름 칸을 직접 고쳤을 때만 불린다.
  final ValueChanged<String> onNameChanged;
  final int dayCount;
  final ValueChanged<int> onDayCountChanged;
  final DateTime? startDate;
  final ValueChanged<DateTime?> onStartDateChanged;
  final bool isSaving;

  /// 여행은 저장됐지만 열지 못했을 때. 버튼이 "다시 열기"로 바뀐다.
  final bool isSavedButNotOpened;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final isStartDateExpanded = useState(startDate != null);
    final canEdit = !isSaving && !isSavedButNotOpened;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.s,
          children: [
            ExcludeSemantics(
              child: TicketCodeLabel(
                '$kDepartureCityCode → ${cityCodeOf(destination.title)}',
              ),
            ),
            if (draftStatus != null && !isSavedButNotOpened)
              Text(
                draftStatus! ? l10n.draftSaved : l10n.draftFailed,
                style: AppTextStyles.caption.copyWith(
                  color: draftStatus! ? colors.inkSub : colors.danger,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          destination.title,
          style: AppTextStyles.panelTitle.copyWith(color: colors.ink),
        ),
        if (destination.address.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            destination.address,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.subRegular.copyWith(color: colors.inkSub),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        FieldLabel(
          label: l10n.tripNameLabel,
          child: TextField(
            controller: nameController,
            enabled: canEdit,
            onChanged: onNameChanged,
            textInputAction: TextInputAction.done,
            style: AppTextStyles.body.copyWith(color: colors.ink),
          ),
        ),
        const SizedBox(height: AppSpacing.l),
        courseSummary ??
            TripDaysStepper(
              dayCount: dayCount,
              onChanged: canEdit ? onDayCountChanged : null,
            ),
        if (courseSummary == null && onStartList != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('new-trip-list'),
              onPressed: onStartList,
              icon: const Icon(CupertinoIcons.list_bullet),
              label: Text(
                heldCount > 0 ? l10n.courseResumeList : l10n.coursePlanQuickAdd,
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.s),
        if (heldCount > 0)
          Text(
            l10n.wishCarry(heldCount),
            style: AppTextStyles.subRegular.copyWith(color: colors.inkSub),
          ),
        if (isStartDateExpanded.value)
          IgnorePointer(
            ignoring: !canEdit,
            child: StartDateField(
              date: startDate,
              dayCount: dayCount,
              onChanged: onStartDateChanged,
            ),
          )
        else
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: canEdit
                  ? () => isStartDateExpanded.value = true
                  : null,
              child: Text(l10n.setStartDate),
            ),
          ),
        const SizedBox(height: AppSpacing.l),
        if (isSavedButNotOpened) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.travelSavedOpenFailed,
              style: AppTextStyles.subRegular.copyWith(color: colors.inkSub),
            ),
          ),
          const SizedBox(height: AppSpacing.s),
        ],
        PrimaryButton(
          onPressed: onSubmit,
          isLoading: isSaving,
          label: isSavedButNotOpened
              ? l10n.reopenTrip
              : courseSummary == null
              ? l10n.createTrip
              : l10n.courseNew,
        ),
      ],
    );
  }
}

/// 여행 기간 − N일 + 스테퍼. [minTripDays]~[maxTripDays] 밖으로는 못 간다.
class TripDaysStepper extends StatelessWidget {
  const TripDaysStepper({
    super.key,
    required this.dayCount,
    required this.onChanged,
  });

  final int dayCount;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final canDecrease = onChanged != null && dayCount > minTripDays;
    final canIncrease = onChanged != null && dayCount < maxTripDays;
    final dayCountText = l10n.tripDayCount(dayCount);

    // 기간 라벨이 한 글자씩 꺾이기 전에 조절부 전체를 다음 줄로 내린다.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.m,
      runSpacing: AppSpacing.xs,
      children: [
        Text(
          l10n.howManyDays,
          style: AppTextStyles.body.copyWith(color: colors.ink),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleIconButton(
              onPressed: canDecrease ? () => onChanged!(dayCount - 1) : null,
              tooltip: l10n.decreaseDay,
              icon: Icons.remove_rounded,
            ),
            Flexible(
              child: Semantics(
                liveRegion: true,
                label: '${l10n.howManyDays} $dayCountText',
                excludeSemantics: true,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: _stepperValueMinWidth,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      dayCountText,
                      maxLines: 1,
                      style: AppTextStyles.headline.copyWith(color: colors.ink),
                    ),
                  ),
                ),
              ),
            ),
            CircleIconButton(
              onPressed: canIncrease ? () => onChanged!(dayCount + 1) : null,
              tooltip: l10n.increaseDay,
              icon: Icons.add_rounded,
            ),
          ],
        ),
      ],
    );
  }
}
