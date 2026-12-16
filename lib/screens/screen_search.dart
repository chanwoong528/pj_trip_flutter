import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_save_place.dart';
import 'package:pj_trip/components/ui/day_choice_chips.dart';
import 'package:pj_trip/components/ui/google_attribution.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/db/planning_store.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/services/course_reader.dart';
import 'package:pj_trip/screens/screen_course.dart';
import 'package:pj_trip/screens/screen_course_plan.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/domestic_place_search.dart';
import 'package:pj_trip/services/service_search.dart';
import 'package:pj_trip/store/pods_place_view.dart';
import 'package:pj_trip/utils/pasted_place_query.dart';
import 'package:pj_trip/utils/safe_log.dart';

/// 검색 화면을 떠나며 지도에 넘기는 결과.
sealed class SearchExit {
  const SearchExit();
}

/// 다시 연결 모드에서 결과 행을 골랐다.
final class SearchPicked extends SearchExit {
  const SearchPicked(this.candidate);

  final PlaceCandidate candidate;
}

/// "찾는 곳이 없나요? 지도에서 직접 찍기"를 눌렀다.
final class SearchManualPin extends SearchExit {
  const SearchManualPin({required this.tripId});

  final int tripId;
}

/// 검색을 마치고 방금 담은 일차의 목록을 펼친다.
final class SearchViewItinerary extends SearchExit {
  const SearchViewItinerary({this.courseTripId});
  final int? courseTripId;
}

/// 검색 결과를 바로 일차에 담을 때 필요한 값과 동작.
class SearchAddTarget {
  const SearchAddTarget({
    required this.trips,
    required this.initialTripId,
    required this.tripLabelOf,
    required this.onAdd,
    required this.onUndo,
    this.onAddName,
    this.onAddCourse,
    this.onWishlist,
    this.directionsOf,
    this.tripChipLabelOf,
  });

  final List<ModelTrip> trips;
  final int initialTripId;
  final String Function(ModelTrip trip) tripLabelOf;

  /// 일차 칩에 보이는 "DAY 01" 표기(지도와 같은 모노 칩). 없으면 [tripLabelOf]를 보여 준다.
  final String Function(ModelTrip trip)? tripChipLabelOf;

  /// 후보를 [tripId] 일차에 사용자 이름 [userLabel](없으면 null)로 저장하고
  /// 새 장소 ID를 돌려준다. 실패하면 예외를 던진다.
  final Future<int> Function(
    PlaceCandidate candidate,
    int tripId,
    String? userLabel,
  )
  onAdd;

  /// 검색 결과 없이 사용자가 쓴 이름만 담는다. 지도 위치는 나중에 연결할 수 있다.
  final Future<int> Function(String name, int tripId)? onAddName;
  final Future<void> Function(int tripId, CourseDay day)? onAddCourse;
  final Future<int?> Function(int tripId)? onWishlist;

  /// 방금 담은 장소를 지운다.
  final Future<void> Function(int placeId) onUndo;

  /// 저장 미리보기 시트의 길찾기 동작. 링크를 만들 수 없으면 null을 돌려준다.
  final VoidCallback? Function(PlaceCandidate candidate)? directionsOf;
}

/// 장소 검색 화면. 한국 여행은 카카오, 그 외는 구글(여행지 영역 우선)로 검색한다.
/// 결과에는 사용자가 친 검색어가 붙어 있어 나중에 같은 장소를 다시 찾거나 이름으로 쓸 수 있다.
///
/// - 한국 여행은 여행지 근처 결과를 먼저 찾고, 적으면 전국 결과를 뒤에 붙인다.
///   목록 위에 지금 범위("부산 근처 결과")와 범위를 바꾸는 버튼을 작게 보여 준다.
///
/// - [addTarget]이 있으면 결과 행 끝의 "N일차에 담기"로 바로 저장하고 이 화면에 머문다(연속 추가).
///   행 본문을 누르면 이 화면 위에 저장 미리보기 시트(일차·별칭)를 열고, 저장·취소 뒤에도
///   검색어·결과·스크롤을 그대로 둔다.
/// - 담음 표시는 (후보, 일차)마다 따로 기억한다. 같은 곳을 여러 일차에 담아도 각 일차의 표시와
///   취소가 서로 영향을 주지 않는다.
/// - [addTarget]이 없으면(다시 연결) 행을 누를 때 [SearchPicked]로 돌아간다.
/// - 마지막으로 보낸 검색의 응답만 화면에 반영한다.
class ScreenSearchHook extends HookConsumerWidget {
  const ScreenSearchHook({
    super.key,
    required this.travel,
    this.addTarget,
    this.initialQuery = '',
  });

