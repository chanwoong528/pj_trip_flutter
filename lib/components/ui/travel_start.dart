import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/pin_route_sketch.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/constant/constant.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/city_code.dart';

/// 지도 초기화에 실패해도 새 여행을 시작할 수 있다. 도시 사진과 직접 고른
/// 핀만 사용하고, 장소를 검색하거나 위치를 조회하지 않는다.
class TravelStart extends StatelessWidget {
  const TravelStart({
    super.key,
    required this.retry,
    required this.destination,
    required this.course,
    required this.onChoose,
    required this.onList,
    required this.searchHeight,
    required this.searching,
    this.options,
  });

  final VoidCallback? retry, onList;
  final ValueChanged<PlaceCandidate>? onChoose;
  final PlaceCandidate? destination;
  final TravelCourse? course;
  final double searchHeight;
  final bool searching;
  final Widget? options;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final selected = destination;
    final cities = representativeCities
        .where((city) => city.image != null)
        .toList();
    final matched = cities
        .where(
          (city) =>
              city.name == selected?.title ||
              city.englishName == selected?.title,
        )
        .firstOrNull;
    final day = course?.days.first;
    final pins = day?.stops.map((s) => s.place.pin).nonNulls.toList();
    final sketch =
        pins != null && pins.length > 1 && pins.length == day!.stops.length;
    final language = Localizations.localeOf(context).languageCode;
    final margin = AppSpacing.screen;
    if (searching) return ColoredBox(color: c.bgDeep);
    return ColoredBox(
      color: c.bg,
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, box) {
            final height = math.min(
              268.0,
              box.maxHeight * (selected == null ? .28 : .23),
            );
            return Padding(
              padding: EdgeInsets.only(top: searchHeight),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: margin),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Text(
                              sketch ? l.pinSketchOffline : l.planOffline,
                              style: AppTextStyles.subStrong.copyWith(
                                color: c.inkSub,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s),
                          Flexible(
                            flex: 2,
                            child: TextButton.icon(
                              key: const ValueKey('start-map-retry'),
                              onPressed: retry,
                              icon: retry == null
                                  ? const CupertinoActivityIndicator()
                                  : const Icon(
                                      CupertinoIcons.refresh,
                                      size: 17,
                                    ),
                              label: Text(l.retryPlanningMap),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (selected == null)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          margin,
                          0,
                          margin,
                          AppSpacing.s,
                        ),
                        child: FilledButton.icon(
                          key: const ValueKey('start-with-places'),
                          onPressed: onList,
                          style: FilledButton.styleFrom(
                            backgroundColor: c.ink,
                            foregroundColor: c.onInk,
                            minimumSize: const Size(0, 52),
                          ),
                          icon: const Icon(
                            CupertinoIcons.list_bullet,
                            size: 19,
                          ),
                          label: Text(
                            course == null
                                ? l.coursePlanQuickAdd
                                : l.courseSummary(
                                    l.tripDayCount(course!.duration),
                                    course!.stops.length,
                                  ),
                          ),
                        ),
                      ),
                    if (sketch)
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: margin),
                        child: PinRouteSketch(points: pins, height: height),
                      )
                    else if (selected != null)
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: margin),
                        child: SizedBox(
                          height: height,
                          child: _CityScene(
                            title: selected.title,
                            photo: matched?.image,
                          ),
                        ),
                      )
                    else ...[
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          margin,
                          AppSpacing.s,
                          margin,
                          AppSpacing.m,
                        ),
                        child: Text(
                          l.startLocalDay,
                          style: AppTextStyles.subRegular.copyWith(
                            color: c.inkSub,
                          ),
                        ),
                      ),
                      SizedBox(
                        height: height,
                        child: ListView.separated(
                          key: const ValueKey('local-cities'),
                          padding: EdgeInsets.symmetric(horizontal: margin),
                          scrollDirection: Axis.horizontal,
                          itemCount: cities.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(width: AppSpacing.m),
                          itemBuilder: (ctx, i) {
                            final city = cities[i];
                            return SizedBox(
                              width: math.min(350, box.maxWidth * .74),
                              child: _CityScene(
                                title: city.nameFor(language),
                                photo: city.image,
                                choose: onChoose == null
                                    ? null
                                    : () => onChoose!(
                                        city.toPlaceCandidate(
                                          languageCode: language,
                                        ),
                                      ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    if (options != null)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          margin,
                          AppSpacing.xxl,
                          margin,
                          AppSpacing.m + MediaQuery.paddingOf(context).bottom,
                        ),
                        child: options,
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CityScene extends StatelessWidget {
  const _CityScene({required this.title, required this.photo, this.choose});
  final String title;
  final String? photo;
  final VoidCallback? choose;

  @override
  Widget build(BuildContext context) {
    final code = cityCodeOf(title);
    return Material(
      color: AppPalette.ink,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(AppRadius.ticket),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (photo case final path?) ...[
            Image.asset(
              path,
              fit: BoxFit.cover,
              cacheWidth: 900,
              excludeFromSemantics: true,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xC0122036)],
                  stops: [.27, 1],
                ),
              ),
            ),
          ] else
            Align(
              alignment: const Alignment(.9, -.25),
              child: Icon(
                CupertinoIcons.airplane,
                size: 94,
                color: Colors.white.withValues(alpha: .12),
              ),
            ),
          Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.l),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: AppTextStyles.cityTitle.copyWith(
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                  if (code != title) ...[
                    const SizedBox(width: AppSpacing.s),
                    Text(
                      code,
                      style: AppTextStyles.monoTime.copyWith(
                        color: Colors.white,
                        letterSpacing: 1.3,
                      ),
                    ),
                  ],
                  if (choose != null) ...[
                    const SizedBox(width: AppSpacing.s),
                    const Icon(
                      CupertinoIcons.arrow_up_right,
                      color: Colors.white,
                      size: 19,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (choose != null)
            Material(
              color: Colors.transparent,
              child: InkWell(
                key: ValueKey('select-local-$code'),
                onTap: choose,
                child: Semantics(button: true, label: title),
              ),
            ),
        ],
      ),
    );
  }
}
