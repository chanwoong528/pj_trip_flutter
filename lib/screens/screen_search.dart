import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:pj_trip/components/ui/google_attribution.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/service_search.dart';

/// 장소 검색 화면. 고른 장소를 `Navigator.pop`으로 [PlaceCandidate]로 돌려준다.
/// 한국 여행은 카카오, 그 외는 구글(여행지 영역 우선)로 검색한다.
/// 카카오 결과에는 사용자가 친 검색어가 붙어 있어 나중에 같은 장소를 다시 찾을 수 있다.
class ScreenSearchHook extends HookWidget {
  const ScreenSearchHook({super.key, required this.travel});

  final ModelTravel travel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final serviceSearch = useMemoized(ServiceSearch.new);
    final searchController = useTextEditingController();
    final focusNode = useFocusNode();
    // null이면 아직 검색 전.
    final searchResults = useState<List<PlaceCandidate>?>(null);
    final isLoading = useState(false);
    final hasFailed = useState(false);

    Future<void> onSearch() async {
      final query = searchController.text.trim();
      if (query.isEmpty) return;

      isLoading.value = true;
      hasFailed.value = false;
      try {
        final results = travel.isInKorea
            ? await serviceSearch.searchKakao(query)
            : await serviceSearch.searchGoogleText(
                query,
                languageCode: Localizations.localeOf(context).languageCode,
                bounds: travel.bounds,
              );
        if (!context.mounted) return;
        searchResults.value = results;
      } on SearchException catch (error) {
        debugPrint('Place search failed: $error');
        if (!context.mounted) return;
        hasFailed.value = true;
      } finally {
        if (context.mounted) isLoading.value = false;
      }
    }

    useEffect(() {
      focusNode.requestFocus();
      return null;
    }, const []);

    final results = searchResults.value;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: searchController,
          focusNode: focusNode,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l10n.searchPlaceHint,
            filled: false,
          ),
          onSubmitted: (_) => onSearch(),
        ),
        actions: [
          IconButton(
            onPressed: onSearch,
            tooltip: l10n.searchPlaceHint,
            icon: const Icon(Icons.search),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: theme.dividerColor, height: 1),
        ),
      ),
      body: () {
        if (isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (hasFailed.value) return _SearchNotice(message: l10n.searchFailed);
        if (results == null) {
          return _SearchNotice(message: l10n.searchResultHere);
        }
        if (results.isEmpty) {
          return _SearchNotice(message: l10n.noSearchResults);
        }

        // 구글 결과를 지도 밖에 보여 주므로 목록 끝에 출처를 표기한다.
        final showsGoogleAttribution = !travel.isInKorea;
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: results.length + (showsGoogleAttribution ? 1 : 0),
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            if (index == results.length) {
              return const Align(
                alignment: Alignment.centerRight,
                child: GoogleAttribution(),
              );
            }
            final candidate = results[index];
            return Card(
              child: ListTile(
                title: Text(
                  candidate.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: candidate.address.isEmpty
                    ? null
                    : Text(candidate.address),
                trailing: const Icon(Icons.add_location_alt_outlined),
                onTap: () => Navigator.pop(context, candidate),
              ),
            );
          },
        );
      }(),
    );
  }
}

class _SearchNotice extends StatelessWidget {
  const _SearchNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(color: theme.hintColor),
        ),
      ),
    );
  }
}
