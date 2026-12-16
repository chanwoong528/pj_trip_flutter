import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_share_preview.dart';
import 'package:pj_trip/components/ui/dialog_edit_travel.dart';
import 'package:pj_trip/components/ui/travel_card.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_journal.dart';
import 'package:pj_trip/screens/screen_travel.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:pj_trip/utils/safe_log.dart';
import 'package:pj_trip/utils/trip_label.dart';

void openTravelMap(
  BuildContext context,
  WidgetRef ref,
  ModelTravel travel, {
  int? initialTripId,
}) {
  ref.read(currentTravelProvider.notifier).select(travel);
  Navigator.pushNamed(context, '/map', arguments: initialTripId);
}

/// 홈 여행 목록의 티켓 카드.
/// 열기·정보 수정·삭제·공유를 여기서 처리하고, 바뀌면 [travelListProvider]를 새로 읽게 한다.
class TravelListCard extends ConsumerWidget {
  const TravelListCard({super.key, required this.travel});

  final ModelTravel travel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    void showMessage(String message, {bool isError = false}) {
      showAppSnackBar(context, message, isError: isError);
    }

    Future<void> onDeleteTravel() async {
      final isConfirmed = await showDeleteConfirmDialog(
        context,
        message: l10n.deleteTravelConfirm(travel.travelName),
        countUnsavedPhotos: () =>
            ref.read(photoRepositoryProvider).countUnsavedOfTravel(travel.id),
      );
      if (!isConfirmed || !context.mounted) return;

      // 카드는 목록이 다시 그려지면 사라지므로, 기다린 뒤에는 ref 대신 컨테이너를 쓴다.
      final container = ProviderScope.containerOf(context, listen: false);
      try {
        await container.read(travelRepositoryProvider).deleteTravel(travel.id);
        invalidatePhotoProviders(container.invalidate);
        // invalidate 직후에는 아직 카드가 화면에 있어 알림을 띄울 수 있다.
        container.invalidate(travelListProvider);
        showMessage(l10n.travelDeleted(travel.travelName));
      } catch (error) {
        logErrorSafely('Failed to delete travel', error);
        showMessage(l10n.errorOccurred, isError: true);
      }
    }

    Future<void> onShareTravel(BuildContext cardContext) async {
      // 이름을 저장하는 사이 카드가 다시 그려질 수 있어 ref 대신 컨테이너를 쓴다.
      final container = ProviderScope.containerOf(context, listen: false);
      final origin = globalRectOf(cardContext);
      final route = ModalRoute.of(context);
      final text = await showSharePreview(
        context,
        travel: travel,
        onSchedule: (before, after) async {
          await container
              .read(travelRepositoryProvider)
              .saveSchedule(before, after);
          container.invalidate(travelListProvider);
        },
        onSaveTimes:
            ({
              required travelId,
              required tripId,
              required expected,
              required changes,
              required expectedLocks,
              required lockChanges,
              required expectedEstimates,
              required estimates,
            }) async {
              await container
                  .read(travelRepositoryProvider)
                  .updateDayTimes(
                    travelId: travelId,
                    tripId: tripId,
                    expected: expected,
                    changes: changes,
                    expectedLocks: expectedLocks,
                    lockChanges: lockChanges,
                    expectedEstimates: expectedEstimates,
                    estimates: estimates,
                  );
              container.invalidate(travelListProvider);
            },
        onRenamePlace: (placeId, userLabel) async {
          await container
              .read(travelRepositoryProvider)
              .updatePlaceLabel(placeId, userLabel);
          container.invalidate(travelListProvider);
        },
      );
      if (text == null || route?.isCurrent == false) return;
      try {
        await shareText(
          text,
          subject: travel.travelName,
          sharePositionOrigin: origin,
        );
      } catch (error) {
        logErrorSafely('Failed to share travel', error);
        showMessage(l10n.errorOccurred, isError: true);
      }
    }

    // 다이얼로그 안에서 저장해, 실패해도 입력값을 남긴 채 다시 시도할 수 있게 한다.
    Future<void> onEditTravel() async {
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

    return TravelCard(
      travel: travel,
      onTap: () => openTravelMap(context, ref, travel),
      onJournal: () => openTravelJournal(context, travel),
      onReuse: hasShareablePlace(travel)
          ? () => startCourseTravel(
              context,
              initial: TravelCourse.fromTravel(
                travel,
                travel.trips,
                l10n.placeLabel,
              ),
            )
          : null,
      onEdit: onEditTravel,
      onDelete: (_) => onDeleteTravel(),
      onShare: onShareTravel,
    );
  }
}
