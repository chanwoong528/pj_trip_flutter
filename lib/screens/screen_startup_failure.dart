import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 앱 시작(로컬 DB 열기)에 실패했을 때 보여 주는 화면.
///
/// 앱 본체([MaterialApp])가 아직 없으므로 테마·번역을 직접 갖춘다.
/// [onRetry]는 시작을 처음부터 다시 실행한다. 성공하면 이 화면은 홈으로 바뀌고,
/// 실패하면 버튼이 다시 눌리는 상태로 돌아온다.
class ScreenStartupFailure extends StatelessWidget {
  const ScreenStartupFailure({super.key, required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: _StartupFailureBody(onRetry: onRetry),
    );
  }
}

class _StartupFailureBody extends StatefulWidget {
  const _StartupFailureBody({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  State<_StartupFailureBody> createState() => _StartupFailureBodyState();
}

class _StartupFailureBodyState extends State<_StartupFailureBody> {
  static const double _maxCardWidth = 420;

  bool _isRetrying = false;

  Future<void> onRetryPressed() async {
    setState(() => _isRetrying = true);
    try {
      await widget.onRetry();
    } finally {
      if (mounted) setState(() => _isRetrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxCardWidth),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.ticket,
                  borderRadius: BorderRadius.circular(AppRadius.ticket),
                  border: Border.all(color: colors.line),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: TicketCodeLabel(l10n.startupFailedCode),
                      ),
                      const SizedBox(height: AppSpacing.l),
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.startupFailedTitle,
                          style: AppTextStyles.headline.copyWith(
                            color: colors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s),
                      Text(
                        l10n.startupFailedBody,
                        style: AppTextStyles.subRegular.copyWith(
                          color: colors.inkSub,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      PrimaryButton(
                        label: l10n.startupRetry,
                        icon: Icons.refresh_rounded,
                        isLoading: _isRetrying,
                        onPressed: onRetryPressed,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
