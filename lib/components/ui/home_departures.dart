import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/ticket_shape.dart';
import 'package:pj_trip/components/ui/app_surfaces.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/constant/constant.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/city_code.dart';

/// 한 줄에 놓는 미니 티켓 수(2열).
const int _ticketsPerRow = 2;
const double _ticketSpacing = AppSpacing.s;
const double _ticketRadius = 12;

/// 미니 티켓 최소 높이(iOS 최소 터치 44보다 넉넉하게).
const double _ticketMinHeight = 64;

/// 오른쪽 떼어 내는 조각(비행기 표시) 폭.
const double _ticketStubWidth = 40;
const double _ticketCodeFontSize = 20;
const double _ticketPlaneSize = 18;

/// 티켓 배경 사진 진하기. 코드·이름 글자가 또렷하게 읽히도록 옅게 깐다.
const double _ticketPhotoOpacity = 0.22;

const String _koreanLanguageCode = 'ko';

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

/// 코랄 막대 + 모노 "DEPARTURES", 아래 명조 제목. "나의 여행" 머리와 같은 문법.
class _DeparturesHeader extends StatelessWidget {
  const _DeparturesHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: TicketCodeLabel(l10n.departuresCode)),
        const SizedBox(height: 2),
        Semantics(
          header: true,
          child: Text(
            l10n.departuresTitle,
            style: AppTextStyles.cityTitle.copyWith(
              fontSize: 20,
              color: colors.ink,
            ),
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
        const totalSpacing = _ticketSpacing * (_ticketsPerRow - 1);
        final ticketWidth =
            (constraints.maxWidth - totalSpacing) / _ticketsPerRow;

        return Wrap(
          spacing: _ticketSpacing,
          runSpacing: _ticketSpacing,
          children: [
            for (final city in cities)
              SizedBox(
                width: ticketWidth,
                child: _DepartureTicket(
                  city: city,
                  onTap: () => onSelectCity(city),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// 미니 탑승권: 왼쪽에 코랄 도시 코드와 이름, 절취선 너머 오른쪽 조각에 비행기.
class _DepartureTicket extends StatelessWidget {
  const _DepartureTicket({required this.city, required this.onTap});

  final RepresentativeCity city;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final isKorean =
        Localizations.localeOf(context).languageCode == _koreanLanguageCode;
    final cityName = isKorean ? city.name : city.englishName;
    final cityCode = cityCodeOf(city.name, englishName: city.englishName);

    return Semantics(
      button: true,
      label: l10n.planTripTo(cityName, needsEuroParticle(cityName).toString()),
      excludeSemantics: true,
      onTap: onTap,
      child: Pressable(
        onTap: onTap,
        scaleOnPress: true,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: colors.ticket,
            image: switch (city.image) {
              final image? => DecorationImage(
                image: AssetImage(image),
                fit: BoxFit.cover,
                opacity: _ticketPhotoOpacity,
              ),
              null => null,
            },
            shadows: AppShadows.ticket,
            shape: const MiniTicketBorder(
              cornerRadius: _ticketRadius,
              stubWidth: _ticketStubWidth,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _ticketMinHeight),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.m,
                      vertical: AppSpacing.s,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          cityCode,
                          maxLines: 1,
                          style: AppTextStyles.monoCode.copyWith(
                            fontSize: _ticketCodeFontSize,
                            fontWeight: FontWeight.w700,
                            color: colors.coral,
                          ),
                        ),
                        Text(
                          cityName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.sub.copyWith(
                            color: colors.inkSub,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  width: _ticketStubWidth,
                  child: RotatedBox(
                    quarterTurns: 1,
                    child: Icon(
                      Icons.flight,
                      size: _ticketPlaneSize,
                      color: colors.ink,
                    ),
                  ),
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
