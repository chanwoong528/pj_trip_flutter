import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/components/ui/photo/photo_day.dart';
import 'package:pj_trip/components/ui/photo/photo_file_image.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/db/photo_repository.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/debug_fake_camera.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:pj_trip/utils/safe_log.dart';
import 'package:pj_trip/utils/serial_task_queue.dart';

/// 셔터: 지름 72 원, ink 채움에 흰 테두리 링.
const double _shutterSize = 72;
const double _shutterRingWidth = 4;
const double _shutterDisabledOpacity = 0.4;

/// 카메라 화면을 닫을 때 다음에 할 일.
enum PhotoCameraResult {
  /// 찍은 사진을 선택 목록에서 고른다.
  review,

  /// 카메라를 쓸 수 없어 사진첩에서 가져온다.
  importInstead,
}

/// 앱 안 카메라. 여러 장을 찍고, 찍을 때마다 초안을 남기고 사진첩에 저장한다.
class ScreenPhotoCamera extends ConsumerStatefulWidget {
  const ScreenPhotoCamera({super.key, required this.day});

  final PhotoDay day;

  @override
  ConsumerState<ScreenPhotoCamera> createState() => _ScreenPhotoCameraState();
}

class _ScreenPhotoCameraState extends ConsumerState<ScreenPhotoCamera>
    with WidgetsBindingObserver {
  CameraController? _controller;

  /// 컨트롤러 열기·해제를 순서대로 한다. 한 번 실패해도 다음 요청은 계속 처리한다.
  final _cameraTasks = SerialTaskQueue(logLabel: 'Camera lifecycle failed');

  /// 진행 중인 takePicture. 끝날 때까지 컨트롤러 해제를 미룬다(실패해도 완료로 본다).
  Future<void> _pendingCapture = Future.value();

  final _shots = <ModelPhotoDraft>[];
  bool _isCameraWanted = true;
  bool _isDenied = false;

  /// 디버그 빌드에서 카메라를 열 수 없을 때(시뮬레이터) 가짜 사진으로 촬영 흐름을 시험한다.
  bool _isFakeCamera = false;
  bool _isBusy = false;

  /// 늦게 끝난 열기 요청이 최신 요청을 덮지 않게 하는 번호.
  int _cameraRequest = 0;

  PhotoRepository get _repository => ref.read(photoRepositoryProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleCamera(isOpen: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scheduleCamera(isOpen: false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? false;
    if (state == AppLifecycleState.inactive && _isCameraWanted) {
      _scheduleCamera(isOpen: false);
      return;
    }
    if (state == AppLifecycleState.resumed &&
        !_isCameraWanted &&
        isCurrentRoute) {
      _scheduleCamera(isOpen: true);
    }
  }

  void _scheduleCamera({required bool isOpen}) {
    final request = ++_cameraRequest;
    _isCameraWanted = isOpen;
    _cameraTasks.add(() => _switchCamera(isOpen: isOpen, request: request));
  }

  Future<void> _switchCamera({
    required bool isOpen,
    required int request,
  }) async {
    // 셔터 처리 중에 inactive가 와도 사진을 잃지 않도록 촬영이 끝난 뒤 해제한다.
    await _pendingCapture;
    final previous = _controller;
    _controller = null;
    if (mounted) setState(() {});
    await previous?.dispose();

    final isStale = request != _cameraRequest;
    if (!mounted || !isOpen || isStale) return;
    try {
      final next = await _repository.platform.camera();
      if (!mounted || request != _cameraRequest) {
        await next.dispose();
        return;
      }
      setState(() {
        _controller = next;
        _isDenied = false;
      });
    } catch (error) {
      logErrorSafely('Failed to open the camera', error);
      if (mounted && request == _cameraRequest) {
        setState(() {
          _isFakeCamera = DebugFakeCamera.isEnabled;
          _isDenied = !_isFakeCamera;
        });
      }
    }
  }

  Future<void> _onShutter() async {
    final canShoot = _controller != null || _isFakeCamera;
    if (_isBusy || !canShoot) return;
    setState(() => _isBusy = true);
    try {
      final isHintAccepted = await _showHintOnce();
      if (!isHintAccepted) return;

      final cachePath = await _capture();
      if (cachePath == null) return;
      final draft = await _repository.stage(
        widget.day.tripId,
        cachePath,
        source: PhotoSource.camera,
      );
      _shots.add(draft);
    } catch (error) {
      logErrorSafely('Failed to take a photo', error);
      if (mounted) {
        showAppSnackBar(
          context,
          AppLocalizations.of(context).photoError,
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        invalidatePhotoProviders(ref.invalidate);
        setState(() => _isBusy = false);
      }
    }
  }

  /// 사진을 찍어 캐시 파일 경로를 돌려준다. 찍을 수 없는 상태면 null.
  Future<String?> _capture() async {
    if (_isFakeCamera) return DebugFakeCamera.capture(_shots.length + 1);

    final camera = _controller;
    if (!mounted || camera == null || !_isCameraWanted) return null;
    final capture = _repository.platform.capture(camera);
    _pendingCapture = capture.then<void>((_) {}, onError: (Object _) {});
    return capture;
  }

  /// 첫 셔터 전에 한 번만 "찍은 사진은 모두 사진첩에 저장해요"를 안내한다.
  Future<bool> _showHintOnce() async {
    if (!await _repository.needsCameraHint) return true;
    if (!mounted) return false;

    final l10n = AppLocalizations.of(context);
    final isAccepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(l10n.photoHint),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.photoDone),
          ),
        ],
      ),
    );
    if (isAccepted != true) return false;
    await _repository.acknowledgeCameraHint();

    // 안내 중 앱이 잠시 비활성화됐다면 카메라를 다시 연다.
    final isAppResumed =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    if (mounted && !_isCameraWanted && isAppResumed) {
      _scheduleCamera(isOpen: true);
      await _cameraTasks.idle;
    }
    return true;
  }

  void _onDone() {
    Navigator.pop(context, _shots.isEmpty ? null : PhotoCameraResult.review);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final camera = _controller;

    return PopScope(
      canPop: !_isBusy,
      child: Scaffold(
        appBar: AppBar(
          leading: CloseButton(
            onPressed: _isBusy ? null : () => Navigator.pop(context),
          ),
          title: Text(l10n.photoCamera),
          actions: [
            TextButton(
              onPressed: _isBusy ? null : _onDone,
              child: Text(
                _shots.isEmpty
                    ? l10n.photoDone
                    : l10n.photoDoneCount(_shots.length),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: _CameraPreviewArea(
                    controller: camera,
                    isDenied: _isDenied,
                    isFakeCamera: _isFakeCamera,
                    onImportInstead: () =>
                        Navigator.pop(context, PhotoCameraResult.importInstead),
                  ),
                ),
              ),
              _ShotThumbnails(day: widget.day, shots: _shots),
              const SizedBox(height: AppSpacing.l),
              _ShutterButton(
                onPressed: _isBusy || (camera == null && !_isFakeCamera)
                    ? null
                    : _onShutter,
              ),
              const SizedBox(height: AppSpacing.l),
            ],
          ),
        ),
      ),
    );
  }
}

