// 티켓에 찍는 도시 코드(IATA 도시 코드).
//
// 표에 있으면 그 코드, 없으면 영문 이름 앞 3글자 대문자,
// 영문이 없으면 한글 등 원래 이름 앞 2글자.

/// 홈 티켓의 출발지(고정).
const String kDepartureCityCode = 'SEL';

/// 도시 이름(한글·영문, 소문자·공백 제거) → IATA 도시 코드.
const Map<String, String> _cityCodes = {
  '서울': 'SEL',
  'seoul': 'SEL',
  '인천': 'ICN',
  'incheon': 'ICN',
  '부산': 'PUS',
  'busan': 'PUS',
  '제주': 'CJU',
  '제주도': 'CJU',
  'jeju': 'CJU',
  '대구': 'TAE',
  'daegu': 'TAE',
  '광주': 'KWJ',
  'gwangju': 'KWJ',
  '여수': 'RSU',
  'yeosu': 'RSU',
  '강릉': 'KAG',
  'gangneung': 'KAG',
  '도쿄': 'TYO',
  'tokyo': 'TYO',
  '오사카': 'OSA',
  'osaka': 'OSA',
  '교토': 'UKY',
  'kyoto': 'UKY',
  '후쿠오카': 'FUK',
  'fukuoka': 'FUK',
  '삿포로': 'SPK',
  'sapporo': 'SPK',
  '오키나와': 'OKA',
  'okinawa': 'OKA',
  '다낭': 'DAD',
  'danang': 'DAD',
  '하노이': 'HAN',
  'hanoi': 'HAN',
  '호찌민': 'SGN',
  '호치민': 'SGN',
  'hochiminh': 'SGN',
  '나트랑': 'NHA',
  'nhatrang': 'NHA',
  '파리': 'PAR',
  'paris': 'PAR',
  '런던': 'LON',
  'london': 'LON',
  '로마': 'ROM',
  'rome': 'ROM',
  '바르셀로나': 'BCN',
  'barcelona': 'BCN',
  '뉴욕': 'NYC',
  'newyork': 'NYC',
  '로스앤젤레스': 'LAX',
  'losangeles': 'LAX',
  '하와이': 'HNL',
  '호놀룰루': 'HNL',
  'honolulu': 'HNL',
  '방콕': 'BKK',
  'bangkok': 'BKK',
  '타이베이': 'TPE',
  '타이페이': 'TPE',
  'taipei': 'TPE',
  '홍콩': 'HKG',
  'hongkong': 'HKG',
  '싱가포르': 'SIN',
  'singapore': 'SIN',
  '세부': 'CEB',
  'cebu': 'CEB',
  '발리': 'DPS',
  'bali': 'DPS',
  '상하이': 'SHA',
  'shanghai': 'SHA',
  '베이징': 'BJS',
  'beijing': 'BJS',
  '시드니': 'SYD',
  'sydney': 'SYD',
};

const int _latinCodeLength = 3;
const int _nonLatinCodeLength = 2;

final RegExp _latinLetters = RegExp('[A-Za-z]');
final RegExp _ignoredCharacters = RegExp(r'[\s\-_.,·]');

/// [name]의 도시 코드. 빈 이름이면 빈 문자열.
/// [englishName]이 있으면 표를 찾을 때 함께 쓰고, 표에 없을 때 영문 앞 3글자로 쓴다.
String cityCodeOf(String name, {String? englishName}) {
  final candidates = [name, ?englishName];
  for (final candidate in candidates) {
    final code = _lookup(candidate);
    if (code != null) return code;
  }

  final latinSource = [
    englishName ?? '',
    name,
  ].firstWhere((text) => text.contains(_latinLetters), orElse: () => '');
  if (latinSource.isNotEmpty) {
    final letters = latinSource
        .split('')
        .where(_latinLetters.hasMatch)
        .join()
        .toUpperCase();
    return _take(letters, _latinCodeLength);
  }

  final compact = name.replaceAll(_ignoredCharacters, '');
  return _take(compact, _nonLatinCodeLength);
}

String? _lookup(String text) {
  final key = text.toLowerCase().replaceAll(_ignoredCharacters, '');
  if (key.isEmpty) return null;
  final exact = _cityCodes[key];
  if (exact != null) return exact;

  // "부산광역시", "도쿄도", "Tokyo, Japan"처럼 도시 이름으로 시작하는 경우.
  for (final entry in _cityCodes.entries) {
    if (key.startsWith(entry.key)) return entry.value;
  }
  return null;
}

String _take(String text, int length) {
  final runes = text.runes.toList();
  if (runes.length <= length) return text;
  return String.fromCharCodes(runes.take(length));
}
