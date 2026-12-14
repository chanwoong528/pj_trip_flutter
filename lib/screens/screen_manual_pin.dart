import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:pj_trip/components/map/trip_map.dart';
import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/map_view_model.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/camera_math.dart';

const int _nameMaxLength = 50;

/// "직접 핀 찍기" 화면. 고른 위치를 `Navigator.pop`으로 [NewPlace]로 돌려준다.
///
/// 검색과 분리된 화면이다. 검색 결과 마커가 없고, 카메라는 여행지 중심에서 시작한다.
/// 역지오코딩이나 주변 장소 맞추기(POI 스냅)를 하지 않는다.
/// 사용자가 탭한 좌표와 빈칸에 직접 쓴 이름만 저장한다.
class ScreenManualPinHook extends HookWidget {
  const ScreenManualPinHook({super.key, required this.travel});

  final ModelTravel travel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final camera = useMemoized(
      () => MapCamera(lat: travel.lat, lng: travel.lng, zoom: cityZoom),
    );
    final pickedPoint = useState<GeoPoint?>(null);
    final nameController = useTextEditingController();

    void onTapMap(double lat, double lng) {
      if (!GeoPoint.isValid(lat, lng)) return;
      pickedPoint.value = GeoPoint(lat, lng);
    }

    void onSave() {
      final point = pickedPoint.value;
      if (point == null) {
        showAppSnackBar(context, l10n.manualPinNeedPoint);
        return;
      }
      Navigator.pop(
        context,
        NewPlace.manualPin(
          lat: point.lat,
          lng: point.lng,
          userLabel: nameController.text,
        ),
      );
    }

    final point = pickedPoint.value;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.manualPin)),
      body: Column(
        children: [
          Expanded(
            child: TripMap(
              isKorea: travel.isInKorea,
              camera: camera,
              searchedMarker: point == null
                  ? null
                  : SearchedMarker(lat: point.lat, lng: point.lng, title: ''),
              onTapMap: onTapMap,
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.ticket,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.sheet),
              ),
              boxShadow: AppShadows.panel,
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.xl,
                  AppSpacing.screen,
                  AppSpacing.m + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.manualPinGuide,
                      style: AppTextStyles.subRegular.copyWith(
                        color: colors.inkSub,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.l),
                    FieldLabel(
                      label: l10n.myLabel,
                      child: TextField(
                        controller: nameController,
                        maxLength: _nameMaxLength,
                        textInputAction: TextInputAction.done,
                        style: AppTextStyles.body.copyWith(color: colors.ink),
                        decoration: InputDecoration(
                          hintText: l10n.manualPinNameHint,
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.l),
                    PrimaryButton(
                      onPressed: onSave,
                      icon: CupertinoIcons.pin_fill,
                      label: l10n.save,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
