import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/departure_landscape.dart';
import 'package:pj_trip/components/ui/ticket_shape.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/constant/constant.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/city_code.dart';

const double _ticketSpacing = AppSpacing.m;
const double _ticketRadius = 10;

/// 미니 티켓 최소 높이(iOS 최소 터치 44보다 넉넉하게).
const double _ticketMinHeight = 66;

/// 홈 하단 "DEPARTURES": 도시별 미니 탑승권 2열 격자.
/// 위 여행 티켓과 같은 종이·절취선(구멍 뚫림)으로 만들고, 누르면 그 도시로 새 여행을 만든다.
/// 위 탑승권 카드가 주인공이 되도록 가볍게 둔다.
class HomeDepartures extends StatelessWidget {
  const HomeDepartures({
    super.key,
    required this.onSelectCity,
    this.cities = representativeCities,
  });

  final ValueChanged<RepresentativeCity> onSelectCity;
  final List<RepresentativeCity> cities;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xxl,
        AppSpacing.screen,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _DeparturesHeader(),
          const SizedBox(height: AppSpacing.m),
          _DepartureChips(cities: cities, onSelectCity: onSelectCity),
        ],
      ),
    );
  }
}

class _DeparturesHeader extends StatelessWidget {
  const _DeparturesHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.m,
      runSpacing: AppSpacing.xs,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.departuresTitle,
            style: AppTextStyles.title.copyWith(color: colors.ink),
          ),
        ),
        ExcludeSemantics(
          child: Text(
            l10n.departuresCode,
            style: AppTextStyles.monoLabel.copyWith(color: colors.inkMuted),
          ),
        ),
      ],
    );
  }
}

class _DepartureChips extends StatelessWidget {
  const _DepartureChips({required this.cities, required this.onSelectCity});

  final List<RepresentativeCity> cities;
  final ValueChanged<RepresentativeCity> onSelectCity;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 도시명, 여백과 풍경이 한 칸에 들어가지 않는 큰 글자 설정은 한 열로 맞춘다.
        final halfWidth = (constraints.maxWidth - _ticketSpacing) / 2;
        final minWidth = MediaQuery.textScalerOf(context).scale(110);
        final ticketWidth = halfWidth < minWidth
            ? constraints.maxWidth
            : halfWidth;
        final stubWidth = (ticketWidth * 0.40).clamp(48.0, 100.0);

        return Wrap(
          spacing: _ticketSpacing,
          runSpacing: _ticketSpacing,
          children: [
            for (final city in cities)
              SizedBox(
                width: ticketWidth,
                child: _DepartureTicket(
                  city: city,
                  stubWidth: stubWidth,
                  onTap: () => onSelectCity(city),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// 도시 이름과 코드는 종이에, 사진과 삽화는 절취선 너머에 인쇄한다.
class _DepartureTicket extends StatelessWidget {
  const _DepartureTicket({
    required this.city,
    required this.stubWidth,
    required this.onTap,
  });

  final RepresentativeCity city;
  final double stubWidth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final cityName = city.nameFor(Localizations.localeOf(context).languageCode);
    final code = cityCodeOf(city.name, englishName: city.englishName);
    final paper = MiniTicketBorder(
      cornerRadius: _ticketRadius,
      stubWidth: stubWidth,
      side: BorderSide(color: colors.line),
    );
    return Semantics(
      button: true,
      label: l10n.planTripTo(cityName, needsEuroParticle(cityName).toString()),
      excludeSemantics: true,
      onTap: onTap,
      child: Pressable(
        onTap: onTap,
        scaleOnPress: true,
        child: DecoratedBox(
          decoration: ShapeDecoration(color: colors.ticket, shape: paper),
          child: ClipPath.shape(
            shape: paper,
            child: Stack(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: _ticketMinHeight,
                    minWidth: double.infinity,
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.m,
                      AppSpacing.s,
                      stubWidth + AppSpacing.s,
                      AppSpacing.s,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            cityName,
                            maxLines: 1,
                            style: AppTextStyles.rowTitle.copyWith(
                              color: colors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            code,
                            maxLines: 1,
                            style: AppTextStyles.monoChip.copyWith(
                              color: colors.inkMuted,
                              letterSpacing: 1.25,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  bottom: 0,
                  right: 0,
                  width: stubWidth,
                  child: switch (city.image) {
                    final asset? => Image.asset(
                      asset,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                    null => CustomPaint(painter: DepartureLandscape(code)),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const int _hangulSyllableStart = 0xAC00;
const int _hangulSyllableEnd = 0xD7A3;
const int _finalConsonantCount = 28;
const int _noFinalConsonant = 0;
const int _finalRieul = 8;

/// 한글 [word] 뒤에 '으로'를 붙여야 하면 true(받침이 있고 ㄹ이 아닐 때).
/// 한글로 끝나지 않으면 false('로').
bool needsEuroParticle(String word) {
  if (word.isEmpty) return false;
  final lastCodePoint = word.runes.last;
  final isHangulSyllable =
      lastCodePoint >= _hangulSyllableStart &&
      lastCodePoint <= _hangulSyllableEnd;
  if (!isHangulSyllable) return false;

  final finalConsonant =
      (lastCodePoint - _hangulSyllableStart) % _finalConsonantCount;
  return finalConsonant != _noFinalConsonant && finalConsonant != _finalRieul;
}
