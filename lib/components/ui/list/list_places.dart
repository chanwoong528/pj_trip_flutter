import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/app_buttons.dart';
import 'package:pj_trip/components/ui/dashed_line.dart';
import 'package:pj_trip/components/ui/place_category_badge.dart';

import 'package:pj_trip/components/ui/place_status_chip.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

/// 한 일차의 장소 목록. 드래그로 순서를 바꾸고, 탭하면 상세를 연다.
///
/// 저장값(이름·시각·메모·순서)으로 바로 그리고, 다시 찾은 상호·주소가 오면 채운다.
/// 삭제는 목록에서 하지 않는다(장소 상세 메뉴에서 확인을 받고 지운다).
/// 빈 일차에서는 안내와 [장소 검색] 하나를 보여 준다.
/// 목록 끝에는 늘 "지도에서 직접 찍기" 글자 버튼을 두고, 그 아래에 [footer](일차 사진 섹션)를 둔다.
class ListPlaces extends StatelessWidget {
  const ListPlaces({
    super.key,
    required this.places,
    required this.onTapPlace,
    required this.onReorder,
    required this.onSearchPlace,
    this.footer,
    this.scrollController,
    required this.onManualPin,
  });

  /// 목록 끝(직접 핀 링크 아래)에 붙는 영역.
  final Widget? footer;

  /// 목록 끝으로 스크롤해야 할 때(사진 섹션으로 이동) 쓴다.
  final ScrollController? scrollController;
  final List<PlaceView> places;
  final ValueChanged<PlaceView> onTapPlace;
  final VoidCallback onSearchPlace;
  final VoidCallback onManualPin;

  /// (이전 위치, 새 위치). 새 위치는 항목을 뺀 뒤의 인덱스다.
  final void Function(int oldIndex, int newIndex) onReorder;

  @override
  Widget build(BuildContext context) {
    final listEnd = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ManualPinLink(onPressed: onManualPin),
        ?footer,
      ],
    );

    if (places.isEmpty) {
      // padding을 비워 두면 ListView가 상태바 높이를 위 여백으로 넣어 사진 줄이 밀려난다.
      return ListView(
        controller: scrollController,
        padding: const EdgeInsets.only(bottom: AppSpacing.s),
        children: [
          _EmptyDay(onSearchPlace: onSearchPlace),
          listEnd,
        ],
      );
    }

    final colors = AppColors.of(context);

    return ReorderableListView.builder(
      scrollController: scrollController,
      padding: const EdgeInsets.only(bottom: AppSpacing.s),
      buildDefaultDragHandles: false,
      footer: listEnd,
      itemCount: places.length,
      onReorderItem: (oldIndex, newIndex) {
        if (newIndex == oldIndex) return;
        onReorder(oldIndex, newIndex);
      },
      proxyDecorator: (child, index, animation) {
        // 끌고 있는 행만 살짝 떠 보이게 한다.
        return DecoratedBox(
          decoration: BoxDecoration(
            color: colors.ticket,
            borderRadius: BorderRadius.circular(AppRadius.control),
            boxShadow: AppShadows.floating,
          ),
          child: Material(type: MaterialType.transparency, child: child),
        );
      },
      itemBuilder: (context, index) {
        final place = places[index];
        return _PlaceTile(
          key: ValueKey(place.place.id),
          index: index,
          view: place,
          showsConnector: index < places.length - 1,
          onTap: () => onTapPlace(place),
        );
      },
    );
  }
}

/// 일정 타임라인 한 행: 왼쪽 40 열에 분류 배지·방문 시각(있을 때만)과 아래로 이어지는 점선,
/// 오른쪽에 원문자 번호 + 제목과 부제, 끝에 순서 손잡이.
class _PlaceTile extends StatelessWidget {
  const _PlaceTile({
    super.key,
    required this.index,
    required this.view,
    required this.showsConnector,
    required this.onTap,
  });

  final int index;
  final PlaceView view;

  /// 다음 행으로 이어지는 세로 점선(마지막 행은 없음).
  final bool showsConnector;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    final place = view.place;
    final title = view.displayTitle(l10n.placeLabel);
    final memoText = place.memo.isEmpty ? null : '${l10n.memo} · ${place.memo}';
    final visitTime = place.visitTime;
    // 읽어 주기: "먹거리, 10시 30분, 해운대암소갈비집". 시각이 없으면 시각을 뺀다.
    final rowLabel = [
      placeViewCategoryLabel(view, l10n),
      if (visitTime != null) _spokenVisitTime(visitTime, l10n),
      if (place.timeLocked) l10n.mapTimeLocked,
      title,
    ].join(', ');

    // 메모가 있으면 그것을, 없으면 실시간 주소를 보조 줄에 보여준다.
    // 위치를 다시 연결해야 하면 그 안내가 먼저다.
    final subtitle = (() {
      if (view.status == PlaceStatus.unlinked) {
        return [l10n.relinkNeeded, ?memoText].join(' · ');
      }
      return memoText ?? view.liveAddress ?? '';
    })();

