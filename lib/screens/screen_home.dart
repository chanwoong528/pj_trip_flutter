import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:pj_trip/components/ui/dialog_edit_travel.dart';
import 'package:pj_trip/components/ui/home_carousel.dart';
import 'package:pj_trip/components/ui/travel_card.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/constant/constant.dart';
import 'package:pj_trip/db/model/model_travel.dart';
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

const double _heroExpandedHeight = 280;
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

    Future<void> onImportBackup() async {
      try {
        final importedCount = await ServiceBackup(
          ref.read(travelRepositoryProvider),
        ).pickAndImport();
        if (importedCount == null) return;

        ref.invalidate(travelListProvider);
        showMessage(l10n.restoreDone(importedCount));
      } on FormatException {
        showMessage(l10n.restoreFailed, isError: true);
      } catch (error) {
        logErrorSafely('Failed to import backup', error);
        showMessage(l10n.errorOccurred, isError: true);
      }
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

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: onCreateTravel,
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.createTrip),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: _heroExpandedHeight,
            pinned: true,
            backgroundColor: theme.scaffoldBackgroundColor,
            actions: [
              PopupMenuButton<_HomeMenuAction>(
                tooltip: l10n.more,
                icon: const Icon(Icons.more_vert, color: Colors.white),
                onSelected: onSelectMenu,
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: _HomeMenuAction.exportBackup,
                    child: Text(l10n.exportBackup),
                  ),
                  PopupMenuItem(
                    value: _HomeMenuAction.importBackup,
                    child: Text(l10n.importBackup),
                  ),
                  PopupMenuItem(
                    value: _HomeMenuAction.dataSources,
                    child: Text(l10n.dataSources),
                  ),
                ],
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _HomeHero(
                image: heroImage.value,
                onTapCreate: onCreateTravel,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 24),
              child: HomeCarousel(
                onTapCity: (city) =>
                    onCreateTravel(presetDestination: city.toPlaceCandidate()),
                onPageChanged: (city) => heroImage.value = city.image,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Text(
                l10n.myTrips,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            sliver: switch (travelList) {
              AsyncData(value: final travels) when travels.isNotEmpty =>
                SliverList.separated(
                  itemCount: travels.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final travel = travels[index];
                    return TravelCard(
                      travel: travel,
                      onTap: () => onOpenTravel(travel),
                      onDelete: (_) => onDeleteTravel(travel),
                      onShare: (cardContext) =>
                          onShareTravel(cardContext, travel),
                    );
                  },
                ),
              AsyncData() => SliverToBoxAdapter(
                child: _HomeNotice(
                  icon: Icons.flight_takeoff_rounded,
                  message: l10n.noTrips,
                ),
              ),
              AsyncError() => SliverToBoxAdapter(
                child: _HomeNotice(
                  icon: Icons.error_outline_rounded,
                  message: l10n.errorOccurred,
                ),
              ),
              _ => const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(top: 48),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
            },
          ),
          // FAB에 마지막 카드가 가리지 않도록 여백을 둔다.
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({required this.image, required this.onTapCreate});

  final String image;
  final VoidCallback onTapCreate;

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
                const SizedBox(height: 32),
                _HeroCreateButton(label: l10n.createTrip, onTap: onTapCreate),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroCreateButton extends StatelessWidget {
  const _HeroCreateButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 16,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.primary,
                    size: 20,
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
