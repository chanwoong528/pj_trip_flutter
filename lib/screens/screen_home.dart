import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:pj_trip/components/ui/dialog_edit_travel.dart';
import 'package:pj_trip/components/ui/home_carousel.dart';
import 'package:pj_trip/components/ui/travel_card.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/constant/constant.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_data_sources.dart';
import 'package:pj_trip/screens/screen_travel.dart';
import 'package:pj_trip/services/service_backup.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:pj_trip/utils/trip_label.dart';
import 'package:pj_trip/utils/safe_log.dart';

const double _heroExpandedHeight = 240;
const double _fabClearance = 100;
const double _menuHeaderHeight = 32;
const Duration _heroImageFadeDuration = Duration(milliseconds: 500);

enum _HomeMenuAction { exportBackup, importBackup, dataSources }

class ScreenHomeHook extends HookConsumerWidget {
  const ScreenHomeHook({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final travelList = ref.watch(travelListProvider);
    final heroImage = useState(representativeCities.first.image);

    void showMessage(String message, {bool isError = false}) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : null,
          behavior: SnackBarBehavior.floating,
        ),
      );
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

    void onOpenTravel(ModelTravel travel) {
      ref.read(currentTravelProvider.notifier).select(travel);
      Navigator.pushNamed(context, '/map');
    }

    Future<void> onDeleteTravel(ModelTravel travel) async {
      final isConfirmed = await showDeleteConfirmDialog(
        context,
        message: l10n.deleteTravelConfirm(travel.travelName),
      );
      if (!isConfirmed) return;

      try {
        await ref.read(travelRepositoryProvider).deleteTravel(travel.id);
        ref.invalidate(travelListProvider);
        showMessage(l10n.travelDeleted(travel.travelName));
      } catch (error) {
        logErrorSafely('Failed to delete travel', error);
        showMessage(l10n.errorOccurred, isError: true);
      }
    }

    Future<void> onShareTravel(
      BuildContext cardContext,
      ModelTravel travel,
    ) async {
      final text = buildItineraryText(
        travel: travel,
        dayLabel: l10n.dayLabel,
        placeLabel: l10n.placeLabel,
        localeName: localeNameOf(context),
        emptyDayText: l10n.noPlacesYet,
      );
      try {
        await shareText(
          text,
          subject: travel.travelName,
          sharePositionOrigin: globalRectOf(cardContext),
        );
      } catch (error) {
        debugPrint('Failed to share travel: $error');
        showMessage(l10n.errorOccurred, isError: true);
      }
    }

    Future<void> onExportBackup() async {
      final shareOrigin = globalRectOf(context);
      try {
        await ServiceBackup(
          ref.read(travelRepositoryProvider),
        ).exportAndShare(sharePositionOrigin: shareOrigin);
      } catch (error) {
        logErrorSafely('Failed to export backup', error);
        showMessage(l10n.backupFailed, isError: true);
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
        final backup = await serviceBackup.pickBackup();
        if (backup == null) return;

        final preview = serviceBackup.preview(backup);
        if (preview.travelCount == 0) {
          showMessage(l10n.restoreEmpty);
          return;
        }
        if (!context.mounted) return;
        final isConfirmed = await confirmImport(preview);
        if (!isConfirmed) return;

        final importedCount = await serviceBackup.importBackup(backup);
        ref.invalidate(travelListProvider);
        showMessage(l10n.restoreDone(importedCount));
      } on FormatException {
        showMessage(l10n.restoreFailed, isError: true);
      } catch (error) {
        logErrorSafely('Failed to import backup', error);
        showMessage(l10n.errorOccurred, isError: true);
      }
    }

    // 다이얼로그 안에서 저장해, 실패해도 입력값을 남긴 채 다시 시도할 수 있게 한다.
    Future<void> onEditTravel(ModelTravel travel) async {
      final repository = ref.read(travelRepositoryProvider);
      final container = ProviderScope.containerOf(context, listen: false);
      await showDialog<TravelInfoEdit>(
        context: context,
        builder: (context) => DialogEditTravel(
          travel: travel,
          onSubmit: (edit) async {
            await repository.updateTravel(
              travel.id,
              travelName: edit.travelName,
              startDate: edit.startDate,
            );
            container.invalidate(travelListProvider);
          },
        ),
      );
    }

