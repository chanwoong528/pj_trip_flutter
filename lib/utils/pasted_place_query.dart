import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show StringCharacters;

/// 검색어로 쓰기에 너무 긴 붙여넣기는 여기서 자른다.
const int kPastedQueryMaxLength = 50;

final RegExp _urlPattern = RegExp(r'https?://\S+', caseSensitive: false);

/// 줄 맨 앞의 "[카카오맵]", "[네이버 지도]" 같은 꼬리표.
final RegExp _leadingTagPattern = RegExp(r'^\s*\[[^\]]*\]\s*');
final RegExp _spacesPattern = RegExp(r'\s+');

/// 붙여넣은 글을 정리한 결과.
class PastedPlaceQuery {
  const PastedPlaceQuery({required this.query, required this.hasLink});

  /// 검색어로 쓸 장소 이름. 남은 이름이 없으면 빈 문자열.
  final String query;

  /// 원문에 링크가 있었는지. 링크만 있고 이름이 없을 때 안내하는 데 쓴다.
  final bool hasLink;

  bool get isLinkOnly => query.isEmpty && hasLink;
}

/// 카톡·지도 앱에서 복사한 장소 공유 글에서 검색어(장소 이름)를 뽑는다.
///
/// 링크와 앞의 꼬리표를 지우고, 남은 첫 줄을 이름으로 본다.
/// 공유 글은 보통 "이름 / 주소 / 링크" 순서라 첫 줄이 이름이다.
/// 지점명이 잘리지 않도록 줄 안의 글자는 지우지 않는다. 사용자가 고쳐 쓸 수 있게 검색창에 넣는다.
PastedPlaceQuery parsePastedPlaceText(String text) {
  final hasLink = _urlPattern.hasMatch(text);
  final firstName = text
      .split(RegExp(r'[\r\n]'))
      .map(_cleanLine)
      .firstWhere((line) => line.isNotEmpty, orElse: () => '');
  // 이모지와 조합 문자를 중간에서 자르지 않는다.
  final query = firstName.characters
      .take(kPastedQueryMaxLength)
      .toString()
      .trim();
  return PastedPlaceQuery(query: query, hasLink: hasLink);
}

String _cleanLine(String line) {
  var cleaned = line.replaceAll(_urlPattern, ' ');
  while (_leadingTagPattern.hasMatch(cleaned)) {
    cleaned = cleaned.replaceFirst(_leadingTagPattern, '');
  }
  return cleaned.replaceAll(_spacesPattern, ' ').trim();
}

/// 검색창 입력 정리기.
///
/// - 줄바꿈이나 링크가 든 글이 한 번에 들어오면(붙여넣기) [parsePastedPlaceText]로 이름만 남긴다.
///   이름이 없고 링크만 있으면 입력을 받지 않고 [onLinkOnly]를 부른다.
/// - 줄바꿈 하나만 들어오면(키보드의 검색 키) 글자는 넣지 않고 [onSubmitted]를 부른다.
///
/// 검색창은 줄바꿈을 지우지 않도록 여러 줄 입력으로 두고, 이 정리기가 한 줄로 유지한다.
class PastedPlaceFormatter extends TextInputFormatter {
  PastedPlaceFormatter({required this.onLinkOnly, required this.onSubmitted});

  final VoidCallback onLinkOnly;
  final VoidCallback onSubmitted;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final insertion = _insertionOf(oldValue.text, newValue.text);
    if (insertion == null) return newValue;

    final isReturnKey =
        insertion.text == '\n' ||
        insertion.text == '\r' ||
        insertion.text == '\r\n';
    if (isReturnKey) {
      _afterFrame(onSubmitted);
      return oldValue;
    }

    final isSharedText =
        insertion.text.contains('\n') ||
        insertion.text.contains('\r') ||
        _urlPattern.hasMatch(insertion.text);
    if (!isSharedText) return newValue;

    final pasted = parsePastedPlaceText(insertion.text);
    if (pasted.query.isEmpty) {
      if (pasted.isLinkOnly) _afterFrame(onLinkOnly);
      return oldValue;
    }

    final before = oldValue.text.substring(0, insertion.start);
    final after = oldValue.text.substring(insertion.start + insertion.removed);
    final text = '$before${pasted.query}$after';
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: before.length + pasted.query.length,
      ),
    );
  }

  /// 입력을 처리하는 도중에 화면 상태를 바꾸지 않도록 콜백은 처리가 끝난 뒤 부른다.
  void _afterFrame(VoidCallback callback) {
    Future<void>.microtask(callback);
  }
}

/// 이전 글과 새 글의 공통 앞뒤를 빼고, 새로 들어온 부분과 그 위치를 구한다.
/// 새로 들어온 글이 없으면(지우기만 한 경우) null.
_Insertion? _insertionOf(String oldText, String newText) {
  final shorter = oldText.length < newText.length
      ? oldText.length
      : newText.length;
  var prefix = 0;
  while (prefix < shorter && oldText[prefix] == newText[prefix]) {
    prefix++;
  }
  var suffix = 0;
  while (suffix < shorter - prefix &&
      oldText[oldText.length - 1 - suffix] ==
          newText[newText.length - 1 - suffix]) {
    suffix++;
  }
  final inserted = newText.substring(prefix, newText.length - suffix);
  if (inserted.isEmpty) return null;
  return _Insertion(
    start: prefix,
    removed: oldText.length - prefix - suffix,
    text: inserted,
  );
}

class _Insertion {
  const _Insertion({
    required this.start,
    required this.removed,
    required this.text,
  });

  /// 바뀐 부분이 시작하는 위치.
  final int start;

  /// 이전 글에서 대체된 글자 수(선택한 글 위에 붙여넣은 경우).
  final int removed;

  /// 새로 들어온 글.
  final String text;
}
