import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_find_trip.dart';
import 'package:pj_trip/components/ui/dashed_line.dart';
import 'package:pj_trip/components/ui/departure_landscape.dart';
import 'package:pj_trip/components/ui/home_departures.dart';
import 'package:pj_trip/components/ui/ticket_deck.dart';
import 'package:pj_trip/components/ui/ticket_shape.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_data_sources.dart';
import 'package:pj_trip/screens/screen_journal.dart';
import 'package:pj_trip/screens/screen_journal_album.dart';
import 'package:pj_trip/screens/screen_travel.dart';
import 'package:pj_trip/screens/travel_list_card.dart';
import 'package:pj_trip/services/photo_backup.dart';
import 'package:pj_trip/services/service_backup.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:pj_trip/utils/city_code.dart';
import 'package:pj_trip/utils/trip_label.dart';
import 'package:pj_trip/utils/safe_log.dart';
import 'package:pj_trip/utils/travel_order.dart';

const double _menuHeaderHeight = 32;

/// 하단 고정 버튼 위로 내용이 자연스럽게 사라지게 하는 그라데이션 높이.
const double _bottomFadeHeight = 36;

enum _HomeMenuAction { album, exportBackup, importBackup, dataSources }

class ScreenHomeHook extends HookConsumerWidget {
  const ScreenHomeHook({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final travelList = ref.watch(travelListProvider);
    final isBackingUp = useState(false);
    final processingFile = useState(false);
    final today = useState(DateUtils.dateOnly(DateTime.now()));
    useOnAppLifecycleStateChange((_, current) {
      if (current == AppLifecycleState.resumed) {
        today.value = DateUtils.dateOnly(DateTime.now());
      }
    });

    void showMessage(String message, {bool isError = false}) {
      showAppSnackBar(context, message, isError: isError);
    }

    void onCreateTravel({PlaceCandidate? presetDestination}) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              ScreenTravelHook(presetDestination: presetDestination),
        ),
      );
    }

    Future<void> onExportBackup() async {
      bool includePhotos = false;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(l10n.exportBackup),
          content: StatefulBuilder(
            builder: (ctx, setLocal) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.exportBackupNotice),
                const SizedBox(height: AppSpacing.m),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: includePhotos,
                  title: Text(
                    l10n.exportPhotoOption,
                    style: AppTextStyles.subStrong,
                  ),
                  onChanged: (value) =>
                      setLocal(() => includePhotos = value ?? false),
                ),
                Text(
                  includePhotos
                      ? '${l10n.exportPhotoNotice}\n${l10n.photoBackupLimit}'
                      : l10n.exportNoPhoto,
                  style: AppTextStyles.subRegular.copyWith(
                    color: colors.inkSub,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            DialogButtonRow(
              cancelLabel: l10n.cancel,
              onCancel: () => Navigator.pop(context, false),
              confirmLabel: l10n.exportAction,
              onConfirm: () => Navigator.pop(context, true),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
      final shareOrigin = globalRectOf(context);
      processingFile.value = true;
      try {
        await ServiceBackup(ref.read(travelRepositoryProvider)).exportAndShare(
          sharePositionOrigin: shareOrigin,
          includePhotos: includePhotos,
        );
      } on UnreadableBackupPhoto catch (error) {
        if (!context.mounted) return;
        processingFile.value = false;
        final trip = ref
            .read(travelListProvider)
            .valueOrNull
            ?.where(
              (travel) => travel.trips.any((day) => day.id == error.tripId),
            )
            .firstOrNull;
        final open = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            scrollable: true,
            title: Text(l10n.backupFailed),
            content: Text(
              l10n.backupPhotoIssue(error.travelName, error.day, error.number),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(MaterialLocalizations.of(ctx).closeButtonLabel),
              ),
              if (trip != null)
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(l10n.backupPhotoCheck),
                ),
            ],
          ),
        );
        if (context.mounted && open == true && trip != null) {
          await openTravelJournal(context, trip, tripId: error.tripId);
        }
      } catch (error) {
        logErrorSafely('Failed to export backup', error);
        showMessage(
          includePhotos ? l10n.photoBackupFailed : l10n.backupFailed,
          isError: true,
        );
      }
    }

    Future<bool> confirmImport(BackupPreview preview) async {
      final isConfirmed = await showDialog<bool>(
        context: context,
        builder: (context) => _ImportBackupDialog(preview: preview),
      );
      return isConfirmed ?? false;
    }

    // 파일을 고른 뒤 추가될 내용을 먼저 보여 주고, 확인을 받아야 DB에 쓴다.
    Future<void> onImportBackup() async {
      final serviceBackup = ServiceBackup(ref.read(travelRepositoryProvider));
      try {
        final file = await serviceBackup.pickFile();
        if (file == null || !context.mounted) return;
        processingFile.value = true;
        final backup = await serviceBackup.readBackup(file);
        if (!context.mounted) return;
        processingFile.value = false;

        final preview = backup.preview;
        if (preview.travelCount == 0) {
          showMessage(l10n.restoreEmpty);
          return;
        }
        final isConfirmed = await confirmImport(preview);
        if (!isConfirmed || !context.mounted) return;
        processingFile.value = true;
        final importedCount = await backup.restore();
        if (!context.mounted) return;
        ref.invalidate(travelListProvider);
        if (preview.photoCount > 0) invalidatePhotoProviders(ref.invalidate);
        showMessage(l10n.restoreDone(importedCount));
      } on FormatException {
        showMessage(l10n.restoreFailed, isError: true);
      } catch (error) {
        logErrorSafely('Failed to import backup', error);
        showMessage(l10n.errorOccurred, isError: true);
      }
    }

    Future<void> onSelectMenu(_HomeMenuAction action) async {
      if (action == _HomeMenuAction.album) {
        await Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => const JournalAlbum()),
        );
        return;
      }
      if (action == _HomeMenuAction.dataSources) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ScreenDataSources()),
        );
        return;
      }
      if (isBackingUp.value) return;
      isBackingUp.value = true;
      try {
        if (action == _HomeMenuAction.exportBackup) {
          await onExportBackup();
        } else {
          await onImportBackup();
        }
      } finally {
        if (context.mounted) {
          processingFile.value = false;
          isBackingUp.value = false;
        }
      }
    }

    final travels = travelList.valueOrNull ?? const <ModelTravel>[];
    final hasTravels = travelList.hasValue && travels.isNotEmpty;
    final canFindTrip =
        travels.length > 1 ||
        travels.any(
          (travel) => travel.trips.any((day) => day.places.isNotEmpty),
        );

    final departuresSliver = SliverToBoxAdapter(
      child: HomeDepartures(
        onSelectCity: (city) => onCreateTravel(
          presetDestination: city.toPlaceCandidate(
            languageCode: Localizations.localeOf(context).languageCode,
          ),
        ),
      ),
    );

    final sortedTravels = sortTravelsByUpcoming(travels, today: today.value);

    Future<void> onFindTrip() async {
      final choice = await showModalBottomSheet<TripSearchResult>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (context) => BotSheetFindTrip(travels: sortedTravels),
      );
      if (choice == null || !context.mounted) return;
      final latest = ref.read(travelListProvider).valueOrNull;
      final travel = latest
          ?.where((item) => item.id == choice.travel.id)
          .firstOrNull;
      if (travel != null) {
        openTravelMap(context, ref, travel, initialTripId: choice.day?.id);
      }
    }

    // 신용카드 묶음처럼 겹친 티켓 덱. 처음에는 가장 가까운 여행이 맨 앞에 온다.
    final myTravelsSliver = SliverToBoxAdapter(
      child: TicketDeck(
        itemCount: sortedTravels.length,
        itemLabelOf: (index) => sortedTravels[index].travelName,
        itemBuilder: (context, index) {
          final travel = sortedTravels[index];
          return TravelListCard(key: ValueKey(travel.id), travel: travel);
        },
      ),
    );

    final travelStatusSliver = SliverToBoxAdapter(
      child: switch (travelList) {
        AsyncError() => EmptyNotice(
          emoji: '⚠️',
          title: l10n.errorOccurred,
          footer: WeakButton(
            label: l10n.retry,
            onPressed: () => ref.invalidate(travelListProvider),
          ),
        ),
        AsyncData() => const _EmptyTicket(),
        _ => const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl * 2),
          child: Center(child: CupertinoActivityIndicator()),
        ),
      },
    );

    // 여행이 있으면 자기 여행을 맨 위에, 출발 안내판은 아래에 둔다.
    // 여행이 없으면 빈 티켓 안내와 출발 안내판으로 시작을 돕는다. 만들기 버튼은 하단 고정 하나다.
    final bottomBarHeight =
        _bottomFadeHeight +
        AppSizes.primaryButtonHeight +
        AppSpacing.m +
        MediaQuery.paddingOf(context).bottom;

    final home = Scaffold(
      extendBody: true,
      bottomNavigationBar: _CreateTripBar(onPressed: onCreateTravel),
      // 스크롤한 내용이 상태 표시줄 밑으로 들어가 시계와 겹치지 않게 위쪽만 막는다.
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _HomeHeader(
                travelCount: travels.length,
                onFindTrip: canFindTrip ? onFindTrip : null,
                onSelectMenu: isBackingUp.value ? null : onSelectMenu,
              ),
            ),
            if (hasTravels) myTravelsSliver else travelStatusSliver,
            departuresSliver,
            // 하단 고정 버튼에 마지막 내용이 가리지 않도록 그 높이만큼 여백을 둔다.
            SliverToBoxAdapter(
              child: SizedBox(height: bottomBarHeight + AppSpacing.l),
            ),
          ],
        ),
      ),
      backgroundColor: colors.bg,
    );
    return Stack(
      children: [
        home,
        if (processingFile.value) ...[
          const Positioned.fill(
            child: ModalBarrier(dismissible: false, color: Color(0x331C2740)),
          ),
          Center(
            child: Material(
              color: colors.ticket,
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CupertinoActivityIndicator(),
                    const SizedBox(height: 10),
                    Text(l10n.backupBusy, style: AppTextStyles.subStrong),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 모노 라벨 "BOARDING PASSES · N", 명조 큰 제목 "My Trips", 오른쪽 가로 ⋯ 메뉴.
/// 스크롤해도 그림자·색이 바뀌지 않는다.
class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.travelCount,
    required this.onSelectMenu,
    required this.onFindTrip,
  });

  final int travelCount;
  final VoidCallback? onFindTrip;
  final ValueChanged<_HomeMenuAction>? onSelectMenu;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.l,
        AppSpacing.s,
        AppSpacing.l,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: TicketCodeLabel(l10n.myTripsCode(travelCount)),
                  ),
                ),
                const SizedBox(height: 2),
                Semantics(
                  header: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.myTrips,
                      style: AppTextStyles.largeTitle.copyWith(
                        color: colors.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (onFindTrip != null)
            IconButton(
              onPressed: onFindTrip,
              tooltip: l10n.findTrips,
              icon: const Icon(CupertinoIcons.search),
            ),
          _HomeMenuButton(onSelected: onSelectMenu),
        ],
      ),
    );
  }
}

