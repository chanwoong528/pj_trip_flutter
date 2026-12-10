import 'package:flutter/material.dart';

import 'package:pj_trip/db/model/model_trip.dart';

/// 장소를 담을 일차를 고르는 칩 줄. 일차가 많으면 가로로 스크롤한다.
/// 처음 그릴 때 선택된 칩이 화면 밖에 있으면 보이는 곳까지 스크롤한다.
class DayChoiceChips extends StatefulWidget {
  const DayChoiceChips({
    super.key,
    required this.trips,
    required this.selectedTripId,
    required this.tripLabelOf,
    required this.onSelected,
  });

  final List<ModelTrip> trips;
  final int selectedTripId;
  final String Function(ModelTrip trip) tripLabelOf;
  final ValueChanged<int> onSelected;

  @override
  State<DayChoiceChips> createState() => _DayChoiceChipsState();
}

class _DayChoiceChipsState extends State<DayChoiceChips> {
  // 처음 선택된 칩에만 붙인다(선택이 바뀌어도 키가 옮겨 다니지 않게).
  final _initialChipKey = GlobalKey();
  late final int _initialTripId = widget.selectedTripId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelectedChip());
  }

  void _revealSelectedChip() {
    final chipContext = _initialChipKey.currentContext;
    if (!mounted || chipContext == null) return;
    // 이미 보이면 움직이지 않고, 오른쪽 밖에 있으면 오른쪽 끝에 맞춘다.
    Scrollable.ensureVisible(
      chipContext,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final trip in widget.trips)
            Padding(
              key: trip.id == _initialTripId ? _initialChipKey : null,
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(widget.tripLabelOf(trip)),
                selected: trip.id == widget.selectedTripId,
                onSelected: (_) => widget.onSelected(trip.id),
              ),
            ),
        ],
      ),
    );
  }
}
