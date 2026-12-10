import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

const double _maxHeightFraction = 0.6;

/// 지도에서 찍은 지점 주변의 장소 후보 목록. 고른 후보를 `Navigator.pop`으로 돌려준다.
class BotSheetSearchedPlaces extends StatelessWidget {
  const BotSheetSearchedPlaces({super.key, required this.candidates});

  final List<PlaceCandidate> candidates;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final maxHeight = MediaQuery.sizeOf(context).height * _maxHeightFraction;

    return BotSheetFrame(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.searchResults,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: candidates.length,
                itemBuilder: (context, index) {
                  final candidate = candidates[index];
                  return ListTile(
                    leading: const Icon(Icons.location_on_outlined),
                    title: Text(candidate.title),
                    subtitle: candidate.address.isEmpty
                        ? null
                        : Text(candidate.address),
                    onTap: () => Navigator.pop(context, candidate),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
