import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'package:pj_trip/constant/app_theme.dart';

/// 텍스트 크기와 상관없는 티켓 높이(머리 띠·여백·절취선·도장 등).
/// [_ticketTextExtent]와 더하면 텍스트 1배에서 가장 큰 티켓(날짜 있음, 212)이 된다.
const double _ticketFixedExtent = 116;

/// 텍스트 크기에 따라 늘어나는 티켓 높이. 텍스트 배율만큼 키워 카드 칸 높이를 잡는다.
const double _ticketTextExtent = 96;

/// 뒤 카드가 한 장 뒤로 갈 때마다 앞 카드 위로 삐져나오는 높이.
const double _backCardPeek = 14;

/// 뒤 카드가 한 장 뒤로 갈 때마다 줄어드는 배율.
const double _backCardScaleStep = 0.05;

/// 뒤 카드가 한 장 뒤로 갈 때마다 바탕색으로 덮이는 정도.
const double _backCardDimStep = 0.12;

/// 앞 카드 뒤로 보이는 카드 수. 그보다 뒤에 있는 카드는 그리지 않는다.
const int _visibleBackCount = 2;

/// 넘어가는 카드가 위로 끝까지 올라갔을 때 줄어드는 배율.
const double _leavingCardScaleLoss = 0.05;

/// 위로 빠져나가는 카드가 이만큼 올라간 뒤부터 투명해진다.
/// 그 전에는 불투명하게 유지해 뒤 카드와 글자가 겹쳐 비치지 않게 한다.
const double _leavingCardFadeStart = 0.6;

/// 덱 아래 그림자가 잘리지 않게 남기는 높이.
const double _deckShadowSpace = AppSpacing.l;

/// 처음·끝을 넘어 끌 때 손가락 이동이 반영되는 비율(고무줄 저항).
const double _overscrollResistance = 0.3;
// 끝 티켓을 길게 끌어도 화면에서 완전히 사라지지 않도록 한다.
const double _maxOverscroll = 0.35;

/// 이 속도(px/s)보다 빠르게 놓으면 거리와 상관없이 한 장 넘긴다.
const double _flingVelocityThreshold = 500;

/// 놓았을 때 가장 가까운 카드로 돌아가는 스프링. 감쇠비 1이라 넘치지 않고 멈춘다.
final SpringDescription _snapSpring = SpringDescription.withDampingRatio(
  mass: 1,
  stiffness: 300,
  ratio: 1,
);

/// 뒤 카드 띠를 탭하거나 화면 낭독기로 옮길 때 그 카드로 가는 시간.
const Duration _moveToCardDuration = Duration(milliseconds: 320);

/// 텍스트 배율을 반영한 카드 칸 높이. 그래도 큰 티켓은 칸 안에서 비율을 유지한 채 줄인다.
double ticketDeckCardExtent(TextScaler textScaler) =>
    _ticketFixedExtent + textScaler.scale(_ticketTextExtent);

/// 신용카드 묶음처럼 겹쳐 쌓인 티켓 목록.
///
/// 앞 카드만 원래 크기로 보이고 탭·옆으로 밀기를 받는다. 뒤 카드는 위로 조금씩 삐져나오며
/// 작아지고 흐려지며, 삐져나온 띠를 탭하면 그 카드가 앞으로 온다.
/// 덱을 위로 끌면 앞 카드가 위로 빠져나가며 다음 카드가, 아래로 끌면 이전 카드가 앞으로 온다.
/// 놓으면 가장 가까운 카드에 맞춰지고, 앞 카드가 바뀔 때마다 가볍게 진동한다.
/// 티켓이 1장이면 덱 없이 그대로 보여 준다.
class TicketDeck extends StatelessWidget {
  const TicketDeck({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.itemLabelOf,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// 화면 낭독기가 현재·다음·이전 티켓을 알려 줄 때 쓰는 이름.
  final String Function(int index) itemLabelOf;

  /// 앞 티켓은 0, 그 뒤에 완전히 쌓인 티켓은 1이다.
  static double depthOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TicketDepth>()?.depth ?? 0;

  static bool hasCardBehind(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TicketDepth>()?.hasNext ??
      false;

  @override
  Widget build(BuildContext context) {
    if (itemCount == 0) return const SizedBox.shrink();
    if (itemCount == 1) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.s,
          AppSpacing.screen,
          AppSpacing.l,
        ),
        child: itemBuilder(context, 0),
      );
    }
    return _TicketDeckStack(
      itemCount: itemCount,
      itemBuilder: itemBuilder,
      itemLabelOf: itemLabelOf,
    );
  }
}

class _TicketDepth extends InheritedWidget {
  const _TicketDepth({
    required this.depth,
    required this.hasNext,
    required super.child,
  });

  final bool hasNext;

  final double depth;

  @override
  bool updateShouldNotify(_TicketDepth oldWidget) =>
      depth != oldWidget.depth || hasNext != oldWidget.hasNext;
}