  final ModelTravel travel;
  final SearchAddTarget? addTarget;

  /// 처음부터 채워 두고 바로 검색할 검색어(다시 연결할 때 장소 이름).
  final String initialQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final serviceSearch = ref.watch(serviceSearchProvider);
    final languageCode = Localizations.localeOf(context).languageCode;
    final target = addTarget;
    final planning = ref.watch(planningStoreProvider);
    final wishlistBusy = useState(false);
    final searchController = useTextEditingController(text: initialQuery);
    final focusNode = useFocusNode();
    final queryText = useListenableSelector(
      searchController,
      () => searchController.text.trim(),
    );
    final hasQuery = queryText.isNotEmpty;
    final isPasting = useRef(false);
    // null이면 아직 검색 전.
    final searchResults = useState<List<PlaceCandidate>?>(null);
    final isLoading = useState(false);
    final failedQuery = useState<String?>(null);
    // 한도 초과는 다시 시도해도 소용없으므로 다시 시도 버튼 없이 안내만 한다.
    final isQuotaBlocked = useState(false);
    // 마지막으로 보낸 검색의 번호. 이 번호의 응답만 화면에 반영한다.
    final latestRequestId = useRef(0);
    // null은 자동 확장, false는 사용자가 고른 '근처만', true는 전국.
    final isNationwideRequested = useRef<bool?>(null);
    final domesticScope = useState<DomesticSearchScope?>(null);
    final lastQuery = useRef('');
    final targetTripId = useState(target?.initialTripId);
    // 저장 중인 후보 키. 같은 프레임의 중복 탭도 막도록 ref로 바로 확인한다.
    final savingKeys = useRef(<String>{});
    final savingKeysView = useState(<String>{});
    // (후보, 일차) → 담은 장소 ID.
    final addedPlaces = useState(<_AddedKey, int>{});

    Future<void> runSearch(String query) async {
      if (query.isEmpty || (isLoading.value && query == lastQuery.value)) {
        return;
      }
      final requestId = ++latestRequestId.value;
      bool isLatest() => context.mounted && requestId == latestRequestId.value;

      final keepResultsOnError =
          query == lastQuery.value &&
          (searchResults.value?.isNotEmpty ?? false);
      lastQuery.value = query;
      isLoading.value = true;
      failedQuery.value = null;
      isQuotaBlocked.value = false;
      try {
        if (travel.isInKorea) {
          final domestic = await searchDomesticPlaces(
            serviceSearch,
            travel,
            query,
            isNationwide: isNationwideRequested.value == true,
            widenIfNeeded: isNationwideRequested.value == null,
            isCurrent: isLatest,
          );
          if (!isLatest()) return;
          searchResults.value = domestic.candidates;
          domesticScope.value = domestic.scope;
        } else {
          final results = await serviceSearch.searchGoogleText(
            query,
            languageCode: languageCode,
            bounds: travel.bounds,
          );
          if (!isLatest()) return;
          searchResults.value = results;
        }
      } on SearchException catch (error) {
        if (!isLatest()) return;
        logErrorSafely('Place search failed', error);
        if (keepResultsOnError && context.mounted) {
          showAppSnackBar(
            context,
            error.failure == SearchFailure.quotaExceeded
                ? l10n.searchQuotaExceeded
                : l10n.searchFailedFor(query),
            isError: true,
            replaceCurrent: true,
          );
          return;
        }
        searchResults.value = null;
        if (error.failure == SearchFailure.quotaExceeded) {
          isQuotaBlocked.value = true;
        } else {
          failedQuery.value = query;
        }
      } finally {
        if (isLatest()) isLoading.value = false;
      }
    }

