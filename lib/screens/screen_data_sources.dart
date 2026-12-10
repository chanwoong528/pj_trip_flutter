import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:pj_trip/l10n/gen/app_localizations.dart';

final Uri _osmCopyrightUri = Uri.https('www.openstreetmap.org', '/copyright');
final Uri _googleMapsTermsUri = Uri.https(
  'maps.google.com',
  '/help/terms_maps/',
);
final Uri _kakaoMapTermsUri = Uri.https(
  'developers.kakao.com',
  '/terms/ko/site-policies',
);

/// 지도·장소 데이터 출처와 라이선스 표기.
class ScreenDataSources extends StatelessWidget {
  const ScreenDataSources({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.dataSources)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.dataSourcesIntro, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          _DataSourceCard(
            title: l10n.dataSourceOsmTitle,
            body: l10n.dataSourceOsmBody,
            licenseUri: _osmCopyrightUri,
          ),
          _DataSourceCard(
            title: l10n.dataSourceGoogleTitle,
            body: l10n.dataSourceGoogleBody,
            licenseUri: _googleMapsTermsUri,
          ),
          _DataSourceCard(
            title: l10n.dataSourceKakaoTitle,
            body: l10n.dataSourceKakaoBody,
            licenseUri: _kakaoMapTermsUri,
          ),
        ],
      ),
    );
  }
}

class _DataSourceCard extends StatelessWidget {
  const _DataSourceCard({
    required this.title,
    required this.body,
    required this.licenseUri,
  });

  final String title;
  final String body;
  final Uri licenseUri;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(body, style: theme.textTheme.bodyMedium),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () =>
                    launchUrl(licenseUri, mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.open_in_new, size: 18),
                label: Text(l10n.openLicensePage),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
