import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/utils/pasted_place_query.dart';

void main() {
  group('parsePastedPlaceText', () {
    test('이름 끝에 있는 이모지와 조합 문자를 자르지 않고 CR 뒤 주소를 제외한다', () {
      final name = '${'가' * (kPastedQueryMaxLength - 1)}👩‍👩‍👧';
      expect(parsePastedPlaceText('$name끝').query, name);
      expect(parsePastedPlaceText('[지도] 부산역\r동구 주소').query, '부산역');
    });

    test('꼬리표·주소·링크가 든 공유 글에서 첫 줄 이름만 남긴다', () {
      final pasted = parsePastedPlaceText(
        '[카카오맵] 해운대암소갈비집 본점\n부산 해운대구 중동2로10번길 32-10\nhttps://kko.to/abc123',
      );
      expect(pasted.query, '해운대암소갈비집 본점');
      expect(pasted.hasLink, isTrue);
    });

    test('꼬리표만 있는 첫 줄은 건너뛴다', () {
      final pasted = parsePastedPlaceText(
        '[네이버 지도]\n광안리 밀면\n부산 수영구\nhttps://naver.me/x1',
      );
      expect(pasted.query, '광안리 밀면');
    });

    test('링크만 있으면 이름이 없고 링크만 있다고 알린다', () {
      final pasted = parsePastedPlaceText('https://maps.app.goo.gl/abc');
      expect(pasted.query, isEmpty);
      expect(pasted.isLinkOnly, isTrue);
    });

    test('너무 길면 정해진 길이로 자른다', () {
      final pasted = parsePastedPlaceText('가' * 80);
      expect(pasted.query.length, kPastedQueryMaxLength);
    });
  });

  group('PastedPlaceFormatter', () {
    late int linkOnlyCalls;
    late int submitCalls;
    late PastedPlaceFormatter formatter;

    setUp(() {
      linkOnlyCalls = 0;
      submitCalls = 0;
      formatter = PastedPlaceFormatter(
        onLinkOnly: () => linkOnlyCalls++,
        onSubmitted: () => submitCalls++,
      );
    });

    TextEditingValue valueOf(String text) => TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );

    test('여러 줄 공유 글을 붙여넣으면 이름만 넣고 커서를 끝에 둔다', () {
      final result = formatter.formatEditUpdate(
        valueOf(''),
        valueOf('[카카오맵] 해운대암소갈비집\n부산 해운대구\nhttps://kko.to/a'),
      );
      expect(result.text, '해운대암소갈비집');
      expect(result.selection.baseOffset, '해운대암소갈비집'.length);
    });

    test('평범한 타이핑은 그대로 둔다', () {
      final result = formatter.formatEditUpdate(valueOf('해운'), valueOf('해운대'));
      expect(result.text, '해운대');
    });

    test('링크만 붙여넣으면 입력을 받지 않고 안내를 부른다', () async {
      final result = formatter.formatEditUpdate(
        valueOf('부산 '),
        valueOf('부산 https://kko.to/a'),
      );
      expect(result.text, '부산 ');
      await Future<void>.delayed(Duration.zero);
      expect(linkOnlyCalls, 1);
    });

    test('검색 키(줄바꿈)는 글자로 넣지 않고 검색을 부른다', () async {
      final result = formatter.formatEditUpdate(
        valueOf('해운대'),
        valueOf('해운대\n'),
      );
      expect(result.text, '해운대');
      await Future<void>.delayed(Duration.zero);
      expect(submitCalls, 1);
    });
  });
}
