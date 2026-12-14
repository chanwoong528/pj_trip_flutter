import 'package:flutter/material.dart';

import 'package:pj_trip/l10n/gen/app_localizations.dart';

const Duration _scrollToEndDuration = Duration(milliseconds: 300);

/// 긴 목록은 아래 행이 아직 만들어지지 않아 끝 위치가 추정값이다.
/// 끝에 닿을 때까지 이만큼 다시 시도한다.
const int _scrollToEndMaxAttempts = 5;

/// 끝 위치와 이만큼 가까우면 닿은 것으로 본다.
const double _scrollEndTolerance = 1;

/// 목록을 맨 끝(일차 사진 섹션)까지 스크롤한다.
///
/// 재정렬 목록의 footer는 아직 만들어지지 않았을 수 있어 `ensureVisible`에 기대지 않고
/// `maxScrollExtent`까지 움직인 뒤, 늘어난 끝 위치를 다시 확인한다.
Future<void> scrollToListEnd(
  ScrollController controller, {
  bool animate = true,
}) async {
  for (var attempt = 0; attempt < _scrollToEndMaxAttempts; attempt++) {
    if (!controller.hasClients) return;
    final position = controller.position;
    final target = position.maxScrollExtent;
    final isAtEnd = (position.pixels - target).abs() < _scrollEndTolerance;
    if (isAtEnd) return;
    if (animate) {
      await controller.animateTo(
        target,
        duration: _scrollToEndDuration,
        curve: Curves.easeOut,
      );
    } else {
      controller.jumpTo(target);
    }
  }
}

/// 칩 줄 아래 오른쪽의 작은 "사진 N ›" 글자 버튼. 누르면 일차 사진 섹션으로 간다.
class PhotoJumpButton extends StatelessWidget {
  const PhotoJumpButton({
    super.key,
    required this.photoCount,
    required this.onPressed,
  });

  final int photoCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Semantics(
      button: true,
      label: l10n.photoJumpSemantics(photoCount),
      excludeSemantics: true,
      onTap: onPressed,
      child: TextButton(
        onPressed: onPressed,
        child: Text(l10n.photoJump(photoCount), maxLines: 1),
      ),
    );
  }
}
