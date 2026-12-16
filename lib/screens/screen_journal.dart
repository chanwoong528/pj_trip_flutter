import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/day_choice_chips.dart';
import 'package:pj_trip/components/ui/journal_editor.dart';
import 'package:pj_trip/components/ui/photo/photo_actions.dart';
import 'package:pj_trip/components/ui/photo/photo_day.dart';
import 'package:pj_trip/components/ui/photo/photo_day_footer.dart';
import 'package:pj_trip/components/ui/photo/photo_file_image.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_memory_pass.dart';
import 'package:pj_trip/screens/screen_story.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/journal_memories.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:pj_trip/utils/safe_log.dart';
import 'package:pj_trip/utils/trip_label.dart';

/// 일정의 사진 영역, 홈의 여행 메뉴 또는 추억 앨범에서 연다.
Future<void> openTravelJournal(
  BuildContext context,
  ModelTravel travel, {
  int? tripId,
}) async {
  if (travel.trips.isEmpty) {
    showAppSnackBar(
      context,
      AppLocalizations.of(context).journalError,
      isError: true,
    );
    return;
  }
  final container = ProviderScope.containerOf(context, listen: false);
  if (!identical(container.read(currentTravelProvider), travel)) {
    container.read(currentTravelProvider.notifier).select(travel);
  }
  final requested = travel.trips.indexWhere((d) => d.id == tripId);
  final initial = requested >= 0
      ? requested
      : travel.dayIndexOn(DateTime.now()) ?? 0;
  await Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => _Journal(travelId: travel.id, initial: initial),
    ),
  );
}

class _Journal extends ConsumerStatefulWidget {
  const _Journal({required this.travelId, required this.initial});
  final int travelId;
  final int initial;
  @override
  ConsumerState<_Journal> createState() => _JournalState();
}

