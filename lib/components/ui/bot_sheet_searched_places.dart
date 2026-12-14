import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/constant/app_theme.dart';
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
    final colors = AppColors.of(context);
    final maxHeight = MediaQuery.sizeOf(context).height * _maxHeightFraction;

    return BotSheetFrame(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.l,
                AppSpacing.screen,
                AppSpacing.s,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  l10n.searchResults,
                  style: AppTextStyles.cityTitle.copyWith(color: colors.ink),
                ),
              ),
            ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: candidates.length,
                separatorBuilder: (context, index) => const InsetDivider(),
                itemBuilder: (context, index) {
                  final candidate = candidates[index];
                  return Pressable(
                    onTap: () => Navigator.pop(context, candidate),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screen,
                        vertical: 14,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            candidate.title,
                            style: AppTextStyles.rowTitle.copyWith(
                              color: colors.ink,
                            ),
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