    void onQueryChanged() {
      if (searchController.text.trim() == lastQuery.value) return;
      latestRequestId.value++;
      lastQuery.value = '';
      isLoading.value = false;
      isQuotaBlocked.value = false;
      searchResults.value = null;
      failedQuery.value = null;
      domesticScope.value = null;
    }

    void onSearch() {
      if (!context.mounted || searchController.text.trim().isEmpty) return;
      focusNode.unfocus();
      isNationwideRequested.value = null;
      runSearch(searchController.text.trim());
    }

    /// 버튼을 누른 시점에만 클립보드를 읽고, 입력값을 확인한 뒤 직접 검색하게 한다.
    Future<void> onPaste() async {
      if (isPasting.value || searchController.text.trim().isNotEmpty) return;
      isPasting.value = true;
      final requestId = latestRequestId.value;
      ClipboardData? data;
      try {
        data = await Clipboard.getData(Clipboard.kTextPlain);
      } catch (error) {
        logErrorSafely('Failed to paste place', error);
      } finally {
        isPasting.value = false;
      }
      if (!context.mounted ||
          ModalRoute.of(context)?.isCurrent != true ||
          requestId != latestRequestId.value ||
          searchController.text.trim().isNotEmpty) {
        return;
      }
      final pasted = parsePastedPlaceText(data?.text ?? '');
      if (pasted.query.isEmpty) {
        showAppSnackBar(
          context,
          pasted.isLinkOnly ? l10n.pastedLinkOnly : l10n.pastePlaceUnavailable,
          isError: true,
          replaceCurrent: true,
        );
        return;
      }
      searchController.value = TextEditingValue(
        text: pasted.query,
        selection: TextSelection.collapsed(offset: pasted.query.length),
      );
      onQueryChanged();
      focusNode.requestFocus();
    }

    /// 같은 검색어로 범위만 바꿔 다시 찾는다.
    void onChangeScope({required bool isNationwide}) {
      isNationwideRequested.value = isNationwide;
      runSearch(lastQuery.value);
    }

    useEffect(() {
      final query = initialQuery.trim();
      if (query.isEmpty) {
        focusNode.requestFocus();
      } else {
        runSearch(query);
      }
      return null;
    }, const []);

    void showMessage(
      String message, {
      bool isError = false,
      SnackBarAction? action,
    }) {
      showAppSnackBar(
        context,
        message,
        isError: isError,
        action: action,
        replaceCurrent: true,
      );
    }

    void setSaving(String key, {required bool isSaving}) {
      if (isSaving) {
        savingKeys.value.add(key);
      } else {
        savingKeys.value.remove(key);
      }
      if (context.mounted) savingKeysView.value = {...savingKeys.value};
    }

    Future<void> onUndo(_AddedKey addedKey, int placeId) async {
      if (target == null) return;
      // 같은 후보를 다른 일차에 저장하는 것과 별개로, 취소가 끝나야 마지막 일차가 확정된다.
      final key = 'undo:$placeId';
      if (savingKeys.value.contains(key)) return;
      setSaving(key, isSaving: true);
      try {
        await target.onUndo(placeId);
      } catch (error) {
        logErrorSafely('Failed to undo an added place', error);
        showMessage(l10n.errorOccurred, isError: true);
        return;
      } finally {
        setSaving(key, isSaving: false);
      }
      if (!context.mounted) return;
      // 그 사이 같은 일차에 다시 담았으면 새 표시는 남긴다. 다른 일차의 표시는 건드리지 않는다.
      final isStillSame = addedPlaces.value[addedKey] == placeId;
      if (!isStillSame) return;
      addedPlaces.value = {...addedPlaces.value}..remove(addedKey);
    }