class _CameraPreviewArea extends StatelessWidget {
  const _CameraPreviewArea({
    required this.controller,
    required this.isDenied,
    required this.isFakeCamera,
    required this.onImportInstead,
  });

  final CameraController? controller;
  final bool isDenied;
  final bool isFakeCamera;
  final VoidCallback onImportInstead;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final camera = controller;
    if (isDenied) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.photoDenied, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.m),
            WeakButton(label: l10n.photoPick, onPressed: onImportInstead),
          ],
        ),
      );
    }
    if (isFakeCamera) {
      // 디버그 빌드 전용 안내라 번역하지 않는다.
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.screen),
        child: Text('DEBUG · 카메라가 없어 가짜 사진으로 찍어요', textAlign: TextAlign.center),
      );
    }
    if (camera == null) return const CupertinoActivityIndicator();
    return CameraPreview(camera);
  }
}

/// 방금 찍은 사진 줄의 썸네일 크기.
const _shotThumbnailSize = AppSizes.thumbnail;

/// 방금 찍은 사진 줄.
class _ShotThumbnails extends StatelessWidget {
  const _ShotThumbnails({required this.day, required this.shots});

  final PhotoDay day;
  final List<ModelPhotoDraft> shots;

  @override
  Widget build(BuildContext context) {
    if (shots.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);

    return SizedBox(
      height: _shotThumbnailSize,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
        itemCount: shots.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
        itemBuilder: (context, index) => ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.chip),
          child: PhotoFileImage.thumbnail(
            relativePath: shots[index].filePath,
            semanticLabel: l10n.photoLabel(
              day.tripOrder,
              index + 1,
              shots.length,
            ),
            size: _shotThumbnailSize,
          ),
        ),
      ),
    );
  }
}

/// 셔터 버튼. 누를 수 없을 때는 흐리게 보인다.
class _ShutterButton extends StatelessWidget {
  const _ShutterButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isEnabled = onPressed != null;

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: AppLocalizations.of(context).photoCamera,
      onTap: onPressed,
      excludeSemantics: true,
      child: Opacity(
        opacity: isEnabled ? 1 : _shutterDisabledOpacity,
        child: Material(
          color: colors.ink,
          shape: const CircleBorder(
            side: BorderSide(color: AppPalette.white, width: _shutterRingWidth),
          ),
          elevation: 0,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: const SizedBox.square(dimension: _shutterSize),
          ),
        ),
      ),
    );
  }
}
