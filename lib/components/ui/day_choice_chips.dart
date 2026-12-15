import 'package:flutter/material.dart';

import 'package:pj_trip/components/ui/pill_chip.dart';
import 'package:pj_trip/constant/app_theme.dart';

import 'package:pj_trip/db/model/model_trip.dart';

/// 장소를 담을 일차를 고르는 칩 줄. 일차가 많으면 가로로 스크롤한다.
/// 오늘 일차로 열거나 다른 화면에서 일차를 바꿔도 선택된 칩을 보이게 한다.
class DayChoiceChips extends StatefulWidget {
  const DayChoiceChips({
    super.key,
    required this.trips,
    required this.selectedTripId,
    required this.tripLabelOf,
    required this.onSelected,
    this.chipLabelOf,
    this.padding = EdgeInsets.zero,
  });

  final List<ModelTrip> trips;
  final int selectedTripId;
  final String Function(ModelTrip trip) tripLabelOf;
  final ValueChanged<int> onSelected;

  /// 칩에 보이는 글자("DAY 01 · 3.14"). 있으면 [tripLabelOf]는 읽어 줄 글자로만 쓴다.
  /// 지도 일차 칩과 같은 모노 표기를 쓰려면 넘긴다.
  final String Function(ModelTrip trip)? chipLabelOf;

  /// 스크롤 영역 안쪽 여백. 화면 끝까지 스크롤되게 하려면 좌우 여백을 여기에 준다.
  final EdgeInsetsGeometry padding;

  @override
  State<DayChoiceChips> createState() => _DayChoiceChipsState();
}

class _DayChoiceChipsState extends State<DayChoiceChips> {
  final _chipKeys = <int, GlobalKey>{};
  (double, double)? _dimensions;

  @override
  void didUpdateWidget(DayChoiceChips oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedTripId != widget.selectedTripId) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _revealSelectedChip(),
      );
    }
  }

  void _revealSelectedChip() {
    if (!mounted) return;
    final chipContext = _chipKeys[widget.selectedTripId]?.currentContext;
    if (chipContext == null) return;
    final chip = chipContext.findRenderObject();
    if (chip == null) return;
    // 바깥 시트의 세로 스크롤을 움직이지 않고 칩 줄의 양쪽 경계만 보정한다.
    final position = Scrollable.of(chipContext).position;
    position.ensureVisible(
      chip,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
    position.ensureVisible(
      chip,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    );
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) {
        // 처음 열거나 화면 회전·글자 확대 등으로 폭이 바뀔 때만 보정한다.
        // 사용자가 다른 일차를 찾으려고 직접 스크롤할 때는 끌어 오지 않는다.
        final metrics = notification.metrics;
        final size = (metrics.viewportDimension, metrics.maxScrollExtent);
        if (_dimensions != size) {
          _dimensions = size;
          _revealSelectedChip();
        }
        return false;
      },
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: widget.padding,
        child: Row(
          children: [
            for (final trip in widget.trips)
              Padding(
                key: _chipKeys.putIfAbsent(trip.id, GlobalKey.new),
                padding: const EdgeInsets.only(right: AppSpacing.s),
                child: PillChip(
                  label:
                      widget.chipLabelOf?.call(trip) ??
                      widget.tripLabelOf(trip),
                  semanticsLabel: widget.chipLabelOf == null
                      ? null
                      : widget.tripLabelOf(trip),
                  isSelected: trip.id == widget.selectedTripId,
                  onSelected: () => widget.onSelected(trip.id),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