    /// 선택한 일차에 저장하고 담음 표시·취소 스낵바를 띄운다.
    /// 같은 후보를 저장하는 중이면 아무것도 하지 않고 false. 저장이 실패하면 예외를 던진다.
    Future<bool> saveToDay(
      String key,
      ModelTrip trip,
      Future<int> Function() save,
    ) async {
      if (savingKeys.value.contains(key)) return false;

      setSaving(key, isSaving: true);
      try {
        final placeId = await save();
        if (!context.mounted) return true;
        final addedKey = (candidateKey: key, tripId: trip.id);
        addedPlaces.value = {...addedPlaces.value, addedKey: placeId};
        showMessage(
          l10n.addedToDay(trip.tripOrder),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => onUndo(addedKey, placeId),
          ),
        );
        return true;
      } finally {
        setSaving(key, isSaving: false);
      }
    }

    Future<void> onAdd(
      String key,
      ModelTrip trip,
      Future<int> Function() save,
    ) async {
      if (addedPlaces.value.containsKey((candidateKey: key, tripId: trip.id))) {
        return;
      }
      focusNode.unfocus();
      try {
        await saveToDay(key, trip, save);
      } catch (error) {
        logErrorSafely('Failed to add a searched place', error);
        showMessage(l10n.errorOccurred, isError: true);
      }
    }

    ModelTrip tripById(int tripId) {
      return target!.trips.firstWhere((trip) => trip.id == tripId);
    }

    Future<void> openCandidates(int tripId) async {
      if (wishlistBusy.value ||
          savingKeys.value.isNotEmpty ||
          target?.onWishlist == null) {
        return;
      }
      focusNode.unfocus();
      final id = await target!.onWishlist!(tripId);
      if (!context.mounted || id == null) return;
      showMessage(l10n.wishAdded);
      Navigator.pop(context, SearchViewItinerary(courseTripId: id));
    }

    Future<void> remember(CourseStop stop, int tripId) async {
      if (planning == null || wishlistBusy.value) return;
      wishlistBusy.value = true;
      try {
        await planning.add(travel.id, [stop]);
        if (!context.mounted) return;
        focusNode.unfocus();
        showMessage(
          l10n.wishSaved,
          action: SnackBarAction(
            label: l10n.wishTitle,
            onPressed: () {
              if (context.mounted) openCandidates(tripId);
            },
          ),
        );
      } finally {
        if (context.mounted) wishlistBusy.value = false;
      }
    }

    /// 검색 화면 위에 저장 미리보기를 연다. 저장·취소 뒤에도 이 화면(결과·스크롤)이 남는다.
    Future<void> onPreview(PlaceCandidate candidate, ModelTrip trip) async {
      if (target == null) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheetContext) => BotSheetSavePlace(
          candidate: candidate,
          onWishlist: planning == null || target.onWishlist == null
              ? null
              : (label) => remember(
                  CourseStop(
                    NewPlace.fromCandidate(candidate, userLabel: label),
                  ),
                  trip.id,
                ),
          trips: target.trips,
          initialTripId: trip.id,
          tripLabelOf: target.tripLabelOf,
          tripChipLabelOf: target.tripChipLabelOf,
          onSave: (userLabel, tripId) async {
            final didSave = await saveToDay(
              _candidateKey(candidate),
              tripById(tripId),
              () => target.onAdd(candidate, tripId, userLabel),
            );
            // 같은 곳을 담는 중이면 시트를 닫지 않고 다시 시도하게 한다.
            if (!didSave) throw StateError('The place is already being saved.');
            if (context.mounted) targetTripId.value = tripId;
          },
          onDirections: target.directionsOf?.call(candidate),
          onManualPin: () {
            if (!context.mounted) return;
            Navigator.pop(context, SearchManualPin(tripId: trip.id));
          },
        ),
      );
    }

    final selectedTrip = target == null
        ? null
        : target.trips
                  .where((trip) => trip.id == targetTripId.value)
                  .firstOrNull ??
              target.trips.first;

    Widget? buildAddButton(PlaceCandidate candidate) {
      if (target == null || selectedTrip == null || !candidate.isSavable) {
        return null;
      }
      final key = _candidateKey(candidate);
      final isAdded = addedPlaces.value.containsKey((
        candidateKey: key,
        tripId: selectedTrip.id,
      ));
      if (isAdded) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s),
          child: Text(
            l10n.addedMark,
            style: AppTextStyles.subStrong.copyWith(color: colors.inkMuted),
          ),
        );
      }
      final isSaving = savingKeysView.value.contains(key);
      return WeakButton(
        isSmall: true,
        isLoading: isSaving,
        onPressed: () => onAdd(
          key,
          selectedTrip,
          () => target.onAdd(candidate, selectedTrip.id, null),
        ),
        label: l10n.addToDayShort(selectedTrip.tripOrder),
      );
    }

    Widget? buildOtherActions() {
      if (selectedTrip == null) return null;
      final addName = target?.onAddName;
      final addCourse = target?.onAddCourse;
      final key = 'name:$queryText';
      final isAdded = addedPlaces.value.containsKey((
        candidateKey: key,
        tripId: selectedTrip.id,
      ));
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!hasQuery && addCourse != null)
            TextButton.icon(
              key: const ValueKey('search-add-course'),
              icon: const Icon(CupertinoIcons.list_bullet),
              label: Text(l10n.courseAddList, textAlign: TextAlign.center),
              onPressed: savingKeysView.value.isNotEmpty
                  ? null
                  : () async {
                      if (savingKeys.value.isNotEmpty) return;
                      FocusScope.of(context).unfocus();
                      final label = l10n.dayLabel(selectedTrip.tripOrder);
                      final result = await pickCourse(
                        context,
                        addToDay: label,
                        appendCity: courseCityFromTravel(travel),
                        isKorea: travel.isInKorea,
                        onAppend: (day) => addCourse(selectedTrip.id, day),
                      );
                      if (result == null || !context.mounted) return;
                      showMessage(
                        l10n.courseAddedCount(label, result.stops.length),
                      );
                      Navigator.pop(
                        context,
                        SearchViewItinerary(courseTripId: selectedTrip.id),
                      );
                    },
            ),
          if (hasQuery && addName != null)
            TextButton.icon(
              onPressed: isAdded || savingKeysView.value.contains(key)
                  ? null
                  : () => onAdd(
                      key,
                      selectedTrip,
                      () => addName(queryText, selectedTrip.id),
                    ),
              icon: Icon(
                isAdded
                    ? CupertinoIcons.checkmark
                    : CupertinoIcons.text_badge_plus,
              ),
              label: Text(
                isAdded
                    ? l10n.addedMark
                    : l10n.addNameOnly(selectedTrip.tripOrder),
                textAlign: TextAlign.center,
              ),
            ),
          if (planning != null && target?.onWishlist != null)
            TextButton.icon(
              key: const ValueKey('search-wishlist'),
              icon: const Icon(CupertinoIcons.bookmark),
              label: Text(hasQuery ? l10n.wishStore : l10n.wishTitle),
              onPressed: wishlistBusy.value || savingKeysView.value.isNotEmpty
                  ? null
                  : () async {
                      if (!hasQuery) {
                        await openCandidates(selectedTrip.id);
                        return;
                      }
                      try {
                        final entry = readPlaceList(queryText).stops.single;
                        if (!entry.compatibleWith(travel.isInKorea)) {
                          throw CourseInputError.format;
                        }
                        await remember(entry, selectedTrip.id);
                      } catch (e) {
                        if (context.mounted) {
                          showMessage(
                            e is CourseInputError || e is CourseLineError
                                ? l10n.courseListError
                                : l10n.errorOccurred,
                            isError: true,
                          );
                        }
                      }
                    },
            ),
          _ManualPinLink(
            onPressed: () => Navigator.pop(
              context,
              SearchManualPin(tripId: selectedTrip.id),
            ),
          ),
        ],
      );
    }

    final otherActions = buildOtherActions();
    final results = searchResults.value;
    final retryQuery = failedQuery.value;
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight =
        MediaQuery.sizeOf(context).height -
        MediaQuery.paddingOf(context).top -
        keyboardHeight;
    // 가로 화면 등에서 키보드가 검색 버튼과 입력칸을 가릴 때만 일차 선택을 잠시 접는다.
    final compactInput = keyboardHeight > 0 && availableHeight < 320;

    return Scaffold(
      bottomNavigationBar: addedPlaces.value.isNotEmpty && keyboardHeight == 0
          ? SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.s,
                AppSpacing.screen,
                AppSpacing.m,
              ),
              child: PrimaryButton(
                onPressed: savingKeysView.value.isNotEmpty
                    ? null
                    : () {
                        if (savingKeys.value.isNotEmpty ||
                            addedPlaces.value.isEmpty) {
                          return;
                        }
                        Navigator.pop(context, const SearchViewItinerary());
                      },
                label: l10n.viewItinerary,
              ),
            )
          : null,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SearchHeader(
              controller: searchController,
              compact: compactInput,
              focusNode: focusNode,
              onChanged: onQueryChanged,
              onSubmitted: onSearch,
              onLinkOnlyPasted: () =>
                  showMessage(l10n.pastedLinkOnly, isError: true),
            ),
            if (!compactInput && target != null && selectedTrip != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.m),
                child: Row(
                  children: [
                    const SizedBox(width: AppSpacing.screen),
                    Text(
                      l10n.targetDay,
                      style: AppTextStyles.fieldLabel.copyWith(
                        color: colors.inkSub,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.m),
                    Expanded(
                      child: DayChoiceChips(
                        trips: target.trips,
                        selectedTripId: selectedTrip.id,
                        tripLabelOf: target.tripLabelOf,
                        chipLabelOf: target.tripChipLabelOf,
                        onSelected: (tripId) => targetTripId.value = tripId,
                        padding: const EdgeInsets.only(
                          right: AppSpacing.screen - AppSpacing.s,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Divider(height: 1, thickness: 0.5, color: colors.line),
            Expanded(
              child: () {
                if (isLoading.value) {
                  return const Center(child: CupertinoActivityIndicator());
                }
                // 담기 흐름에서는 어떤 상태에서도 직접 핀 입구를 안내 아래에 둔다.
                if (isQuotaBlocked.value) {
                  return _SearchNotice(
                    message: l10n.searchQuotaExceeded,
                    footer: otherActions,
                  );
                }
                if (retryQuery != null) {
                  return _SearchFailure(
                    message: l10n.searchFailedFor(retryQuery),
                    otherActions: otherActions,
                    onRetry: () {
                      searchController.text = retryQuery;
                      runSearch(retryQuery);
                    },
                  );
                }
                if (results == null) {
                  return _SearchNotice(
                    message: compactInput
                        ? null
                        : hasQuery
                        ? l10n.searchResultHere
                        : l10n.pastePlaceGuide,
                    footer: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        WeakButton(
                          onPressed: hasQuery ? onSearch : onPaste,
                          icon: hasQuery
                              ? CupertinoIcons.search
                              : CupertinoIcons.doc_on_clipboard,
                          label: hasQuery ? l10n.searchPlace : l10n.pastePlace,
                        ),
                        if (otherActions != null) ...[
                          const SizedBox(height: AppSpacing.s),
                          otherActions,
                        ],
                      ],
                    ),
                  );
                }
                final scope = domesticScope.value;
                final scopeBar = travel.isInKorea && scope != null
                    ? _DomesticScopeBar(
                        scope: scope,
                        areaName: _areaNameOf(travel),
                        onChangeScope: onChangeScope,
                      )
                    : null;
                if (results.isEmpty) {
                  return _SearchNotice(
                    message: l10n.noSearchResults,
                    footer: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isNationwideRequested.value != null &&
                            scopeBar != null)
                          scopeBar,
                        ?otherActions,
                      ],
                    ),
                  );
                }

                // 구글 결과를 지도 밖에 보여 주므로 목록 끝에 출처를 표기한다.
                final showsGoogleAttribution = !travel.isInKorea;
                final footers = [
                  if (showsGoogleAttribution)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.screen,
                        AppSpacing.m,
                        AppSpacing.screen,
                        0,
                      ),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: GoogleAttribution(),
                      ),
                    ),
                  if (otherActions != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.s),
                      child: otherActions,
                    ),
                ];
                final headers = [?scopeBar];
                return ListView.separated(
                  padding: EdgeInsets.only(
                    bottom:
                        AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: headers.length + results.length + footers.length,
                  separatorBuilder: (context, index) {
                    final resultIndex = index - headers.length;
                    final isBetweenResults =
                        resultIndex >= 0 && resultIndex < results.length - 1;
                    return isBetweenResults
                        ? const InsetDivider()
                        : const SizedBox.shrink();
                  },
                  itemBuilder: (context, index) {
                    if (index < headers.length) return headers[index];
                    final resultIndex = index - headers.length;
                    if (resultIndex >= results.length) {
                      return footers[resultIndex - results.length];
                    }
                    final candidate = results[resultIndex];
                    return _ResultRow(
                      candidate: candidate,
                      trailing: buildAddButton(candidate),
                      onTap: selectedTrip == null
                          ? () =>
                                Navigator.pop(context, SearchPicked(candidate))
                          : () => onPreview(candidate, selectedTrip),
                    );
                  },
                );
              }(),
            ),
          ],
        ),
      ),
    );
  }
}

