import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/utils/geo.dart';

void main() {
  group('isInKorea', () {
    test('한국 주요 지역은 true', () {
      expect(isInKorea(37.5665, 126.9780), isTrue, reason: '서울');
      expect(isInKorea(35.1587, 129.1604), isTrue, reason: '부산 해운대');
      expect(isInKorea(35.0518, 129.0850), isTrue, reason: '부산 태종대');
      expect(isInKorea(33.4996, 126.5312), isTrue, reason: '제주');
      expect(isInKorea(34.8806, 128.6211), isTrue, reason: '거제');
      expect(isInKorea(37.4842, 130.9057), isTrue, reason: '울릉도');
    });

    test('한국 경계 상자에 걸치는 일본 지역은 false', () {
      expect(isInKorea(33.5902, 130.4017), isFalse, reason: '후쿠오카');
      expect(isInKorea(34.2030, 129.2880), isFalse, reason: '쓰시마');
      expect(isInKorea(33.8834, 130.8752), isFalse, reason: '기타큐슈');
    });

    test('해외는 false', () {
      expect(isInKorea(35.6895, 139.6917), isFalse, reason: '도쿄');
      expect(isInKorea(40.7128, -74.0060), isFalse, reason: '뉴욕');
      expect(isInKorea(16.0678, 108.2205), isFalse, reason: '다낭');
    });
  });
}
