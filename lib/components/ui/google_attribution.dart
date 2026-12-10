import 'package:flutter/material.dart';

import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 지도 밖에 Google Places 결과를 보여 줄 때 붙이는 출처 표기.
class GoogleAttribution extends StatelessWidget {
  const GoogleAttribution({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Text(
      AppLocalizations.of(context).poweredByGoogle,
      style: theme.textTheme.labelSmall?.copyWith(color: theme.hintColor),
    );
  }
}
