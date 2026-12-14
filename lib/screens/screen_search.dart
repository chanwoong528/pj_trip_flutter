import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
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
import 'package:pj_trip/l10n/gen/app_localizations.dart';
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

/// 검색 결과를 바로 일차에 담을 때 필요한 값과 동작.
class SearchAddTarget {
  const SearchAddTarget({
    required this.trips,
    required this.initialTripId,
    required this.tripLabelOf,
    required this.onAdd,
    required this.onUndo,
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

  /// 방금 담은 장소를 지운다.
  final Future<void> Function(int placeId) onUndo;

  /// 저장 미리보기 시트의 길찾기 동작. 링크를 만들 수 없으면 null을 돌려준다.
  final VoidCallback? Function(PlaceCandidate candidate)? directionsOf;
}

/// 장소 검색 화면. 한국 여행은 카카오, 그 외는 구글(여행지 영역 우선)로 검색한다.
/// 카카오 결과에는 사용자가 친 검색어가 붙어 있어 나중에 같은 장소를 다시 찾을 수 있다.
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
    final searchController = useTextEditingController(text: initialQuery);
    final focusNode = useFocusNode();
    // null이면 아직 검색 전.
    final searchResults = useState<List<PlaceCandidate>?>(null);
    final isLoading = useState(false);
    final failedQuery = useState<String?>(null);
    // 한도 초과는 다시 시도해도 소용없으므로 다시 시도 버튼 없이 안내만 한다.
    final isQuotaBlocked = useState(false);
    // 마지막으로 보낸 검색의 번호. 이 번호의 응답만 화면에 반영한다.
    final latestRequestId = useRef(0);
    final targetTripId = useState(target?.initialTripId);
    // 저장 중인 후보 키. 같은 프레임의 중복 탭도 막도록 ref로 바로 확인한다.
    final savingKeys = useRef(<String>{});
    final savingKeysView = useState(<String>{});
    // (후보, 일차) → 담은 장소 ID.
    final addedPlaces = useState(<_AddedKey, int>{});

    Future<void> runSearch(String query) async {
      if (query.isEmpty) return;
      final requestId = ++latestRequestId.value;
      bool isLatest() => context.mounted && requestId == latestRequestId.value;

      isLoading.value = true;
      failedQuery.value = null;
      isQuotaBlocked.value = false;
      try {
        final results = travel.isInKorea
            ? await serviceSearch.searchKakao(query)
            : await serviceSearch.searchGoogleText(
                query,
                languageCode: languageCode,
                bounds: travel.bounds,
              );
        if (!isLatest()) return;
        searchResults.value = results;
      } on SearchException catch (error) {
        debugPrint('Place search failed: $error');
        if (!isLatest()) return;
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

    void onSearch() => runSearch(searchController.text.trim());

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
      try {
        await target.onUndo(placeId);
      } catch (error) {
        logErrorSafely('Failed to undo an added place', error);
        showMessage(l10n.errorOccurred, isError: true);
        return;
      }
      if (!context.mounted) return;
      // 그 사이 같은 일차에 다시 담았으면 새 표시는 남긴다. 다른 일차의 표시는 건드리지 않는다.
      final isStillSame = addedPlaces.value[addedKey] == placeId;
      if (!isStillSame) return;
      addedPlaces.value = {...addedPlaces.value}..remove(addedKey);
    }

    /// 후보를 [trip]에 저장하고 담음 표시·취소 스낵바를 띄운다.
    /// 같은 후보를 저장하는 중이면 아무것도 하지 않고 false. 저장이 실패하면 예외를 던진다.
    Future<bool> saveCandidate(
      PlaceCandidate candidate,
      ModelTrip trip, {
      String? userLabel,
    }) async {
      if (target == null) return false;
      final key = _candidateKey(candidate);
      if (savingKeys.value.contains(key)) return false;

      setSaving(key, isSaving: true);
      try {
        final placeId = await target.onAdd(candidate, trip.id, userLabel);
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

    Future<void> onAdd(PlaceCandidate candidate, ModelTrip trip) async {
      try {
        await saveCandidate(candidate, trip);
      } catch (error) {
        logErrorSafely('Failed to add a searched place', error);
        showMessage(l10n.errorOccurred, isError: true);
      }
    }

    ModelTrip tripById(int tripId) {
      return target!.trips.firstWhere((trip) => trip.id == tripId);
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
          trips: target.trips,
          initialTripId: trip.id,
          tripLabelOf: target.tripLabelOf,
          tripChipLabelOf: target.tripChipLabelOf,
          onSave: (userLabel, tripId) async {
            final didSave = await saveCandidate(
              candidate,
              tripById(tripId),
              userLabel: userLabel,
            );
            // 같은 곳을 담는 중이면 시트를 닫지 않고 다시 시도하게 한다.
            if (!didSave) throw StateError('The place is already being saved.');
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
      if (selectedTrip == null || !candidate.isSavable) return null;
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
        onPressed: () => onAdd(candidate, selectedTrip),
        label: l10n.addToDayShort(selectedTrip.tripOrder),
      );
    }

    final manualPinLink = selectedTrip == null
        ? null
        : _ManualPinLink(
            onPressed: () => Navigator.pop(
              context,
              SearchManualPin(tripId: selectedTrip.id),
            ),
          );

    final results = searchResults.value;
    final retryQuery = failedQuery.value;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SearchHeader(
              controller: searchController,
              focusNode: focusNode,
              onSubmitted: onSearch,
              onLinkOnlyPasted: () =>
                  showMessage(l10n.pastedLinkOnly, isError: true),
            ),
            if (target != null && selectedTrip != null)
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
                    footer: manualPinLink,
                  );
                }
                if (retryQuery != null) {
                  return _SearchFailure(
                    message: l10n.searchFailedFor(retryQuery),
                    manualPinLink: manualPinLink,
                    onRetry: () {
                      searchController.text = retryQuery;
                      runSearch(retryQuery);
                    },
                  );
                }
                if (results == null) {
                  return _SearchNotice(
                    message: l10n.searchResultHere,
                    footer: manualPinLink,
                  );
                }
                if (results.isEmpty) {
                  return _SearchNotice(
                    message: l10n.noSearchResults,
                    footer: manualPinLink,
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
                  if (manualPinLink != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.s),
                      child: manualPinLink,
                    ),
                ];
                return ListView.separated(
                  padding: EdgeInsets.only(
                    bottom:
                        AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: results.length + footers.length,
                  separatorBuilder: (context, index) =>
                      index < results.length - 1
                      ? const InsetDivider()
                      : const SizedBox.shrink(),
                  itemBuilder: (context, index) {
                    if (index >= results.length) {
                      return footers[index - results.length];
                    }
                    final candidate = results[index];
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
    required this.focusNode,
    required this.onSubmitted,
    required this.onLinkOnlyPasted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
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
            child: SizedBox(
              height: AppSizes.searchFieldHeight,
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
                onSubmitted: (_) => onSubmitted(),
                style: AppTextStyles.body.copyWith(
                  fontSize: 16,
                  color: colors.ink,
                ),
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration(
                  hintText: l10n.searchPlaceHint,
                  hintStyle: AppTextStyles.body.copyWith(
                    fontSize: 16,
                    color: colors.inkMuted,
                  ),
                  contentPadding: EdgeInsets.zero,
                  prefixIcon: Icon(
                    CupertinoIcons.search,
                    size: 18,
                    color: colors.inkMuted,
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: AppSizes.searchFieldHeight,
                  ),
                  suffixIcon: hasText
                      ? IconButton(
                          onPressed: () {
                            controller.clear();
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

/// 검색 결과 행(카드 아님): 제목 16/600, 주소 13 textMuted, 오른쪽 담기 버튼.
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

    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screen,
          vertical: 14,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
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
                      style: AppTextStyles.caption.copyWith(
                        color: colors.inkMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.m),
              trailing!,
            ],
          ],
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
        child: Text(AppLocalizations.of(context).manualPinFromSearch),
      ),
    );
  }
}

class _SearchNotice extends StatelessWidget {
  const _SearchNotice({required this.message, this.footer});

  final String message;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: colors.inkSub),
            ),
            if (footer != null) ...[
              const SizedBox(height: AppSpacing.m),
              footer!,
            ],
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
    this.manualPinLink,
  });

  final String message;
  final VoidCallback onRetry;
  final Widget? manualPinLink;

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
          if (manualPinLink != null) ...[
            const SizedBox(height: AppSpacing.s),
            manualPinLink!,
          ],
        ],
      ),
    );
  }
}
