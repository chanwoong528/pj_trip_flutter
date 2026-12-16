import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_find_trip.dart';
import 'package:pj_trip/components/ui/custom_text_field.dart';
import 'package:pj_trip/components/ui/journal_editor.dart';
import 'package:pj_trip/components/ui/photo/photo_actions.dart';
import 'package:pj_trip/components/ui/photo/photo_day.dart';
import 'package:pj_trip/components/ui/photo/photo_file_image.dart';
import 'package:pj_trip/components/ui/ticket_shape.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_journal.dart';
import 'package:pj_trip/screens/screen_travel.dart';
import 'package:pj_trip/store/journal_memories.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:pj_trip/utils/trip_label.dart';

/// 기기에 남긴 하루를 여행과 관계없이 최신 날짜부터 펼쳐 본다.
class JournalAlbum extends ConsumerStatefulWidget {
  const JournalAlbum({super.key});

  @override
  ConsumerState<JournalAlbum> createState() => _JournalAlbumState();
}

class _JournalAlbumState extends ConsumerState<JournalAlbum> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _open(ModelTravel travel, int? tripId) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await openTravelJournal(context, travel, tripId: tripId);
  }

  Future<void> _chooseTravel(List<ModelTravel> travels) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (travels.isEmpty) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => const ScreenTravelHook()),
      );
      return;
    }
    final selection = await showModalBottomSheet<TripSearchResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BotSheetFindTrip(travels: travels),
    );
    if (mounted && selection != null) {
      await _open(selection.travel, selection.day?.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final travelState = ref.watch(travelListProvider);
    final photoState = ref.watch(journalPhotosProvider);
    final travels = travelState.valueOrNull ?? const <ModelTravel>[];
    final query = _search.text.trim();
    final today = DateTime.now();
    final failed = travelState.hasError || photoState.hasError;
    final ready = travelState.hasValue && photoState.hasValue;
    final found = journalMemories(
      travels,
      photoState.valueOrNull ?? const {},
      query: query,
    );
    final memories = query.isEmpty ? anniversariesFirst(found, today) : found;
    final showSearch =
        ready && !failed && (memories.isNotEmpty || query.isNotEmpty);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.journalAlbum),
        actions: [
          if (showSearch)
            IconButton(
              tooltip: l.journalWriteAnother,
              onPressed: () => _chooseTravel(travels),
              icon: const Icon(CupertinoIcons.square_pencil),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.all(AppSpacing.screen),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TicketCodeLabel(l.journalAlbumCode),
                        const SizedBox(height: AppSpacing.s),
                        Text(
                          l.journalRecall,
                          style: AppTextStyles.largeTitle.copyWith(
                            color: AppColors.of(context).ink,
                          ),
                        ),
                        if (showSearch) ...[
                          const SizedBox(height: AppSpacing.l),
                          CustomTextField(
                            controller: _search,
                            hintText: l.journalFind,
                            prefixIcon: CupertinoIcons.search,
                            textInputAction: TextInputAction.search,
                            onChanged: (_) => setState(() {}),
                            suffixIcon: _search.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: MaterialLocalizations.of(
                                      context,
                                    ).clearButtonTooltip,
                                    onPressed: () => setState(_search.clear),
                                    icon: const Icon(
                                      CupertinoIcons.xmark_circle_fill,
                                      size: 18,
                                    ),
                                  ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (failed)
                  SliverToBoxAdapter(
                    child: EmptyNotice(
                      title: l.journalError,
                      footer: WeakButton(
                        onPressed: () {
                          ref.invalidate(travelListProvider);
                          ref.invalidate(journalPhotosProvider);
                        },
                        label: l.retry,
                      ),
                    ),
                  )
                else if (!ready)
                  const SliverToBoxAdapter(
                    child: Center(child: CupertinoActivityIndicator()),
                  )
                else if (memories.isEmpty)
                  SliverToBoxAdapter(
                    child: query.isNotEmpty
                        ? EmptyNotice(title: l.journalNoResults)
                        : EmptyNotice(
                            title: l.journalNone,
                            description: l.journalAddPrompt,
                            footer: PrimaryButton(
                              onPressed: () => _chooseTravel(travels),
                              label: travels.isEmpty
                                  ? l.createTrip
                                  : l.journalPickTrip,
                              icon: CupertinoIcons.square_pencil,
                            ),
                          ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screen,
                    ),
                    sliver: SliverList.builder(
                      itemCount: memories.length,
                      itemBuilder: (context, index) {
                        final memory = memories[index];
                        return _MemoryTicket(
                          key: ValueKey(memory.trip.id),
                          memory: memory,
                          today: today,
                          onTap: () => _open(memory.travel, memory.trip.id),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MemoryTicket extends StatelessWidget {
  const _MemoryTicket({
    super.key,
    required this.memory,
    required this.today,
    required this.onTap,
  });

  final JournalMemory memory;
  final DateTime today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final date = memory.date;
    final trip = memory.trip;
    final cover = memory.cover;
    final matches = memory.matchingPhotos;
    final tags = matches.map((p) => p.placeId).toSet();
    final place = tags.length == 1
        ? trip.places
              .where((p) => tags.contains(p.id))
              .firstOrNull
              ?.userGivenName
        : null;
    final mood = trip.mood;
    final journal = trip.journal.trim().replaceAll(RegExp(r'\s+'), ' ');
    final visits = [
      for (final (i, place) in trip.places.indexed)
        if (place.visited) place.userGivenName ?? l.placeLabel(i + 1),
    ];
    final when = [
      if (date != null) formatFullDate(date, localeNameOf(context)),
      l.dayLabel(trip.tripOrder),
    ].join(' · ');

    ShapeDecoration paper(bool top) => ShapeDecoration(
      color: colors.ticket,
      shadows: AppShadows.ticket,
      shape: TicketHalfBorder(
        isSeamAtBottom: top,
        cornerRadius: AppRadius.ticket,
        side: BorderSide(color: colors.line),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      child: Semantics(
        button: true,
        child: Pressable(
          onTap: onTap,
          scaleOnPress: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                decoration: paper(true),
                padding: const EdgeInsets.all(AppSpacing.l),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (cover != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.chip),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: ColoredBox(
                            color: colors.bgDeep,
                            child: PhotoFileImage.cover(
                              relativePath: cover.filePath,
                              semanticLabel: l.photoCount(memory.photos.length),
                              decodeWidth: 960,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.m),
                    ],
                    Wrap(
                      spacing: AppSpacing.s,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (date != null &&
                            date.year < today.year &&
                            date.month == today.month &&
                            date.day == today.day)
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.coralWeak,
                              borderRadius: BorderRadius.circular(
                                AppRadius.chip,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.s,
                                vertical: AppSpacing.xs,
                              ),
                              child: Text(
                                l.journalOnThisDay(today.year - date.year),
                                style: AppTextStyles.subStrong.copyWith(
                                  color: colors.ink,
                                ),
                              ),
                            ),
                          ),
                        Text(
                          when,
                          style: AppTextStyles.caption.copyWith(
                            color: colors.inkSub,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            memory.travel.travelName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.cityTitle.copyWith(
                              color: colors.ink,
                            ),
                          ),
                        ),
                        Icon(
                          CupertinoIcons.chevron_right,
                          size: 18,
                          color: colors.inkMuted,
                        ),
                      ],
                    ),
                    if (journal.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s),
                      Text(
                        journal,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.body.copyWith(
                          color: colors.inkSub,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                decoration: paper(false),
                padding: const EdgeInsets.all(AppSpacing.l),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.l,
                      runSpacing: AppSpacing.s,
                      children: [
                        if (mood != null)
                          _Detail(
                            journalMoodIcon(mood),
                            journalMoodLabel(l, mood),
                          ),
                        if (cover != null)
                          _Detail(
                            CupertinoIcons.photo,
                            l.photoCount(memory.photos.length),
                          ),
                        if (visits.isNotEmpty)
                          _Detail(
                            CupertinoIcons.location_solid,
                            l.journalVisited(visits.length),
                          ),
                        if (mood == null && cover == null && visits.isEmpty)
                          _Detail(CupertinoIcons.book, l.journalName),
                      ],
                    ),
                    if (matches.isNotEmpty)
                      TextButton.icon(
                        key: ValueKey('album-photos-${trip.id}'),
                        onPressed: () => openPhotoViewer(
                          context,
                          PhotoDay(trip: trip, date: date),
                          matches,
                          0,
                        ),
                        icon: const Icon(CupertinoIcons.tag, size: 18),
                        label: Text(
                          place == null
                              ? l.photoSearchGroup(matches.length)
                              : l.photoSearchMatch(place, matches.length),
                        ),
                      ),
                    if (visits.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s),
                      Text(
                        visits.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.subRegular.copyWith(
                          color: colors.inkSub,
                        ),
                      ),
                    ],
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

class _Detail extends StatelessWidget {
  const _Detail(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: colors.coral, size: 17),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            label,
            style: AppTextStyles.subStrong.copyWith(color: colors.inkSub),
          ),
        ),
      ],
    );
  }
}
