import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_share_preview.dart';
import 'package:pj_trip/components/ui/dashed_line.dart';
import 'package:pj_trip/components/ui/dialog_edit_travel.dart';
import 'package:pj_trip/components/ui/home_departures.dart';
import 'package:pj_trip/components/ui/travel_card.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_data_sources.dart';
import 'package:pj_trip/screens/screen_travel.dart';
import 'package:pj_trip/services/service_backup.dart';
import 'package:pj_trip/services/service_share.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:pj_trip/store/pods_travel.dart';
import 'package:pj_trip/utils/city_code.dart';
import 'package:pj_trip/utils/trip_label.dart';
import 'package:pj_trip/utils/safe_log.dart';

const double _menuHeaderHeight = 32;

/// 하단 고정 버튼 위로 내용이 자연스럽게 사라지게 하는 그라데이션 높이.
const double _bottomFadeHeight = 24;

enum _HomeMenuAction { exportBackup, importBackup, dataSources }

class ScreenHomeHook extends HookConsumerWidget {
  const ScreenHomeHook({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final travelList = ref.watch(travelListProvider);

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

    void onOpenTravel(ModelTravel travel) {
      ref.read(currentTravelProvider.notifier).select(travel);
      Navigator.pushNamed(context, '/map');
    }

    Future<void> onDeleteTravel(ModelTravel travel) async {
      final unsavedPhotoCount = await ref
          .read(photoRepositoryProvider)
          .countUnsavedOfTravel(travel.id);
      if (!context.mounted) return;
      final isConfirmed = await showDeleteConfirmDialog(
        context,
        message: [
          l10n.deleteTravelConfirm(travel.travelName),
          if (unsavedPhotoCount > 0)
            l10n.photoDeleteUnsavedWarning(unsavedPhotoCount),
        ].join('\n'),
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
      final localeName = localeNameOf(context);
      final text = await showSharePreview(
        context,
        hasMemo: hasShareableMemo(travel),
        buildText: ({required includeMemo}) => buildItineraryText(
          travel: travel,
          dayLabel: l10n.dayLabel,
          placeLabel: l10n.placeLabel,
          localeName: localeName,
          emptyDayText: l10n.noPlacesYet,
          includeMemo: includeMemo,
        ),
      );
      if (text == null || !cardContext.mounted) return;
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

    final departuresSliver = SliverToBoxAdapter(
      child: HomeDepartures(
        onSelectCity: (city) =>
            onCreateTravel(presetDestination: city.toPlaceCandidate()),
      ),
    );

    final myTravelSlivers = [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.s,
          AppSpacing.screen,
          0,
        ),
        sliver: SliverList.separated(
          itemCount: travels.length,
          separatorBuilder: (context, index) =>
              const SizedBox(height: AppSpacing.l),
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
        AsyncError() => EmptyNotice(emoji: '⚠️', title: l10n.errorOccurred),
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

    return Scaffold(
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
                onSelectMenu: onSelectMenu,
              ),
            ),
            if (hasTravels) ...myTravelSlivers else travelStatusSliver,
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
  }
}

/// 모노 라벨 "MY TRIPS · N", 명조 큰 제목 "나의 여행", 오른쪽 가로 ⋯ 메뉴.
/// 스크롤해도 그림자·색이 바뀌지 않는다.
class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.travelCount, required this.onSelectMenu});

  final int travelCount;
  final ValueChanged<_HomeMenuAction> onSelectMenu;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.l,
        AppSpacing.s,
        AppSpacing.m,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: TicketCodeLabel(l10n.myTripsCode(travelCount)),
                ),
                const SizedBox(height: 2),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.myTrips,
                    style: AppTextStyles.largeTitle.copyWith(color: colors.ink),
                  ),
                ),
              ],
            ),
          ),
          _HomeMenuButton(onSelected: onSelectMenu),
        ],
      ),
    );
  }
}

/// 여행이 없을 때: 점선 테두리의 빈 티켓 안에 안내 문구.
class _EmptyTicket extends StatelessWidget {
  const _EmptyTicket();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.s,
        AppSpacing.screen,
        0,
      ),
      child: CustomPaint(
        painter: DashedBorderPainter(
          color: colors.lineStrong,
          radius: AppRadius.ticket,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.xxl + AppSpacing.s,
          ),
          child: Column(
            children: [
              ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      kDepartureCityCode,
                      style: AppTextStyles.monoCode.copyWith(color: colors.ink),
                    ),
                    const SizedBox(width: AppSpacing.s),
                    CustomPaint(
                      size: const Size(AppSpacing.xxl, AppSpacing.l),
                      painter: DashedLinePainter(
                        color: colors.inkMuted,
                        strokeWidth: AppSizes.dashStroke,
                      ),
                    ),
                    Icon(Icons.flight_takeoff, color: colors.coral),
                    const SizedBox(width: AppSpacing.s),
                    Icon(
                      Icons.trip_origin,
                      size: AppSpacing.m,
                      color: colors.inkMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.l),
              Text(
                l10n.noTrips,
                textAlign: TextAlign.center,
                style: AppTextStyles.cityTitle.copyWith(
                  fontSize: 18,
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: AppSpacing.s),
              Text(
                l10n.heroSubtitle,
                textAlign: TextAlign.center,
                style: AppTextStyles.subRegular.copyWith(color: colors.inkSub),
              ),
            ],
          ),
        ),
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
                colors: [colors.bg.withValues(alpha: 0), colors.bg],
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
              child: PrimaryButton(
                onPressed: onPressed,
                icon: CupertinoIcons.plus,
                label: AppLocalizations.of(context).createNewTrip,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 홈 더보기 메뉴. 백업은 '전체 여행 백업' 묶음으로 보여 준다.
class _HomeMenuButton extends StatelessWidget {
  const _HomeMenuButton({required this.onSelected});

  final ValueChanged<_HomeMenuAction> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    return PopupMenuButton<_HomeMenuAction>(
      tooltip: l10n.more,
      icon: Icon(CupertinoIcons.ellipsis, color: colors.ink),
      onSelected: onSelected,
      itemBuilder: (context) => [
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
