import 'package:flutter/material.dart';

import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 지도 밖에 Google Places 결과를 보여 줄 때 붙이는 출처 표기.
class GoogleAttribution extends StatelessWidget {
  const GoogleAttribution({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      AppLocalizations.of(context).poweredByGoogle,
      style: AppTextStyles.micro.copyWith(
        color: AppColors.of(context).inkMuted,
      ),
    );
  }
}