    void onSelectMenu(_HomeMenuAction action) {
      switch (action) {
        case _HomeMenuAction.exportBackup:
          onExportBackup();
        case _HomeMenuAction.importBackup:
          onImportBackup();
        case _HomeMenuAction.dataSources:
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ScreenDataSources()),
          );
      }
    }

    final travels = travelList.value ?? const <ModelTravel>[];
    final hasTravels = travelList.hasValue && travels.isNotEmpty;

    final recommendedSlivers = [
      _SectionTitle(title: l10n.recommendedCities),
      SliverToBoxAdapter(
        child: HomeCarousel(
          onTapCity: (city) =>
              onCreateTravel(presetDestination: city.toPlaceCandidate()),
          onPageChanged: hasTravels
              ? null
              : (city) => heroImage.value = city.image,
        ),
      ),
    ];

    final myTravelSlivers = [
      _SectionTitle(title: l10n.myTrips),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        sliver: SliverList.separated(
          itemCount: travels.length,
          separatorBuilder: (context, index) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final travel = travels[index];
            return TravelCard(
              travel: travel,
              onTap: () => onOpenTravel(travel),
              onEdit: () => onEditTravel(travel),
              onDelete: (_) => onDeleteTravel(travel),
              onShare: (cardContext) => onShareTravel(cardContext, travel),
            );
          },
        ),
      ),
    ];

    final travelStatusSliver = SliverToBoxAdapter(
      child: switch (travelList) {
        AsyncError() => _HomeNotice(
          icon: Icons.error_outline_rounded,
          message: l10n.errorOccurred,
        ),
        AsyncData() => _HomeNotice(
          icon: Icons.flight_takeoff_rounded,
          message: l10n.noTrips,
        ),
        _ => const Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator()),
        ),
      },
    );

    // 여행이 있으면 자기 여행을 맨 위에, 추천 도시는 아래에 둔다.
    // 여행이 없으면 히어로와 추천 도시로 시작을 돕는다. 만들기 버튼은 FAB 하나다.
    final slivers = hasTravels
        ? [
            SliverAppBar(
              pinned: true,
              title: Text(l10n.appTitle),
              actions: [_HomeMenuButton(onSelected: onSelectMenu)],
            ),
            ...myTravelSlivers,
            ...recommendedSlivers,
          ]
        : [
            SliverAppBar(
              expandedHeight: _heroExpandedHeight,
              pinned: true,
              backgroundColor: theme.scaffoldBackgroundColor,
              actions: [
                _HomeMenuButton(
                  onSelected: onSelectMenu,
                  iconColor: Colors.white,
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: _HomeHero(image: heroImage.value),
              ),
            ),
            travelStatusSliver,
            ...recommendedSlivers,
          ];

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: onCreateTravel,
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.createTrip),
      ),
      body: CustomScrollView(
        slivers: [
          ...slivers,
          // FAB에 마지막 내용이 가리지 않도록 여백을 둔다.
          const SliverToBoxAdapter(child: SizedBox(height: _fabClearance)),
        ],
      ),
    );
  }
}

/// 홈 더보기 메뉴. 백업은 '전체 여행 백업' 묶음으로 보여 준다.
class _HomeMenuButton extends StatelessWidget {
  const _HomeMenuButton({required this.onSelected, this.iconColor});

  final ValueChanged<_HomeMenuAction> onSelected;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return PopupMenuButton<_HomeMenuAction>(
      tooltip: l10n.more,
      icon: Icon(Icons.more_vert, color: iconColor),
      onSelected: onSelected,
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          height: _menuHeaderHeight,
          child: Text(
            l10n.backupAllTrips,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        PopupMenuItem(
          value: _HomeMenuAction.exportBackup,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.upload_file_rounded),
            title: Text(l10n.exportBackup),
          ),
        ),
        PopupMenuItem(
          value: _HomeMenuAction.importBackup,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.download_rounded),
            title: Text(l10n.importBackup),
          ),
        ),
        const PopupMenuDivider(),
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
          if (hasLegacyPlaces)
            Text(l10n.importLegacyNotice(preview.legacyPlaceCount)),
          const SizedBox(height: 12),
          Text(
            l10n.importDuplicateNotice,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.importAction),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      sliver: SliverToBoxAdapter(
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({required this.image});

  final String image;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: _heroImageFadeDuration,
          child: Image.asset(
            image,
            key: ValueKey(image),
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            color: Colors.black.withValues(alpha: 0.3),
            colorBlendMode: BlendMode.darken,
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, theme.scaffoldBackgroundColor],
              stops: const [0.6, 1.0],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  l10n.heroTitle,
                  style: AppTextStyles.display.copyWith(
                    color: Colors.white,
                    fontSize: 36,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.heroSubtitle,
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HomeNotice extends StatelessWidget {
  const _HomeNotice({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final fadedColor = Theme.of(context).colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(
        children: [
          Icon(icon, size: 80, color: fadedColor.withValues(alpha: 0.2)),
          const SizedBox(height: 16),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: fadedColor.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}
