import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/bot_sheet_frame.dart';
import 'package:pj_trip/components/ui/photo/photo_day.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_photo_camera.dart';
import 'package:pj_trip/screens/screen_photo_review.dart';
import 'package:pj_trip/screens/screen_photo_share.dart';
import 'package:pj_trip/screens/screen_photo_viewer.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:pj_trip/utils/safe_log.dart';
import 'package:pj_trip/utils/trip_label.dart';

enum _AddPhotoChoice { camera, pick }

/// [사진 넣기]: 찍기/가져오기를 고르게 하고 그 흐름을 끝까지 진행한다.
Future<void> startAddPhotos(BuildContext context, PhotoDay day) async {
  final choice = await _showAddPhotoSheet(context, day);
  if (!context.mounted || choice == null) return;

  if (choice == _AddPhotoChoice.pick) {
    await importDayPhotos(context, day);
    return;
  }

  final cameraResult = await Navigator.push<PhotoCameraResult>(
    context,
    MaterialPageRoute(builder: (_) => ScreenPhotoCamera(day: day)),
  );
  if (!context.mounted || cameraResult == null) return;
  switch (cameraResult) {
    case PhotoCameraResult.review:
      await openPhotoReview(context, day);
    case PhotoCameraResult.importInstead:
      await importDayPhotos(context, day);
  }
}

Future<_AddPhotoChoice?> _showAddPhotoSheet(
  BuildContext context,
  PhotoDay day,
) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<_AddPhotoChoice>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => BotSheetFrame(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.m),
            child: Text(day.headline(l10n), style: AppTextStyles.headline),
          ),
          ListTile(
            title: Text(l10n.photoCamera),
            leading: const Icon(CupertinoIcons.camera),
            onTap: () => Navigator.pop(sheetContext, _AddPhotoChoice.camera),
          ),
          ListTile(
            title: Text(l10n.photoPick),
            leading: const Icon(CupertinoIcons.photo_on_rectangle),
            onTap: () => Navigator.pop(sheetContext, _AddPhotoChoice.pick),
          ),
        ],
      ),
    ),
  );
}

/// 시스템 피커로 고른 사진을 넣는다. [review]면 선택 목록의 초안으로만 넣는다.
Future<void> importDayPhotos(
  BuildContext context,
  PhotoDay day, {
  bool review = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final container = ProviderScope.containerOf(context, listen: false);
  try {
    final result = await container
        .read(photoRepositoryProvider)
        .pick(day.tripId, review: review);
    invalidatePhotoProviders(container.invalidate);

    final isNothingPicked = result.total == 0;
    final isAllSucceeded = result.succeeded == result.total;
    // 선택 목록에서는 다 들어오면 목록에 바로 보이므로 알리지 않는다.
    if (isNothingPicked || (review && isAllSucceeded)) return;
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      isAllSucceeded
          ? l10n.photoSuccess(result.succeeded, day.tripOrder)
          : l10n.photoPartial(result.total, result.succeeded),
    );
  } catch (error) {
    logErrorSafely('Failed to import photos', error);
    invalidatePhotoProviders(container.invalidate);
    if (!context.mounted) return;
    showAppSnackBar(context, l10n.photoError, isError: true);
  }
}

Future<void> openPhotoReview(BuildContext context, PhotoDay day) {
  return Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (_) => ScreenPhotoReview(day: day)),
  );
}

Future<void> openPhotoShare(
  BuildContext context,
  PhotoDay day,
  List<ModelPhoto> photos,
) {
  return Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => ScreenPhotoShare(day: day, photos: photos),
    ),
  );
}

/// 사진 보기와 일차별 선택 화면에서 같은 JPEG 사본을 사용한다.
/// 공유창을 닫거나 결과를 알 수 없을 때는 선택 화면을 유지한다.
Future<bool> sharePhotoSelection(
  BuildContext context,
  PhotoDay day,
  List<ModelPhoto> selected,
) async {
  if (selected.isEmpty) return false;
  final repository = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(photoRepositoryProvider);
  final files = await repository.filesForShare(day.tripId, selected);
  if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) {
    return false;
  }
  final result = await SharePlus.instance.share(
    ShareParams(
      files: [
        for (final file in files) XFile(file.path, mimeType: 'image/jpeg'),
      ],
      sharePositionOrigin: globalRectOf(context),
    ),
  );
  return result.status == ShareResultStatus.success;
}

Future<void> openPhotoViewer(
  BuildContext context,
  PhotoDay day,
  List<ModelPhoto> photos,
  int initialIndex,
) {
  return Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => ScreenPhotoViewer(
        day: day,
        photos: photos,
        initialIndex: initialIndex,
      ),
    ),
  );
}