/// 뒤로(chevron) + 검색 입력칸 한 줄.
class _SearchHeader extends HookWidget {
  const _SearchHeader({
    required this.controller,
    required this.compact,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmitted,
    required this.onLinkOnlyPasted,
  });

  final TextEditingController controller;
  final bool compact;
  final FocusNode focusNode;
  final VoidCallback onChanged;
  final VoidCallback onSubmitted;

  /// 이름 없이 링크만 붙여넣었을 때.
  final VoidCallback onLinkOnlyPasted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final hasText = useListenableSelector(
      controller,
      () => controller.text.isNotEmpty,
    );
    final pasteFormatter = PastedPlaceFormatter(
      onLinkOnly: onLinkOnlyPasted,
      onSubmitted: onSubmitted,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.s,
        AppSpacing.screen,
        AppSpacing.m,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: const Icon(CupertinoIcons.chevron_back),
          ),
          Expanded(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: AppSizes.searchFieldHeight,
                maxHeight: compact
                    ? AppSizes.primaryButtonHeight
                    : double.infinity,
              ),
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                textInputAction: TextInputAction.search,
                // 한 줄 입력은 붙여넣은 글의 줄바꿈을 먼저 지워 "이름주소링크"가 붙어 버린다.
                // 줄바꿈을 받아 두고 pasteFormatter가 이름만 남겨 한 줄로 유지한다.
                keyboardType: TextInputType.text,
                minLines: 1,
                maxLines: 2,
                inputFormatters: [pasteFormatter],
                onChanged: (_) => onChanged(),
                onSubmitted: (_) => onSubmitted(),
                style: AppTextStyles.body.copyWith(
                  fontSize: 16,
                  color: colors.ink,
                ),
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration(
                  hintText: l10n.searchPlaceHint,
                  hintMaxLines: 1,
                  hintStyle: AppTextStyles.body.copyWith(
                    fontSize: 16,
                    color: colors.inkMuted,
                  ),
                  contentPadding: EdgeInsets.zero,
                  prefixIcon: IconButton(
                    tooltip: l10n.searchPlace,
                    onPressed: () {
                      if (controller.text.trim().isEmpty) {
                        focusNode.requestFocus();
                      } else {
                        onSubmitted();
                      }
                    },
                    icon: Icon(
                      CupertinoIcons.search,
                      size: 18,
                      color: colors.inkMuted,
                    ),
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: AppSizes.searchFieldHeight,
                  ),
                  suffixIcon: hasText
                      ? IconButton(
                          onPressed: () {
                            controller.clear();
                            onChanged();
                            focusNode.requestFocus();
                          },
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).deleteButtonTooltip,
                          icon: Icon(
                            CupertinoIcons.xmark_circle_fill,
                            size: 18,
                            color: colors.inkMuted,
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 검색 결과 행. 글자가 크면 장소 이름과 주소 아래로 담기 버튼을 내린다.
class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.candidate,
    required this.trailing,
    required this.onTap,
  });

