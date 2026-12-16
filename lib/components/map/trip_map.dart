import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:pj_trip/components/map/map_google.dart';
import 'package:pj_trip/components/map/map_kakao.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/domain/map_pin.dart';
import 'package:pj_trip/domain/map_view_model.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/store/map_sdk.dart';

/// 지역에 맞는 지도(한국: 카카오, 그 외: 구글)를 고른다.
/// 두 지도는 같은 입력(카메라·핀·임시 마커)을 받아 같은 모습으로 그린다.
class TripMap extends HookConsumerWidget {
  const TripMap({
    super.key,
    required this.isKorea,
    required this.camera,
    this.pins = const [],
    this.searchedMarker,
    this.onLongPressMap,
    this.onTapMap,
    this.previousDayPin,
    this.onTapPin,
    this.onViewErrorChanged,
    this.unavailablePadding = EdgeInsets.zero,
    this.offlinePins,
    this.unavailableBuilder,
  });

  final bool isKorea;

  /// 처음 위치이자, 값이 바뀔 때마다 지도가 따라 이동하는 카메라.
  final MapCamera camera;

  /// 번호 마커로 그릴 핀(원래 순서). 경로선은 번호가 연속된 핀끼리만 잇는다.
  final List<MapPin> pins;
  final SearchedMarker? searchedMarker;

  /// 지도의 한 지점을 길게 눌렀을 때 (위도, 경도).
  final void Function(double lat, double lng)? onLongPressMap;

  /// 지도의 빈 곳을 탭했을 때 (위도, 경도).
  final void Function(double lat, double lng)? onTapMap;

  /// 바로 앞 일차의 마지막 장소. 점선 테두리 "어제" 마커로 그리고 오늘 첫 핀과 옅은 선으로 잇는다.
  final MapPin? previousDayPin;

  /// 장소 마커(어제 핀 포함)를 눌렀을 때.
  final ValueChanged<MapPin>? onTapPin;
  final ValueChanged<bool>? onViewErrorChanged;

  /// 지도 위에 뜨는 검색창 등이 오류 안내와 재시도 버튼을 가리지 않게 비워 둘 영역.
  final EdgeInsets unavailablePadding;

  /// 검색에서 받은 좌표가 없는, 온전히 사용자 핀으로만 만든 하루의 약도.
  final Widget Function(double height)? offlinePins;
  final Widget Function(VoidCallback? retry)? unavailableBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = mapRetryProvider(isKorea);
    final retry = ref.watch(provider);
    final failedKakaoView = useState(false);
    final isRetrying = useState(false);

    void setViewError(bool failed) {
      if (!context.mounted || failed == failedKakaoView.value) return;
      failedKakaoView.value = failed;
      onViewErrorChanged?.call(failed);
    }

    Future<void> retryMap() async {
      if (isRetrying.value) return;
      if (retry == null) {
        // SDK 준비는 끝났지만 이 지도 뷰를 열지 못했으면 뷰만 다시 만든다.
        setViewError(false);
        return;
      }
      isRetrying.value = true;
      final next = await initializeMapOrRetry(retry);
      if (!context.mounted) return;
      isRetrying.value = false;
      if (next == null) ref.read(provider.notifier).state = null;
    }

    if (retry != null || (isKorea && failedKakaoView.value)) {
      if (unavailableBuilder case final build?) {
        return build(isRetrying.value ? null : retryMap);
      }
      return _UnavailableMap(
        padding: unavailablePadding,
        offlinePins: offlinePins,
        onRetry: isRetrying.value ? null : retryMap,
      );
    }
    if (isKorea) {
      return MapKakaoHook(
        camera: camera,
        pins: pins,
        searchedMarker: searchedMarker,
        onLongPressMap: onLongPressMap,
        onTapMap: onTapMap,
        previousDayPin: previousDayPin,
        onTapPin: onTapPin,
        onMapError: () => setViewError(true),
      );
    }

    return MapGoogleHook(
      camera: camera,
      pins: pins,
      searchedMarker: searchedMarker,
      onLongPressMap: onLongPressMap,
      onTapMap: onTapMap,
      previousDayPin: previousDayPin,
      onTapPin: onTapPin,
    );
  }
}

class _UnavailableMap extends StatelessWidget {
  const _UnavailableMap({
    required this.onRetry,
    required this.padding,
    required this.offlinePins,
  });
  final Widget Function(double height)? offlinePins;

  final VoidCallback? onRetry;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final message = Text(
      l10n.mapUnavailable,
      textAlign: TextAlign.center,
      style: AppTextStyles.subRegular.copyWith(color: colors.inkSub),
    );
    final retry = TextButton.icon(
      onPressed: onRetry,
      icon: onRetry == null
          ? const CupertinoActivityIndicator()
          : const Icon(CupertinoIcons.refresh),
      label: Text(l10n.retry),
    );
    return ColoredBox(
      color: colors.bg,
      child: Padding(
        padding: padding + const EdgeInsets.symmetric(horizontal: AppSpacing.l),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final sketch = offlinePins;
            if (sketch != null &&
                constraints.maxHeight >= 184 &&
                constraints.maxWidth >= 210) {
              final height = (constraints.maxHeight - 94).clamp(90.0, 280.0);
              return Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.pinSketchOffline,
                              style: AppTextStyles.subStrong.copyWith(
                                color: colors.ink,
                              ),
                            ),
                          ),
                          retry,
                        ],
                      ),
                      sketch(height),
                      const SizedBox(height: AppSpacing.s),
                      Text(
                        l10n.pinSketch,
                        style: AppTextStyles.caption.copyWith(
                          color: colors.inkSub,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            final compact =
                constraints.maxHeight < 100 && constraints.maxWidth >= 360;
            return Center(
              child: SingleChildScrollView(
                child: compact
                    ? Row(
                        children: [
                          Flexible(child: message),
                          retry,
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [message, retry],
                      ),
              ),
            );
          },
        ),
      ),
    );
  }
}
