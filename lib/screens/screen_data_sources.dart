import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pj_trip/store/pods_photo.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 사진 용량을 MB로 보여 줄 때 쓰는 단위(10진).
const int _bytesPerMegabyte = 1000000;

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
class ScreenDataSources extends ConsumerWidget {
  const ScreenDataSources({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final photoUsage = ref.watch(photoUsageProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.dataSources)),
      body: ListView(
        padding: EdgeInsets.only(
          top: AppSpacing.s,
          bottom: AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (photoUsage != null)
            ListTile(
              title: Text(
                l10n.photoUsage(
                  photoUsage.count,
                  (photoUsage.bytes / _bytesPerMegabyte).round(),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              0,
              AppSpacing.screen,
              AppSpacing.s,
            ),
            child: Text(
              l10n.dataSourcesIntro,
              style: AppTextStyles.subRegular.copyWith(color: colors.inkSub),
            ),
          ),
          _DataSourceCard(
            title: l10n.dataSourceOsmTitle,
            body: l10n.dataSourceOsmBody,
            licenseUri: _osmCopyrightUri,
          ),
          const InsetDivider(),
          _DataSourceCard(
            title: l10n.dataSourceGoogleTitle,
            body: l10n.dataSourceGoogleBody,
            licenseUri: _googleMapsTermsUri,
          ),
          const InsetDivider(),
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
    final colors = AppColors.of(context);

    // 카드 대신 리스트 행: 제목, 설명, 왼쪽 정렬 링크.
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.l,
        AppSpacing.screen,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.headline.copyWith(color: colors.ink),
          ),
          const SizedBox(height: AppSpacing.s),
          Text(
            body,
            style: AppTextStyles.subRegular.copyWith(color: colors.inkSub),
          ),
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () =>
                launchUrl(licenseUri, mode: LaunchMode.externalApplication),
            child: Text(l10n.openLicensePage),
          ),
        ],
      ),
    );
  }
}