class _TicketDeckStack extends StatefulWidget {
  const _TicketDeckStack({
    required this.itemCount,
    required this.itemBuilder,
    required this.itemLabelOf,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final String Function(int index) itemLabelOf;

  @override
  State<_TicketDeckStack> createState() => _TicketDeckStackState();
}

class _TicketDeckStackState extends State<_TicketDeckStack>
    with SingleTickerProviderStateMixin {
  /// 덱의 연속 위치. 정수면 그 카드가 앞에 멈춰 있다.
  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
  )..addListener(onPositionChanged);

  int _frontIndex = 0;
  int _dragStartIndex = 0;
  bool _isDragging = false;

  /// 카드 칸 높이. 드래그 거리를 위치 변화로 바꿀 때 쓴다.
  double _cardExtent = 1;

  int get _lastIndex => widget.itemCount - 1;

  double _boundedPosition(double position) =>
      position.clamp(-_maxOverscroll, _lastIndex + _maxOverscroll);

  @override
  void didUpdateWidget(_TicketDeckStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 티켓이 줄면 마지막 카드로 물러난다.
    if (_position.value > _lastIndex) {
      _position.value = _lastIndex.toDouble();
    }
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void onPositionChanged() {
    final frontIndex = _position.value.round().clamp(0, _lastIndex);
    if (frontIndex == _frontIndex) return;
    HapticFeedback.selectionClick();
    setState(() => _frontIndex = frontIndex);
  }

  void onMoveToCard(int index) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _position.value = index.toDouble();
      return;
    }
    _position.animateTo(
      index.toDouble(),
      duration: _moveToCardDuration,
      curve: Curves.easeOutCubic,
    );
  }

  void onDragStart(DragStartDetails details) {
    _isDragging = true;
    _position.stop();
    _dragStartIndex = _frontIndex;
  }

  void onDragUpdate(DragUpdateDetails details) {
    final position = _position.value;
    final isOverscrolled = position < 0 || position > _lastIndex;
    final resistance = isOverscrolled ? _overscrollResistance : 1.0;
    // 위로 끌면(dy < 0) 다음 카드로 간다.
    final delta = -details.primaryDelta! / _cardExtent * resistance;
    _position.value = _boundedPosition(position + delta);
  }

  void onDragEnd(DragEndDetails details) {
    _isDragging = false;
    final velocity = details.primaryVelocity ?? 0;
    final position = _position.value;
    final target = (() {
      final isFlingUp = velocity < -_flingVelocityThreshold;
      final isFlingDown = velocity > _flingVelocityThreshold;
      // 빠르게 튕기면 드래그 시작 카드에서 한 장만 넘긴다.
      if (isFlingUp) return _dragStartIndex + 1;
      if (isFlingDown) return _dragStartIndex - 1;
      return position.round();
    })().clamp(0, _lastIndex);

    if (MediaQuery.disableAnimationsOf(context)) {
      _position.value = target.toDouble();
      return;
    }
    _position.animateWith(
      SpringSimulation(
        _snapSpring,
        position,
        target.toDouble(),
        -velocity / _cardExtent,
      ),
    );
  }

  String positionText(int index) => '${index + 1} / ${widget.itemCount}';

  String semanticsValueOf(int index) =>
      '${widget.itemLabelOf(index)}, ${positionText(index)}';

