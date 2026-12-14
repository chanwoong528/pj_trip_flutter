import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/utils/city_code.dart';

void main() {
  group('cityCodeOf', () {
    test('표에 있는 한글·영문 도시는 IATA 도시 코드', () {
      expect(cityCodeOf('서울'), 'SEL');
      expect(cityCodeOf('부산'), 'PUS');
      expect(cityCodeOf('제주'), 'CJU');
      expect(cityCodeOf('도쿄'), 'TYO');
      expect(cityCodeOf('Tokyo'), 'TYO');
      expect(cityCodeOf('New York'), 'NYC');
      expect(cityCodeOf('홍콩'), 'HKG');
    });

    test('행정구역 접미사·국가가 붙어도 앞의 도시 이름으로 찾는다', () {
      expect(cityCodeOf('부산광역시'), 'PUS');
      expect(cityCodeOf('Paris, France'), 'PAR');
    });

    test('표에 없으면 영문 이름 앞 3글자 대문자', () {
      expect(cityCodeOf('Lisbon'), 'LIS');
      expect(cityCodeOf('리스본', englishName: 'Lisbon'), 'LIS');
    });

    test('영문 이름이 있으면 표를 찾을 때 함께 쓴다', () {
      expect(cityCodeOf('東京', englishName: 'Tokyo'), 'TYO');
    });

    test('영문이 없으면 원래 이름 앞 2글자', () {
      expect(cityCodeOf('전주'), '전주');
      expect(cityCodeOf('경주시'), '경주');
    });

    test('빈 이름은 빈 문자열', () {
      expect(cityCodeOf(''), '');
      expect(cityCodeOf('  '), '');
    });

    test('출발지는 서울 고정', () {
      expect(kDepartureCityCode, 'SEL');
    });
  });
}
