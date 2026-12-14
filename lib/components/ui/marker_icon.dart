import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/dashed_line.dart';
import 'package:pj_trip/components/ui/place_category_badge.dart';
import 'package:pj_trip/constant/app_theme.dart';

/// 지도 위 장소 마커: 분류 색 원 안에 흰 분류 아이콘, 오른쪽 위에 방문 순서 번호.
///
/// 번호는 목록의 ①·②와 같은 순번이라 지도와 목록을 이어 준다.
/// 지도 SDK가 비트맵으로 바꿔 그리고 지도는 다크 모드에서도 밝으므로,
/// Theme 없이 라이트 원색 토큰만 쓴다.
///
/// [MarkerIcon.previousDay]는 바로 앞 일차의 마지막 장소다. 또렷하게 그리되
/// 테두리를 남색 점선으로 바꿔 오늘 장소와 구분하고, 번호 대신 "어제" 알약 배지를 쓴다.
class MarkerIcon extends StatelessWidget {
  const MarkerIcon({super.key, required int number, required this.look})
    : badgeLabel = '$number',
      isPreviousDay = false;

  const MarkerIcon.previousDay({
    super.key,
    required String label,
    required this.look,
  }) : badgeLabel = label,
       isPreviousDay = true;

  /// 앞 일차 마커 테두리의 점선. 종이색 테두리 위에 남색 점선을 덧그린다.
  static const double _dashedBorderWidth = 2.5;
  static const double _dashLength = 3.5;
  static const double _dashGap = 2.5;

  /// 비트맵 크기. 원, 번호 배지, 그림자가 잘리지 않을 만큼 여유를 둔다.
  static const double size = 46;

  static const double _diameter = 32;
  static const double _borderWidth = 3;
  static const double _iconSize = 17;

  static const double _badgeDiameter = 19;
  static const double _badgeBorderWidth = 2;
  static const double _badgeFontSize = 10;

  /// "어제" 알약 배지. 비트맵 폭 안에 들어가도록 최대 폭을 둔다(넘치면 글자를 줄인다).
  static const double _pillHeight = 17;
  static const double _pillMaxWidth = 34;
  static const double _pillHorizontalPadding = 5;
  static const double _pillFontSize = 9.5;

  /// 원 오른쪽 위에 번호 배지가 걸치도록 원을 살짝 왼쪽 아래로 둔다.
  static const double _circleInset = (size - _diameter) / 2;
  static const double _badgeOffset = 3;

  /// 좌표에 맞출 점(비트맵 비율). 원은 번호 배지 자리만큼 비껴 있으므로 원의 중심을 가리킨다.
  static const double anchorX =
      (_circleInset - _badgeOffset + _diameter / 2) / size;
  static const double anchorY =
      (_circleInset + _badgeOffset + _diameter / 2) / size;

  /// 오른쪽 위 배지 글자: 방문 순서("3") 또는 "어제".
  final String badgeLabel;

  /// 앞 일차 마커인지. 배지를 동그라미 대신 알약 모양으로 그린다.
  final bool isPreviousDay;
  final PlaceCategoryLook look;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      // 비트맵으로 그릴 때는 위에 Directionality가 없을 수 있어 방향을 직접 정한다.
      child: Stack(
        alignment: Alignment.topLeft,
        textDirection: TextDirection.ltr,
        children: [
          Positioned(
            left: _circleInset - _badgeOffset,
            top: _circleInset + _badgeOffset,
            child: CustomPaint(
              foregroundPainter: isPreviousDay
                  ? const DashedBorderPainter(
                      color: AppPalette.ink,
                      radius: _diameter / 2,
                      strokeWidth: _dashedBorderWidth,
                      dashLength: _dashLength,
                      gapLength: _dashGap,
                    )
                  : null,
              child: Container(
                width: _diameter,
                height: _diameter,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: look.color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppPalette.paper,
                    width: _borderWidth,
                  ),
                  boxShadow: AppShadows.floating,
                ),
                child: Icon(
                  look.icon,
                  size: _iconSize,
                  color: AppPalette.white,
                  textDirection: TextDirection.ltr,
                ),
              ),
            ),
          ),
          Positioned(
            right: isPreviousDay ? 0 : _badgeOffset,
            top: _badgeOffset,
            child: isPreviousDay ? _buildPillBadge() : _buildNumberBadge(),
          ),
        ],
      ),
    );
  }

  /// 방문 순서 번호: 남색 동그라미에 흰 모노 숫자.
  Widget _buildNumberBadge() {
    return Container(
      width: _badgeDiameter,
      height: _badgeDiameter,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppPalette.ink,
        shape: BoxShape.circle,
        border: Border.all(color: AppPalette.paper, width: _badgeBorderWidth),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1),
          child: Text(
            badgeLabel,
            textDirection: TextDirection.ltr,
            style: AppTextStyles.badgeNumber.copyWith(
              fontSize: _badgeFontSize,
              color: AppPalette.white,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }

  /// "어제": 남색 알약에 흰 본문 글자.
  Widget _buildPillBadge() {
    return Container(
      height: _pillHeight,
      constraints: const BoxConstraints(maxWidth: _pillMaxWidth),
      padding: const EdgeInsets.symmetric(horizontal: _pillHorizontalPadding),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppPalette.ink,
        borderRadius: BorderRadius.circular(_pillHeight / 2),
        border: Border.all(color: AppPalette.paper, width: _badgeBorderWidth),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          badgeLabel,
          textDirection: TextDirection.ltr,
          maxLines: 1,
          style: AppTextStyles.micro.copyWith(
            fontSize: _pillFontSize,
            fontWeight: FontWeight.w700,
            height: 1,
            color: AppPalette.white,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}