class _JournalState extends ConsumerState<_Journal> {
  late int index = widget.initial;
  late final pages = PageController(initialPage: index);

  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final travel = ref.watch(currentTravelProvider);
    final l = AppLocalizations.of(context);
    final c = AppColors.of(context);
    if (travel == null ||
        travel.id != widget.travelId ||
        travel.trips.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l.journalError)),
      );
    }
    final trips = travel.trips;
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Text(travel.travelName, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            key: const ValueKey('trip-story'),
            tooltip: l.storyTitle,
            icon: const Icon(CupertinoIcons.book),
            onPressed: () async {
              final tripId = await Navigator.push<int>(
                context,
                MaterialPageRoute(
                  builder: (_) => ScreenStory(travelId: travel.id),
                ),
              );
              if (!mounted || tripId == null || !pages.hasClients) return;
              final next = trips.indexWhere((t) => t.id == tripId);
              if (next >= 0) pages.jumpToPage(next);
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DayChoiceChips(
              trips: trips,
              selectedTripId: trips[index.clamp(0, trips.length - 1)].id,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screen,
                vertical: 6,
              ),
              tripLabelOf: (trip) => l.dayLabel(trip.tripOrder),
              chipLabelOf: (trip) => formatTripChipLabel(
                dayChip: l.dayChip(padDayNumber(trip.tripOrder)),
                date: travel.dateOfTrip(trip.tripOrder),
              ),
              onSelected: (id) {
                final page = trips.indexWhere((trip) => trip.id == id);
                if (page >= 0) pages.jumpToPage(page);
              },
            ),
            Expanded(
              child: PageView.builder(
                controller: pages,
                itemCount: trips.length,
                onPageChanged: (value) => setState(() => index = value),
                itemBuilder: (_, i) {
                  final trip = trips[i];
                  return _JournalPage(
                    key: ValueKey(trip.id),
                    travel: travel,
                    day: PhotoDay(
                      trip: trip,
                      date: travel.dateOfTrip(trip.tripOrder),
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

class _JournalPage extends ConsumerStatefulWidget {
  const _JournalPage({super.key, required this.travel, required this.day});
  final ModelTravel travel;
  final PhotoDay day;
  @override
  ConsumerState<_JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends ConsumerState<_JournalPage> {
  bool _busy = false;
  Future<void> _update(
    Future<void> Function(CurrentTravel current) save, {
    String? message,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await save(ref.read(currentTravelProvider.notifier));
      if (mounted && message != null) showAppSnackBar(context, message);
    } catch (error) {
      logErrorSafely('Update diary failed', error);
      if (mounted) {
        showAppSnackBar(
          context,
          AppLocalizations.of(context).errorOccurred,
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _chooseCover(JournalMemory page) async {
    final photos = page.photos;
    final l = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final selected = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: c.bg,
      builder: (ctx) => SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(ctx).height * .62,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: Text(
                  l.journalSelectCover,
                  style: AppTextStyles.headline,
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 150,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: photos.length,
                  itemBuilder: (_, i) {
                    final photo = photos[i];
                    final picked = photo.id == page.cover?.id;
                    return Semantics(
                      selected: picked,
                      button: true,
                      child: GestureDetector(
                        key: ValueKey('cover-${photo.id}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.pop(ctx, photo.id),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.chip),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              PhotoFileImage.cover(
                                relativePath: photo.filePath,
                                semanticLabel: l.photoLabel(
                                  page.trip.tripOrder,
                                  i + 1,
                                  photos.length,
                                ),
                                decodeWidth: 360,
                              ),
                              if (picked)
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: CircleAvatar(
                                    radius: 14,
                                    backgroundColor: c.coral,
                                    child: const Icon(
                                      CupertinoIcons.check_mark,
                                      color: AppPalette.white,
                                      size: 18,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || selected == null || selected == page.cover?.id) return;
    await _update(
      (current) => current.setDayCover(page.trip.id, selected),
      message: l.journalCoverDone,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final day = widget.day;
    final trip = day.trip;
    final result = ref.watch(dayPhotosProvider(day.tripId));
    final photos = result.valueOrNull ?? const <ModelPhoto>[];
    final page = JournalMemory(
      travel: widget.travel,
      trip: trip,
      date: day.date,
      photos: photos,
    );
    final cover = page.cover;
    final hasEntry = trip.journal.isNotEmpty || trip.mood != null;
    final visited = trip.places.where((p) => p.visited).length;
    void edit() {
      final current = ref.read(currentTravelProvider.notifier);
      showJournalEditor(
        context,
        day: day,
        cover: cover,
        onSave: (journal, mood) => current.saveJournal(trip.id, journal, mood),
      );
    }

    return SingleChildScrollView(
      key: PageStorageKey('journal-${trip.id}'),
      padding: const EdgeInsets.only(top: 14, bottom: 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 630),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screen,
                ),
                padding: const EdgeInsets.fromLTRB(11, 11, 11, 7),
                decoration: BoxDecoration(
                  color: c.ticket,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  boxShadow: AppShadows.ticket,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (cover != null)
                      Semantics(
                        button: true,
                        child: GestureDetector(
                          onTap: () => openPhotoViewer(
                            context,
                            day,
                            photos,
                            photos.indexOf(cover),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(9),
                            child: AspectRatio(
                              aspectRatio: 1.56,
                              child: PhotoFileImage.cover(
                                relativePath: cover.filePath,
                                semanticLabel: l.photoLabel(
                                  trip.tripOrder,
                                  photos.indexOf(cover) + 1,
                                  photos.length,
                                ),
                                decodeWidth: 1080,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (result.hasError)
                      TextButton.icon(
                        onPressed: () =>
                            ref.invalidate(dayPhotosProvider(day.tripId)),
                        icon: const Icon(CupertinoIcons.refresh),
                        label: Text('${l.photoError} ${l.retry}'),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 0, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              day.date == null
                                  ? l.dayLabel(day.tripOrder)
                                  : formatFullDate(day.date!, l.localeName),
                              style: AppTextStyles.cityTitle.copyWith(
                                color: c.ink,
                              ),
                            ),
                          ),
                          if (photos.length > 1)
                            IconButton(
                              onPressed: _busy
                                  ? null
                                  : () => _chooseCover(page),
                              tooltip: l.journalCover,
                              icon: const Icon(
                                CupertinoIcons.photo_on_rectangle,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 14, 8, 14),
                      child: Text(
                        trip.journal.isEmpty
                            ? l.journalWritePrompt
                            : trip.journal,
                        style: AppTextStyles.cityTitle.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                          height: 1.85,
                          color: trip.journal.isEmpty ? c.inkMuted : c.ink,
                        ),
                      ),
                    ),
                    Divider(color: c.line, height: 1),
                    Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      children: [
                        if (trip.mood case final mood?) ...[
                          Icon(journalMoodIcon(mood), size: 19, color: c.coral),
                          Text(
                            journalMoodLabel(l, mood),
                            style: AppTextStyles.subStrong.copyWith(
                              color: c.ink,
                            ),
                          ),
                        ],
                        TextButton.icon(
                          onPressed: _busy ? null : edit,
                          icon: const Icon(CupertinoIcons.pencil, size: 19),
                          label: Text(
                            hasEntry ? l.journalEdit : l.journalWrite,
                          ),
                        ),
                        if (cover != null || visited > 0 || hasEntry)
                          TextButton.icon(
                            key: ValueKey('make-memory-pass-${trip.id}'),
                            onPressed: _busy
                                ? null
                                : () => Navigator.push<void>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          ScreenMemoryPass(memory: page),
                                    ),
                                  ),
                            icon: const Icon(CupertinoIcons.ticket, size: 19),
                            label: Text(l.memoryPass),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              PhotoDayFooter(day: day),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (trip.places.isNotEmpty) ...[
                      Text(
                        visited == 0
                            ? l.journalWhere
                            : l.journalVisited(visited),
                        style: AppTextStyles.headline.copyWith(color: c.ink),
                      ),
                      if (visited == 0)
                        Text(
                          l.journalWhereHint,
                          style: AppTextStyles.subRegular.copyWith(
                            color: c.inkSub,
                          ),
                        ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final (i, p) in trip.places.indexed)
                            FilterChip(
                              key: ValueKey('visited-${p.id}'),
                              selected: p.visited,
                              selectedColor: c.coralWeak,
                              label: Text(
                                p.userGivenName ?? l.placeLabel(i + 1),
                                overflow: TextOverflow.ellipsis,
                              ),
                              tooltip: p.visited
                                  ? l.journalResetVisit
                                  : l.journalVisitedAction,
                              onSelected: _busy
                                  ? null
                                  : (v) => _update(
                                      (current) =>
                                          current.setVisited(trip.id, p.id, v),
                                    ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      children: [
                        Icon(CupertinoIcons.lock, size: 14, color: c.inkMuted),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            l.journalVisitPrivacy,
                            style: AppTextStyles.caption.copyWith(
                              color: c.inkSub,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