    return Pressable(
      onTap: onTap,
      child: Semantics(
        container: true,
        button: true,
        label: rowLabel,
        child: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.screen),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExcludeSemantics(
                  child: _TimeColumn(
                    categoryLook: placeViewCategoryLook(view),
                    time: visitTime,
                    showsConnector: showsConnector,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.s,
                          runSpacing: AppSpacing.xs,
                          children: [
                            ExcludeSemantics(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (place.timeLocked) ...[
                                    Icon(
                                      CupertinoIcons.lock_fill,
                                      size: 15,
                                      color: colors.inkSub,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                  ],
                                  Text(
                                    circledNumber(index + 1),
                                    style: AppTextStyles.rowTitle.copyWith(
                                      color: colors.coralText,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Flexible(
                                    child: Text(
                                      title,
                                      style: AppTextStyles.rowTitle.copyWith(
                                        color: colors.ink,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (view.status != PlaceStatus.loading &&
                                view.status != PlaceStatus.ready)
                              PlaceStatusChip(status: view.status),
                          ],
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: AppTextStyles.micro.copyWith(
                              fontWeight: FontWeight.w400,
                              color: colors.inkMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Semantics(
                  container: true,
                  label: l10n.reorderHandle(title),
                  child: ReorderableDragStartListener(
                    index: index,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screen,
                      ),
                      child: Icon(
                        CupertinoIcons.line_horizontal_3,
                        size: 20,
                        color: colors.inkMuted,
                      ),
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

/// "10:30" → "10시 30분", "10:00" → "10시". 형식이 다르면 그대로.
String _spokenVisitTime(String visitTime, AppLocalizations l10n) {
  final parts = visitTime.split(':');
  if (parts.length != 2) return visitTime;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return visitTime;
  if (minute == 0) return l10n.visitTimeSpokenHour('$hour');
  return l10n.visitTimeSpoken('$hour', parts[1]);
}

/// 원문자 번호가 있는 범위(①~⑳).
const int _circledNumberMax = 20;
const int _circledOneCodePoint = 0x2460;

/// 1 → "①". 20을 넘으면 "(21)". 목록 행과 지도 빠른 동작 시트가 같이 쓴다.
String circledNumber(int number) {
  if (number < 1 || number > _circledNumberMax) return '($number)';
  return String.fromCharCode(_circledOneCodePoint + number - 1);
}

/// 왼쪽 열: 분류 배지, 방문 시각(모노 12, 있을 때만), 다음 행으로 이어지는 세로 점선.
class _TimeColumn extends StatelessWidget {
  const _TimeColumn({
    required this.categoryLook,
    required this.time,
    required this.showsConnector,
  });

  /// 시각이 들어가 열이 길어져도 다음 행으로 이어지는 점선이 보이도록 남기는 최소 길이.
  static const double _minConnectorHeight = 12;

  final PlaceCategoryLook categoryLook;

  /// "HH:mm". 없으면 아무것도 쓰지 않는다.
  final String? time;
  final bool showsConnector;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return SizedBox(
      width: MediaQuery.textScalerOf(context)
          .scale(AppSizes.timelineColumn)
          .clamp(AppSizes.timelineColumn, AppSizes.timelineColumn * 2),
      child: Column(
        children: [
          const SizedBox(height: 8),
          PlaceCategoryBadge(look: categoryLook),
          if (time != null) ...[
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                time!,
                softWrap: false,
                style: AppTextStyles.monoTime.copyWith(color: colors.ink),
              ),
            ),
          ],
          if (showsConnector)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: _minConnectorHeight,
                  ),
                  child: CustomPaint(
                    size: const Size(AppSizes.dashStroke, double.infinity),
                    painter: DashedLinePainter(
                      color: colors.lineStrong,
                      strokeWidth: AppSizes.dashStroke,
                      dashLength: 4,
                      gapLength: 4,
                      axis: Axis.vertical,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 빈 일차 안내와 첫 장소를 담는 [장소 검색]. 직접 핀은 목록 끝 링크가 맡는다.
class _EmptyDay extends StatelessWidget {
  const _EmptyDay({required this.onSearchPlace});

  final VoidCallback onSearchPlace;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.m,
        AppSpacing.screen,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.emptyDayTitle,
            style: AppTextStyles.body.copyWith(color: colors.inkSub),
          ),
          const SizedBox(height: AppSpacing.s),
          WeakButton(
            isSmall: true,
            onPressed: onSearchPlace,
            icon: CupertinoIcons.search,
            label: l10n.searchPlace,
          ),
        ],
      ),
    );
  }
}

/// 접힌 지도 패널에서 빈 일차에 보이는 한 줄 안내와 [장소 검색].
/// 새 여행을 만든 직후에도 패널을 펼치지 않고 첫 장소를 담을 수 있게 한다.
class CollapsedEmptyDayPrompt extends StatelessWidget {
  const CollapsedEmptyDayPrompt({super.key, required this.onSearchPlace});

  final VoidCallback onSearchPlace;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xs,
        AppSpacing.screen,
        AppSpacing.s,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.firstPlaceHint,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.body.copyWith(color: colors.inkSub),
            ),
          ),
          const SizedBox(width: AppSpacing.s),
          WeakButton(
            isSmall: true,
            onPressed: onSearchPlace,
            icon: CupertinoIcons.search,
            label: l10n.searchPlace,
          ),
        ],
      ),
    );
  }
}

/// 목록 끝 "지도에서 직접 찍기" 글자 버튼. 장소가 있는 날에도 직접 핀을 찾을 수 있게 한다.
class _ManualPinLink extends StatelessWidget {
  const _ManualPinLink({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    // 글자 버튼 안쪽 여백만큼 덜어 내 글자가 화면 여백(20)에 맞게 한다.
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.screen - AppSpacing.m,
        top: AppSpacing.xs,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: onPressed,
          icon: const Icon(CupertinoIcons.pin),
          label: Text(AppLocalizations.of(context).pickOnMap),
        ),
      ),
    );
  }
}
