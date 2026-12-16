import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pj_trip/components/map/trip_map.dart';
import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_share_preview.dart';
import 'package:pj_trip/components/ui/journal_editor.dart';
import 'package:pj_trip/components/ui/photo/photo_actions.dart';
import 'package:pj_trip/components/ui/photo/photo_day.dart';
import 'package:pj_trip/components/ui/photo/photo_file_image.dart';
import 'package:pj_trip/components/ui/pin_route_sketch.dart';
import 'package:pj_trip/config/app_config.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/map_pin.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/domain/trip_recap.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_travel.dart';
import 'package:pj_trip/services/memory_pass.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';
import 'package:pj_trip/services/service_navigation.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/journal_memories.dart';
import 'package:pj_trip/store/pods_place_view.dart';
import 'package:pj_trip/utils/camera_math.dart';
import 'package:pj_trip/utils/trip_label.dart';

/// 시간이나 GPS 기록을 추정하지 않는다. 사용자가 방문을 체크한 순번과
/// 사진을 넣은 일차만 이용한다.
class ScreenStory extends ConsumerWidget {
  const ScreenStory({super.key, required this.travelId});
  final int travelId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final travel = ref.watch(currentTravelProvider);
    final images = ref.watch(journalPhotosProvider);
    if (travel == null || travel.id != travelId) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l.journalError)),
      );
    }
    final moments = journalMemories([travel], images.valueOrNull ?? const {})
      ..sort((a, b) => a.trip.tripOrder.compareTo(b.trip.tripOrder));
    final route = storyCourse(travel, moments, l);
    final recap = TripRecap(
      travel,
      DateTime.now(),
      photos: images.valueOrNull ?? const {},
    );
    final count = recap.visited;
    final highlight = moments
        .where((m) => m.trip.id == recap.mostPhotos?.id)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(l.storyTitle)),
      body: SafeArea(
        top: false,
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.m,
            AppSpacing.screen,
            AppSpacing.xxl,
          ),
          itemCount: moments.length + 2,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(travel.travelName, style: AppTextStyles.largeTitle),
                  const SizedBox(height: AppSpacing.s),
                  if (recap.finished && moments.isNotEmpty)
                    _TripRecapPanel(
                      recap: recap,
                      highlight: highlight,
                      showPhotos: images.hasValue,
                    )
                  else if (images.hasValue)
                    Text(
                      l.storyJourney(moments.length, count, recap.photoCount),
                      style: AppTextStyles.subRegular.copyWith(color: c.inkSub),
                    ),
                  if (images.isLoading) const CupertinoActivityIndicator(),
                  if (images.hasError)
                    TextButton(
                      onPressed: () => ref.invalidate(journalPhotosProvider),
                      child: Text(l.retry),
                    ),
                  if (!images.isLoading && moments.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xxl),
                      child: Text(l.journalAddPrompt),
                    ),
                  if (count > 0) ...[
                    const SizedBox(height: AppSpacing.l),
                    WeakButton(
                      key: const ValueKey('story-share'),
                      label: l.storyShare,
                      icon: CupertinoIcons.share,
                      onPressed: () async {
                        final text = await showSharePreview(
                          context,
                          travel: route,
                          onRenamePlace: (_, _) async {},
                          appShareUrl: AppConfig.appShareUrl,
                          initialDirections: true,
                        );
                        if (!context.mounted || text == null) return;
                        try {
                          await shareText(
                            text,
                            sharePositionOrigin: globalRectOf(context),
                          );
                        } catch (_) {
                          if (context.mounted) {
                            showAppSnackBar(
                              context,
                              l.errorOccurred,
                              isError: true,
                            );
                          }
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.s),
                    Text(
                      l.storyShareHint,
                      style: AppTextStyles.caption.copyWith(color: c.inkSub),
                    ),
                  ],
                ],
              );
            }
            if (i > moments.length) {
              return Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (count > 0)
                      PrimaryButton(
                        key: const ValueKey('story-replay'),
                        label: l.storyReplay,
                        icon: CupertinoIcons.add,
                        onPressed: () => startCourseTravel(
                          context,
                          initial: TravelCourse.fromTravel(
                            route,
                            route.trips,
                            l.placeLabel,
                          ),
                        ),
                      ),
                    if (recap.finished && recap.unchecked > 0) ...[
                      const SizedBox(height: AppSpacing.s),
                      TextButton.icon(
                        key: const ValueKey('story-next'),
                        icon: const Icon(
                          CupertinoIcons.calendar_badge_plus,
                          size: 18,
                        ),
                        label: Text(
                          l.recapLeft(recap.unchecked),
                          textAlign: TextAlign.center,
                        ),
                        onPressed: () => startCourseTravel(
                          context,
                          initial: recap.remainingCourse(l.placeLabel),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }
            final memory = moments[i - 1];
            final day = memory.trip;
            final visited = day.places.where((p) => p.visited).toList();
            final photos = memory.photos;
            final cover = memory.cover;
            final sorted = [
              if (cover != null) cover,
              ...photos.where((p) => p.id != cover?.id),
            ];
            Widget picture(int index) {
              final photo = sorted[index];
              final tag = day.places.indexWhere((p) => p.id == photo.placeId);
              return InkWell(
                onTap: () => openPhotoViewer(
                  context,
                  PhotoDay(trip: day, date: memory.date),
                  photos,
                  photos.indexOf(photo),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      PhotoFileImage.cover(
                        relativePath: photo.filePath,
                        semanticLabel: l.photoLabel(
                          day.tripOrder,
                          index + 1,
                          photos.length,
                        ),
                        decodeWidth: photos.length == 1 ? 1080 : 660,
                      ),
                      if (tag >= 0)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: ColoredBox(
                            color: Colors.black54,
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.s),
                              child: Row(
                                children: [
                                  const Icon(
                                    CupertinoIcons.location_solid,
                                    size: 15,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Expanded(
                                    child: Text(
                                      day.places[tag].userGivenName ??
                                          l.placeLabel(tag + 1),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.caption.copyWith(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xl),
              child: Material(
                color: c.ticket,
                borderRadius: BorderRadius.circular(AppRadius.ticket),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.l),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        [
                          l.dayLabel(day.tripOrder),
                          if (memory.date != null)
                            formatFullDate(memory.date!, l.localeName),
                        ].join('   ·   '),
                        style: AppTextStyles.headline,
                      ),
                      if (photos.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.m),
                        SizedBox(
                          height: 170,
                          child: photos.length == 1
                              ? picture(0)
                              : ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: photos.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: AppSpacing.s),
                                  itemBuilder: (_, index) => SizedBox(
                                    width: 220,
                                    child: picture(index),
                                  ),
                                ),
                        ),
                      ],
                      if (day.mood != null || day.journal.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.m),
                          child: Text(
                            [
                              if (day.mood != null)
                                journalMoodLabel(l, day.mood!),
                              if (day.journal.trim().isNotEmpty)
                                day.journal.trim(),
                            ].join('  '),
                            style: AppTextStyles.body.copyWith(color: c.ink),
                          ),
                        ),
                      if (visited.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.m),
                        Text(
                          visited.indexed
                              .map(
                                (e) =>
                                    e.$2.userGivenName ??
                                    l.placeLabel(e.$1 + 1),
                              )
                              .join('  →  '),
                          style: AppTextStyles.subStrong,
                        ),
                      ],
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          if (visited.any(
                            (p) => p.provider != PlaceProvider.unlinked,
                          ))
                            TextButton.icon(
                              key: ValueKey('story-map-${day.id}'),
                              onPressed: () => Navigator.of(context).push<void>(
                                MaterialPageRoute(
                                  builder: (_) => _StoryMap(
                                    travel: travel,
                                    day: day.copyWith(places: visited),
                                  ),
                                ),
                              ),
                              icon: const Icon(CupertinoIcons.map, size: 17),
                              label: Text(l.storyMap),
                            ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, day.id),
                            child: Text(l.storyDetails),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StoryMap extends ConsumerWidget {
  const _StoryMap({required this.travel, required this.day});
  final ModelTravel travel;
  final ModelTrip day;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final center = GeoPoint(travel.lat, travel.lng);
    final views = [
      for (final (i, p) in day.places.indexed)
        PlaceView(
          place: p,
          order: i + 1,
          resolution: switch (p.provider) {
            PlaceProvider.pin => const LocalOnly(),
            PlaceProvider.unlinked => const Unlinked(),
            _ =>
              ref
                  .watch(
                    placeResolutionProvider(
                      ResolveRequest.of(
                        p,
                        center: center,
                        languageCode: Localizations.localeOf(
                          context,
                        ).languageCode,
                      ),
                    ),
                  )
                  .when(
                    data: (value) => value,
                    error: (_, _) => const LookupFailed(),
                    loading: () => null,
                  ),
          },
        ),
    ];
    final pins = mapPinsOf(views, l.placeLabel, isKakaoMap: travel.isInKorea);
    final points = [for (final p in pins) p.point];
    final camera = fitCameraToPoints(points);
    final pending = views.any((v) => v.status == PlaceStatus.loading);
    final sketch =
        pins.length >= 2 &&
        pins.length == views.length &&
        views.every((v) => v.place.provider == PlaceProvider.pin);
    Future<void> open(int i) async {
      final p = views[i].place;
      final uri = PlaceLinkTarget.ofPlace(
        p,
        fallbackLabel: l.placeLabel(i + 1),
      ).viewUri;
      if (!await openMapUri(uri) && context.mounted) {
        showAppSnackBar(context, l.directionsFailed, isError: true);
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.storyMap)),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              flex: 5,
              child: camera == null
                  ? Center(
                      child: pending
                          ? const CupertinoActivityIndicator()
                          : Padding(
                              padding: const EdgeInsets.all(AppSpacing.screen),
                              child: Text(l.storyUnmapped),
                            ),
                    )
                  : TripMap(
                      isKorea: travel.isInKorea,
                      camera: camera,
                      pins: pins,
                      onTapPin: (pin) => open(pin.order - 1),
                      offlinePins: sketch
                          ? (height) => PinRouteSketch(
                              points: points,
                              height: height,
                              onSelect: open,
                            )
                          : null,
                    ),
            ),
            Expanded(
              flex: 4,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.screen),
                children: [
                  Text(
                    l.storyVisited,
                    style: AppTextStyles.subStrong.copyWith(color: c.ink),
                  ),
                  if (!pending && pins.length < views.length)
                    Text(
                      l.storyMissing(pins.length),
                      style: AppTextStyles.caption.copyWith(color: c.inkSub),
                    ),
                  for (final (i, v) in views.indexed)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Text('${i + 1}', style: AppTextStyles.monoTime),
                      title: Text(v.place.userGivenName ?? l.placeLabel(i + 1)),
                      trailing: v.place.provider == PlaceProvider.unlinked
                          ? null
                          : const Icon(CupertinoIcons.arrow_up_right_square),
                      onTap: v.place.provider == PlaceProvider.unlinked
                          ? null
                          : () => open(i),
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

class _TripRecapPanel extends StatelessWidget {
  const _TripRecapPanel({
    required this.recap,
    required this.highlight,
    required this.showPhotos,
  });
  final TripRecap recap;
  final JournalMemory? highlight;
  final bool showPhotos;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final memory = highlight;
    return Material(
      key: const ValueKey('story-recap'),
      color: c.ticket,
      borderRadius: BorderRadius.circular(AppRadius.ticket),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.recapFinished,
              style: AppTextStyles.subStrong.copyWith(color: c.coralText),
            ),
            if (recap.planned > 0) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                l.recapProgress(recap.planned, recap.visited),
                style: AppTextStyles.headline,
              ),
              const SizedBox(height: AppSpacing.s),
              LinearProgressIndicator(
                minHeight: 5,
                borderRadius: BorderRadius.circular(4),
                value: recap.visited / recap.planned,
                color: c.coral,
                backgroundColor: c.line,
              ),
            ],
            if (showPhotos) ...[
              const SizedBox(height: AppSpacing.s),
              Text(
                l.recapKept(recap.photoCount, recap.entries),
                style: AppTextStyles.subRegular.copyWith(color: c.inkSub),
              ),
            ],
            if (memory != null && recap.travel.trips.length > 1)
              InkWell(
                key: const ValueKey('story-highlight'),
                onTap: () => openPhotoViewer(
                  context,
                  PhotoDay(trip: memory.trip, date: memory.date),
                  memory.photos,
                  memory.photos.indexOf(memory.cover!),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s),
                  child: Row(
                    children: [
                      const Icon(CupertinoIcons.photo_on_rectangle, size: 19),
                      const SizedBox(width: AppSpacing.s),
                      Expanded(
                        child: Text(
                          l.recapHighlight(memory.trip.tripOrder),
                          style: AppTextStyles.subStrong,
                        ),
                      ),
                      Icon(
                        CupertinoIcons.chevron_right,
                        size: 16,
                        semanticLabel: l.recapPreview(memory.trip.tripOrder),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