  final PlaceCandidate candidate;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          candidate.title,
          style: AppTextStyles.rowTitle.copyWith(color: colors.ink),
        ),
        if (candidate.address.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            candidate.address,
            style: AppTextStyles.caption.copyWith(color: colors.inkMuted),
          ),
        ],
      ],
    );
    final action = trailing;

    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screen,
          vertical: 14,
        ),
        child: action == null
            ? details
            : LayoutBuilder(
                builder: (context, constraints) {
                  final scale = MediaQuery.textScalerOf(context);
                  // 버튼과 장소 설명을 합쳐 제목 글자 약 14개가 들어갈 폭이 필요하다.
                  if (constraints.maxWidth < scale.scale(16) * 14) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        details,
                        const SizedBox(height: AppSpacing.s),
                        Align(alignment: Alignment.centerRight, child: action),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: details),
                      const SizedBox(width: AppSpacing.m),
                      action,
                    ],
                  );
                },
              ),
      ),
    );
  }
}

String _candidateKey(PlaceCandidate candidate) {
  return '${candidate.provider?.name}:${candidate.providerPlaceId}';
}

/// 담음 표시의 키: 어떤 후보를 몇 일차에 담았는지.
typedef _AddedKey = ({String candidateKey, int tripId});

class _ManualPinLink extends StatelessWidget {
  const _ManualPinLink({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: onPressed,
        child: Text(
          AppLocalizations.of(context).manualPinFromSearch,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _SearchNotice extends StatelessWidget {
  const _SearchNotice({required this.message, this.footer});

  final String? message;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screen,
          vertical: AppSpacing.l,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message case final text?) ...[
              Text(
                text,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(color: colors.inkSub),
              ),
              if (footer != null) const SizedBox(height: AppSpacing.m),
            ],
            ?footer,
          ],
        ),
      ),
    );
  }
}