  @override
  Widget build(BuildContext context) {
    _cardExtent = ticketDeckCardExtent(MediaQuery.textScalerOf(context));
    final peekArea = _backCardPeek * _visibleBackCount;
    final deckHeight = peekArea + _cardExtent + _deckShadowSpace;
    final frontIndex = _frontIndex.clamp(0, _lastIndex);
    final hasNext = frontIndex < _lastIndex;
    final hasPrevious = frontIndex > 0;
    final dimColor = AppColors.of(context).bg;

    final deck = AnimatedBuilder(
      animation: _position,
      builder: (context, _) {
        final position = _boundedPosition(_position.value);
        // 전체 여행을 매 프레임 순회하지 않고, 걸쳐 보이는 카드 범위만 뒤에서부터 그린다.
        final first = position.floor().clamp(0, _lastIndex);
        final last = (position.ceil() + _visibleBackCount).clamp(0, _lastIndex);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (var index = last; index >= first; index--)
              _DeckCard(
                // 뒤로 간 티켓의 공유·삭제 버튼이 다음 티켓 밑에 남지 않게 한다.
                key: ValueKey((index, index == frontIndex)),
                pose: _DeckCardPose.of(
                  index - position,
                  cardExtent: _cardExtent,
                ),
                top: peekArea,
                height: _cardExtent,
                isFront: index == frontIndex,
                dimColor: dimColor,
                onSelect: () => onMoveToCard(index),
                child: _TicketDepth(
                  depth: (index - position).clamp(0.0, 1.0),
                  hasNext: index < _lastIndex,
                  child: widget.itemBuilder(context, index),
                ),
              ),
          ],
        );
      },
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Column(
        children: [
          // 화면 낭독기에는 조절 가능한 목록: 위아래로 쓸어 이전·다음 티켓으로 옮긴다.
          Semantics(
            container: true,
            // 앞 카드는 따로 읽히는 버튼으로 남긴다.
            explicitChildNodes: true,
            value: semanticsValueOf(frontIndex),
            increasedValue: hasNext ? semanticsValueOf(frontIndex + 1) : null,
            decreasedValue: hasPrevious
                ? semanticsValueOf(frontIndex - 1)
                : null,
            onIncrease: hasNext ? () => onMoveToCard(frontIndex + 1) : null,
            onDecrease: hasPrevious ? () => onMoveToCard(frontIndex - 1) : null,
            // 세로 끌기만 덱이 받고, 옆으로 밀기는 앞 카드(공유·삭제)로 간다.
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // 화면 낭독기는 위 조절 동작으로 옮기므로 스크롤 동작은 내보내지 않는다.
              excludeFromSemantics: true,
              onVerticalDragStart: onDragStart,
              onVerticalDragUpdate: onDragUpdate,
              onVerticalDragEnd: onDragEnd,
              onVerticalDragCancel: () {
                if (!_isDragging) return;
                _isDragging = false;
                onMoveToCard(frontIndex);
              },
              // 위로 빠져나가는 카드가 덱 위 제목을 덮지 않게 위쪽만 자른다.
              child: ClipRect(
                clipper: const _TopEdgeClipper(),
                child: SizedBox(height: deckHeight, child: deck),
              ),
            ),
          ),
          ExcludeSemantics(
            child: Text(
              positionText(frontIndex),
              style: AppTextStyles.monoChip.copyWith(
                color: AppColors.of(context).inkMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 덱 안 카드 하나의 모양. [relative]는 카드 index - 덱 위치.
/// 0이면 앞, 양수면 그만큼 뒤, -1과 0 사이면 위로 빠져나가는 중이다.
class _DeckCardPose {
  const _DeckCardPose({
    required this.offsetY,
    required this.scale,
    required this.opacity,
    required this.dim,
  });

  final double offsetY;
  final double scale;
  final double opacity;

  /// 바탕색으로 덮는 정도(0~1).
  final double dim;

  static _DeckCardPose of(double relative, {required double cardExtent}) {
    if (relative < 0) {
      // 손가락을 따라 카드 높이만큼 위로 올라가며 사라진다.
      final leaveProgress = -relative;
      return _DeckCardPose(
        offsetY: -cardExtent * leaveProgress,
        scale: 1 - _leavingCardScaleLoss * leaveProgress,
        opacity:
            1 -
            ((leaveProgress - _leavingCardFadeStart) /
                    (1 - _leavingCardFadeStart))
                .clamp(0.0, 1.0),
        dim: 0,
      );
    }
    // 보이는 뒤 카드 수를 넘으면 맨 뒤 자리에서 서서히 나타나거나 사라진다.
    final depth = relative.clamp(0.0, _visibleBackCount.toDouble());
    final fadeBeyondDeck = (relative - _visibleBackCount).clamp(0.0, 1.0);
    return _DeckCardPose(
      offsetY: -_backCardPeek * depth,
      scale: 1 - _backCardScaleStep * depth,
      opacity: 1 - fadeBeyondDeck,
      dim: _backCardDimStep * depth,
    );
  }
}

/// 덱의 카드 한 장. 카드를 칸 위쪽에 두고, 칸보다 크면 비율을 유지해 줄인다.
/// 앞이 아닌 카드는 안쪽 탭·밀기를 막고, 탭하면 그 카드를 앞으로 옮긴다.
class _DeckCard extends StatelessWidget {
  const _DeckCard({
    super.key,
    required this.pose,
    required this.top,
    required this.height,
    required this.isFront,
    required this.dimColor,
    required this.onSelect,
    required this.child,
  });

  final _DeckCardPose pose;
  final double top;
  final double height;
  final bool isFront;
  final Color dimColor;
  final VoidCallback onSelect;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top + pose.offsetY,
      left: 0,
      right: 0,
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final ticketWidth = constraints.maxWidth - AppSpacing.screen * 2;
          return Opacity(
            opacity: pose.opacity,
            child: Transform.scale(
              scale: pose.scale,
              alignment: Alignment.topCenter,
              child: ColorFiltered(
                // 카드가 그려진 곳에만 바탕색을 얹어 뒤로 물러난 느낌을 준다.
                colorFilter: ColorFilter.mode(
                  dimColor.withValues(alpha: pose.dim),
                  BlendMode.srcATop,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: ticketWidth,
                    child: ExcludeSemantics(
                      excluding: !isFront,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: isFront ? null : onSelect,
                        child: AbsorbPointer(absorbing: !isFront, child: child),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 위쪽 가장자리만 자르고 옆·아래 그림자는 남긴다.
class _TopEdgeClipper extends CustomClipper<Rect> {
  const _TopEdgeClipper();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-size.width, 0, size.width * 2, size.height * 2);

  @override
  bool shouldReclip(_TopEdgeClipper oldClipper) => false;
}
