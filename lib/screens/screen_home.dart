import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

import 'package:pj_trip/components/ui/travel_card.dart';
import 'package:pj_trip/components/ui/home_carousel.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/service_db.dart';
import 'package:pj_trip/services/service_travel.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';

class ScreenHomeHook extends HookConsumerWidget {
  const ScreenHomeHook({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final travelsState = useState<List<ModelTravel>>([]);
    final currentTravel = ref.watch(currentTravelProvider);
    final heroImage = useState('assets/images/paris.jpg');

    Future<void> deleteTravel(ModelTravel travel) async {
      try {
        final database = await ServiceDB.getDatabase();
        final trips = await database.query(
          'trip',
          where: 'travelId = ?',
          whereArgs: [travel.id],
        );

        for (final trip in trips) {
          await database.delete(
            'place',
            where: 'tripId = ?',
            whereArgs: [trip['id']],
          );
        }

        await database.delete(
          'trip',
          where: 'travelId = ?',
          whereArgs: [travel.id],
        );

        await database.delete(
          'travel',
          where: 'id = ?',
          whereArgs: [travel.id],
        );

        travelsState.value = travelsState.value
            .where((t) => t.id != travel.id)
            .toList();

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${travel.travelName} deleted.'),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.all(16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      } catch (e) {
        debugPrint('Error deleting travel: $e');
      }
    }

    void shareTravel(ModelTravel travel) {
      final tripCount = travel.trips.length;
      final message = 'Sharing travel info.\n\nDuration: $tripCount days';
      final encodedMessage = Uri.encodeComponent(message);
      // ignore: unused_local_variable
      final url =
          'https://www.google.com/maps/dir/?api=1&travelmode=driving&waypoints=$encodedMessage';
    }

    Future<void> navigateToMap(ModelTravel travel) async {
      ref.read(currentTravelProvider.notifier).setCurrentTravel(travel);
      Navigator.pushNamed(context, '/map');
    }

    useEffect(() {
      ServiceTravel.getTravelsWithTrips().then((travels) {
        travelsState.value = travels;
      });
      return null;
    }, [currentTravel.id]);

    final l10n = AppLocalizations.of(context);

    // Provide default values if l10n is not yet initialized (e.g. during heavy reloads)
    final String myTrips = l10n?.myTrips ?? 'My Trips';
    final String createTrip = l10n?.createTrip ?? 'New Trip';
    final String noTrips = l10n?.noTrips ?? 'No trips yet';
    final String planYourTrip = l10n?.planYourTrip ?? 'Tap to create';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.pushNamed(context, '/travel');
          final travels = await ServiceTravel.getTravelsWithTrips();
          travelsState.value = travels;
        },
        icon: const Icon(Icons.add_rounded),
        label: Text(createTrip),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280.0,
            floating: false,
            pinned: true,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 500),
                    child: Image.asset(
                      key: ValueKey(heroImage.value),
                      heroImage.value,
                      fit: BoxFit.cover,
                      color: Colors.black.withValues(alpha: 0.3),
                      colorBlendMode: BlendMode.darken,
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Theme.of(context).scaffoldBackgroundColor,
                        ],
                        stops: const [0.6, 1.0],
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            l10n?.planYourTrip ?? 'Where to next?',
                            style: AppTextStyles.display.copyWith(
                              color: Colors.white,
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Explore the world with us.',
                            style: AppTextStyles.bodyLarge.copyWith(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 32),
                          GestureDetector(
                            onTap: () async {
                              await Navigator.pushNamed(context, '/travel');
                              final travels =
                                  await ServiceTravel.getTravelsWithTrips();
                              travelsState.value = travels;
                            },
                            child: Container(
                              height: 56,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.95),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    blurRadius: 20,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.search_rounded,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    createTrip,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: AppColors.textSecondary,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.1,
                                      ),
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
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 24.0),
              child: HomeCarousel(
                onPageChanged: (imagePath) {
                  heroImage.value = imagePath;
                },
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Text(
                myTrips,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            sliver: travelsState.value.isEmpty
                ? SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 48.0),
                        child: Column(
                          children: [
                            Icon(
                              Icons.flight_takeoff_rounded,
                              size: 80,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withValues(alpha: 0.2),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              noTrips,
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.5),
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final travel = travelsState.value[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: TravelCard(
                          travel: travel,
                          onTap: () => navigateToMap(travel),
                          onDelete: (context) => deleteTravel(travel),
                          onShare: (context) => shareTravel(travel),
                        ),
                      );
                    }, childCount: travelsState.value.length),
                  ),
          ),
          // Bottom padding for FAB
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }
}