/// 검색 실패: 어떤 검색어가 실패했는지와 다시 시도 버튼, 담기 흐름이면 직접 핀 입구.
class _SearchFailure extends StatelessWidget {
  const _SearchFailure({
    required this.message,
    required this.onRetry,
    this.otherActions,
  });

  final String message;
  final VoidCallback onRetry;
  final Widget? otherActions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return _SearchNotice(
      message: message,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          WeakButton(
            isSmall: true,
            onPressed: onRetry,
            icon: CupertinoIcons.arrow_clockwise,
            label: l10n.retry,
          ),
          if (otherActions != null) ...[
            const SizedBox(height: AppSpacing.s),
            otherActions!,
          ],
        ],
      ),
    );
  }
}

/// 범위 안내에 쓸 여행지 이름: 여행지(도시) 이름, 없으면 여행 이름.
String _areaNameOf(ModelTravel travel) {
  final placeName = travel.placeName.trim();
  return placeName.isNotEmpty ? placeName : travel.travelName;
}

/// 결과 목록 위의 한 줄: 지금 어느 범위로 찾았는지와 범위를 바꾸는 버튼.
class _DomesticScopeBar extends StatelessWidget {
  const _DomesticScopeBar({
    required this.scope,
    required this.areaName,
    required this.onChangeScope,
  });

