import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/custom_text_field.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/city_code.dart';
import 'package:pj_trip/utils/date_range_label.dart';
import 'package:pj_trip/utils/trip_label.dart';

/// 여행 자체를 고르면 오늘 일차로, 장소를 찾아 고르면 저장한 일차로 연다.
typedef TripSearchResult = ({
  ModelTravel travel,
  ModelTrip? day,
  String? placeName,
});

Iterable<TripSearchResult> _findTrips(
  List<ModelTravel> travels,
  String query,
) sync* {
  final terms = query.isEmpty ? const <String>[] : query.split(RegExp(r'\s+'));
  for (final travel in travels) {
    if (terms.isEmpty) {
      yield (travel: travel, day: null, placeName: null);
      continue;
    }
    final start = travel.startDate;
    final end = travel.dateOfTrip(travel.trips.length);
    final keys = [
      travel.travelName,
      travel.placeName,
      cityCodeOf(travel.placeName),
      if (start != null) start.year.toString(),
      if (end != null) end.year.toString(),
    ].join(' ').toLowerCase();
    final remaining = terms.where((term) => !keys.contains(term)).toList();
    if (remaining.isEmpty) {
      yield (travel: travel, day: null, placeName: null);
      continue;
    }
    // 일차별 첫 일치 장소만 보여 준다. 개인 메모나 API 응답은 검색하지 않는다.
    for (final day in travel.trips) {
      for (final place in day.places) {
        final name = place.userGivenName;
        if (name == null || !remaining.every(name.toLowerCase().contains)) {
          continue;
        }
        yield (travel: travel, day: day, placeName: name);
        break;
      }
    }
  }
}

/// 홈에 불러온 여행을 정렬 순서대로 찾는다. 검색어는 외부로 보내지 않는다.
class BotSheetFindTrip extends HookWidget {
  const BotSheetFindTrip({super.key, required this.travels});

  final List<ModelTravel> travels;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final controller = useTextEditingController();
    final query = useListenableSelector(
      controller,
      () => controller.text.trim().toLowerCase(),
    );
    final results = useMemoized(() => _findTrips(travels, query).toList(), [
      travels,
      query,
    ]);

    return BotSheetFrame(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.l,
                AppSpacing.xs,
                AppSpacing.s,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: controller,
                      hintText: l10n.findTripsHint,
                      prefixIcon: CupertinoIcons.search,
                      textInputAction: TextInputAction.search,
                      suffixIcon: query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: MaterialLocalizations.of(
                                context,
                              ).clearButtonTooltip,
                              onPressed: controller.clear,
                              icon: const Icon(
                                CupertinoIcons.xmark_circle_fill,
                                size: 18,
                              ),
                            ),
                    ),
                  ),
                  const CloseButton(),
                ],
              ),
            ),
            Expanded(
              child: results.isEmpty
                  ? Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.screen),
                        child: Text(
                          l10n.noMatchingTrips,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.separated(
                      key: ValueKey(query),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount: results.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        indent: AppSpacing.screen,
                        color: colors.line,
                      ),
                      itemBuilder: (_, index) =>
                          _TripResultTile(results[index]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TripResultTile extends StatelessWidget {
  const _TripResultTile(this.result);

  final TripSearchResult result;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = AppLocalizations.of(context);
    final (:travel, :day, :placeName) = result;
    final start = travel.startDate;
    final period = start == null
        ? l10n.tripDayCount(travel.trips.length)
        : formatDateRange(
            start,
            travel.dateOfTrip(travel.trips.length) ?? start,
            localeName: localeNameOf(context),
            today: DateTime.now(),
          );
    final destination = travel.placeName.trim();
    final subtitle = [
      if (destination.isNotEmpty && destination != travel.travelName)
        destination,
      period,
    ].join(' · ');

    return Semantics(
      button: true,
      child: Pressable(
        onTap: () => Navigator.pop(context, result),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screen,
            vertical: AppSpacing.l,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      travel.travelName,
                      style: AppTextStyles.rowTitle.copyWith(color: colors.ink),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle,
                      style: AppTextStyles.subRegular.copyWith(
                        color: colors.inkSub,
                      ),
                    ),
                    if (day != null && placeName != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${l10n.dayLabel(day.tripOrder)} · $placeName',
                        style: AppTextStyles.subStrong.copyWith(
                          color: colors.ink,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s),
              Icon(
                CupertinoIcons.chevron_forward,
                color: colors.inkMuted,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