/// 첫 여행을 만들기 전에는 출발지 풍경과 안내를 한 장에 인쇄한다.
class _EmptyTicket extends StatelessWidget {
  const _EmptyTicket();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    final departure = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 풍경에 인쇄된 장식이다. 글자 확대는 아래 여행 안내문에 적용한다.
        Text(
          kDepartureCityCode,
          textScaler: TextScaler.noScaling,
          style: AppTextStyles.monoCode.copyWith(color: colors.ink),
        ),
        const SizedBox(width: AppSpacing.s),
        CustomPaint(
          size: const Size(36, AppSpacing.l),
          painter: DashedLinePainter(
            color: colors.inkSub,
            strokeWidth: 1.2,
            dashLength: 4,
            gapLength: 3,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Icon(Icons.flight_takeoff, size: 24, color: colors.coralText),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: ClipPath.shape(
              shape: const TicketHalfBorder(
                isSeamAtBottom: true,
                cornerRadius: AppRadius.ticket,
              ),
              child: CustomPaint(
                painter: SeoulDeparture(
                  dark: Theme.brightnessOf(context) == Brightness.dark,
                ),
                child: Container(
                  height: SeoulDeparture.height,
                  alignment: Alignment.topLeft,
                  padding: const EdgeInsets.only(
                    left: AppSpacing.xl,
                    top: AppSpacing.m,
                  ),
                  child: FittedBox(fit: BoxFit.scaleDown, child: departure),
                ),
              ),
            ),
          ),
          DecoratedBox(
            decoration: ShapeDecoration(
              color: colors.ticket,
              shape: TicketHalfBorder(
                isSeamAtBottom: false,
                cornerRadius: AppRadius.ticket,
                side: BorderSide(color: colors.line),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.l,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.noTrips,
                    style: AppTextStyles.headline.copyWith(color: colors.ink),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.heroSubtitle,
                    style: AppTextStyles.subRegular.copyWith(
                      color: colors.inkSub,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 하단 고정 "새 여행 만들기". 위쪽은 배경색으로 서서히 덮는다.
class _CreateTripBar extends StatelessWidget {
  const _CreateTripBar({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IgnorePointer(
          child: Container(
            height: _bottomFadeHeight,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  colors.bg.withValues(alpha: 0),
                  colors.bg.withValues(alpha: 0.86),
                  colors.bg,
                ],
                stops: const [0, 0.85, 1],
              ),
            ),
          ),
        ),
        ColoredBox(
          color: colors.bg,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                0,
                AppSpacing.screen,
                AppSpacing.m,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      onPressed: onPressed,
                      icon: CupertinoIcons.plus,
                      label: AppLocalizations.of(context).createNewTrip,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * .36,
                    ),
                    child: WeakButton(
                      key: const ValueKey('home-import-course'),
                      onPressed: () => startCourseTravel(context),
                      icon: CupertinoIcons.doc_on_clipboard,
                      label: AppLocalizations.of(context).courseImport,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 홈 더보기 메뉴. 백업에 사진이 포함되지 않는다는 점을 함께 표시한다.
class _HomeMenuButton extends StatelessWidget {
  const _HomeMenuButton({required this.onSelected});

  final ValueChanged<_HomeMenuAction>? onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    return PopupMenuButton<_HomeMenuAction>(
      tooltip: l10n.homeMenu,
      enabled: onSelected != null,
      icon: Icon(
        CupertinoIcons.ellipsis,
        color: onSelected == null ? colors.inkMuted : colors.ink,
      ),
      onSelected: onSelected,
      itemBuilder: (context) => [
        PopupMenuItem(
          value: _HomeMenuAction.album,
          child: _MenuRow(icon: CupertinoIcons.book, label: l10n.journalAlbum),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem(
          enabled: false,
          height: _menuHeaderHeight,
          child: Text(
            l10n.backupAllTrips,
            style: AppTextStyles.fieldLabel.copyWith(color: colors.inkMuted),
          ),
        ),
        PopupMenuItem(
          value: _HomeMenuAction.exportBackup,
          child: _MenuRow(
            icon: CupertinoIcons.square_arrow_up,
            label: l10n.exportBackup,
          ),
        ),
        PopupMenuItem(
          value: _HomeMenuAction.importBackup,
          child: _MenuRow(
            icon: CupertinoIcons.square_arrow_down,
            label: l10n.importBackup,
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem(
          value: _HomeMenuAction.dataSources,
          child: Text(l10n.dataSources),
        ),
      ],
    );
  }
}

/// 가져오기 전 확인: 추가될 여행 수, 구버전 장소 재연결, 중복 가능성을 알린다.
class _ImportBackupDialog extends StatelessWidget {
  const _ImportBackupDialog({required this.preview});

  final BackupPreview preview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasLegacyPlaces = preview.legacyPlaceCount > 0;

    return AlertDialog(
      title: Text(l10n.importBackup),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.importConfirmBody(preview.travelCount)),
          if (preview.photoCount > 0)
            Text(l10n.importPhotos(preview.photoCount)),
          if (hasLegacyPlaces)
            Text(l10n.importLegacyNotice(preview.legacyPlaceCount)),
          const SizedBox(height: AppSpacing.m),
          Text(
            l10n.importDuplicateNotice,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.of(context).inkMuted,
            ),
          ),
        ],
      ),
      actions: [
        DialogButtonRow(
          cancelLabel: l10n.cancel,
          onCancel: () => Navigator.pop(context, false),
          confirmLabel: l10n.importAction,
          onConfirm: () => Navigator.pop(context, true),
        ),
      ],
    );
  }
}

/// 메뉴 항목: 글자 왼쪽, 아이콘 오른쪽(iOS 메뉴 배치).
class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: AppSpacing.l),
        Icon(icon, size: 20),
      ],
    );
  }
}