  final DomesticSearchScope scope;
  final String areaName;
  final void Function({required bool isNationwide}) onChangeScope;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final message = switch (scope) {
      DomesticSearchScope.nearby => l10n.searchScopeNearby(areaName),
      DomesticSearchScope.widened => l10n.searchScopeWidened(areaName),
      DomesticSearchScope.nationwide => l10n.searchScopeNationwide,
    };
    // 근처만 찾았으면 전국으로 넓히고, 전국이면 근처로 좁힌다. 이미 붙여 보여 주면 버튼이 없다.
    final action = switch (scope) {
      DomesticSearchScope.nearby => (
        label: l10n.searchNationwide,
        isNationwide: true,
      ),
      DomesticSearchScope.nationwide => (
        label: l10n.searchNearbyOnly(areaName),
        isNationwide: false,
      ),
      DomesticSearchScope.widened => null,
    };

    return Padding(
      key: const ValueKey('search-scope-bar'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xs,
        AppSpacing.s,
        AppSpacing.xs,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              message,
              style: AppTextStyles.caption.copyWith(color: colors.inkSub),
            ),
            if (action != null)
              TextButton(
                onPressed: () =>
                    onChangeScope(isNationwide: action.isNationwide),
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    AppSizes.touchTarget,
                    AppSizes.touchTarget,
                  ),
                ),
                child: Text(action.label),
              ),
          ],
        ),
      ),
    );
  }
}
