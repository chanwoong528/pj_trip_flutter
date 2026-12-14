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
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/map_view_model.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/city_code.dart';
import 'package:pj_trip/screens/screen_map.dart';
import 'package:pj_trip/services/service_search.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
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

/// 여행 만들기: 여행지(도시)를 검색해 고르고, 이름·기간·시작일을 입력한다.
/// 이름은 고른 도시명으로 채우고, 기간은 1일이 기본이며 시작일은 선택이다.
class ScreenTravelHook extends HookConsumerWidget {
  const ScreenTravelHook({super.key, this.presetDestination});

  /// 홈 캐러셀에서 도시를 골라 들어온 경우 미리 선택된 여행지.
  final PlaceCandidate? presetDestination;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final serviceSearch = useMemoized(ServiceSearch.new);

    final destination = useState<PlaceCandidate?>(presetDestination);
    final searchController = useTextEditingController();
    final travelNameController = useTextEditingController(
      text: presetDestination?.title ?? '',
    );
    // 사용자가 이름을 직접 고친 뒤에는 도시를 다시 골라도 덮어쓰지 않는다.
    final isNameEditedByUser = useRef(false);
    final dayCount = useState(defaultTripDays);
    final startDate = useState<DateTime?>(null);
    final searchResults = useState<List<PlaceCandidate>>([]);
    final isSearching = useState(false);
    final isSaving = useState(false);

    void showMessage(String message, {bool isError = false}) {
      showAppSnackBar(context, message, isError: isError);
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
        showMessage(searchErrorMessage(l10n, error), isError: true);
      } finally {
        if (context.mounted) isSearching.value = false;
      }
    }

    void onSelectCity(PlaceCandidate city) {
      destination.value = city;
      searchResults.value = [];
      if (!isNameEditedByUser.value) travelNameController.text = city.title;
    }

    void onTravelNameChanged(String name) {
      // 이름을 모두 지우면 다시 도시명으로 자동 입력되게 한다.
      isNameEditedByUser.value = name.trim().isNotEmpty;
    }

    Future<void> onCreateTravel() async {
      final selectedDestination = destination.value;
      if (selectedDestination == null) return;

      final travelName = travelNameController.text.trim();
      if (travelName.isEmpty) {
        showMessage(l10n.enterTripName, isError: true);
        return;
      }

      // await 뒤에는 화면이 이미 닫혔을 수 있으므로 ref는 미리 읽어 둔다.
      final repository = ref.read(travelRepositoryProvider);
      final currentTravel = ref.read(currentTravelProvider.notifier);
      isSaving.value = true;
      try {
        final travelId = await repository.createTravel(
          travelName: travelName,
          destination: selectedDestination,
          dayCount: dayCount.value,
          startDate: startDate.value,
        );
        // 화면이 닫혔어도 홈 목록은 갱신되도록 커밋 직후 바로 다시 읽는다(목록 무효화 포함).
        await currentTravel.selectById(travelId);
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

    // 지도 상단 바와 같은 떠 있는 검색 바: [뒤로][검색 입력][검색 실행].
    final searchBar = FloatingSurface(
      height: AppSizes.floatingBarHeight,
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: const Icon(CupertinoIcons.chevron_back),
          ),
          Expanded(
            child: CustomTextField(
              controller: searchController,
              hintText: l10n.whereTo,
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
              onPressed: onSearchCity,
              tooltip: l10n.whereTo,
              icon: Icon(CupertinoIcons.search, color: colors.inkSub),
            ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
    );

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
                isKorea: isInKorea(mapLat, mapLng),
                camera: camera,
                searchedMarker: searchedMarker,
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
                        if (selectedDestination != null)
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: _FormSheet(
                              child: TravelCreateForm(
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
                                onSubmit: onCreateTravel,
                              ),
                            ),
                          ),
                        // 검색 결과는 입력 시트 위에 뜬다.
                        if (searchResults.value.isNotEmpty)
                          Positioned(
                            top: 0,
                            left: _searchSidePadding,
                            right: _searchSidePadding,
                            child: searchResultList,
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
    required this.destination,
    required this.nameController,
    required this.onNameChanged,
    required this.dayCount,
    required this.onDayCountChanged,
    required this.startDate,
    required this.onStartDateChanged,
    required this.isSaving,
    required this.onSubmit,
  });

  final PlaceCandidate destination;
  final TextEditingController nameController;

  /// 사용자가 이름 칸을 직접 고쳤을 때만 불린다.
  final ValueChanged<String> onNameChanged;
  final int dayCount;
  final ValueChanged<int> onDayCountChanged;
  final DateTime? startDate;
  final ValueChanged<DateTime?> onStartDateChanged;
  final bool isSaving;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final isStartDateExpanded = useState(startDate != null);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: TicketCodeLabel(
            '$kDepartureCityCode → ${cityCodeOf(destination.title)}',
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          destination.title,
          style: AppTextStyles.cityTitle.copyWith(color: colors.ink),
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
            onChanged: onNameChanged,
            textInputAction: TextInputAction.done,
            style: AppTextStyles.body.copyWith(color: colors.ink),
          ),
        ),
        const SizedBox(height: AppSpacing.l),
        TripDaysStepper(dayCount: dayCount, onChanged: onDayCountChanged),
        const SizedBox(height: AppSpacing.s),
        if (isStartDateExpanded.value)
          StartDateField(
            date: startDate,
            dayCount: dayCount,
            onChanged: onStartDateChanged,
          )
        else
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => isStartDateExpanded.value = true,
              child: Text(l10n.setStartDate),
            ),
          ),
        const SizedBox(height: AppSpacing.l),
        PrimaryButton(
          onPressed: onSubmit,
          isLoading: isSaving,
          label: l10n.createTrip,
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
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final canDecrease = dayCount > minTripDays;
    final canIncrease = dayCount < maxTripDays;
    final dayCountText = l10n.tripDayCount(dayCount);

    return Row(
      children: [
        Expanded(
          child: Text(
            l10n.howManyDays,
            style: AppTextStyles.body.copyWith(color: colors.ink),
          ),
        ),
        CircleIconButton(
          onPressed: canDecrease ? () => onChanged(dayCount - 1) : null,
          tooltip: l10n.decreaseDay,
          icon: Icons.remove_rounded,
        ),
        Semantics(
          liveRegion: true,
          label: '${l10n.howManyDays} $dayCountText',
          excludeSemantics: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: _stepperValueMinWidth),
            child: Text(
              dayCountText,
              textAlign: TextAlign.center,
              style: AppTextStyles.headline.copyWith(color: colors.ink),
            ),
          ),
        ),
        CircleIconButton(
          onPressed: canIncrease ? () => onChanged(dayCount + 1) : null,
          tooltip: l10n.increaseDay,
          icon: Icons.add_rounded,
        ),
      ],
    );
  }
}
