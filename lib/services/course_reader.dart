import 'package:pj_trip/db/travel_repository.dart' show maxTripDays;
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/new_place.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/travel_course.dart';
import 'package:pj_trip/domain/visit_time.dart';
import 'package:pj_trip/services/service_navigation.dart';

/// 임의의 메신저 본문을 검색 서비스로 보내지 않는다. 형식을 읽는 동안
/// 네트워크와 클립보드에 접근하지 않고, 원문과 주소를 DB에 저장하지 않는다.
const maxCourseTextLength = 96 * 1024;
const maxCourseStops = 200;
const maxCourseNameLength = 180;

enum CourseInputError implements Exception {
  format,
  tooLong,
  tooMany,
  namesOnly,
}

/// 붙여넣은 원문과 같은 1부터 시작하는 줄 번호. 오류에 원문이나 주소를 넣지 않는다.
class CourseLineError implements Exception {
  const CourseLineError(this.line);
  final int line;
}

final _day = RegExp(
  r'^\[(?:(\d{1,2})일차|Day (\d{1,2}))(?: \([^\n)]{1,32}\))?\]$',
);
final _numbered = RegExp(r'^(\d{1,3})\. (.+)$');
final _direction = RegExp(
  r'^(?:\[길찾기\]|\[Directions\]|📍) (?:(\d{1,2})일차|Day (\d{1,2})) · (\d{1,3})\. (.+)$',
);
final _bullet = RegExp(r'^(?:[-*•]\s+|\d{1,3}[.)]\s+)');
final _url = RegExp(r'https?://\S+', caseSensitive: false);
final _leadingTime = RegExp(r'^(\d{2}:\d{2})\s+(.+)$');
final _badText = RegExp(
  r'[\x00-\x08\x0b\x0c\x0e-\x1f\x7f\u202a-\u202e\u2066-\u2069]',
);

List<String> _lines(String raw) {
  if (raw.length > maxCourseTextLength) throw CourseInputError.tooLong;
  if (_badText.hasMatch(raw)) throw CourseInputError.format;
  final text = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trimRight();
  if (text.isEmpty) throw CourseInputError.format;
  return text.split('\n');
}

/// 한국어·영어 일정표만 인식한다. 일차와 장소 번호가 잘려 나간 글이나
/// 중간에 빠진 행은 남은 장소를 임의로 당기지 않고 다시 확인하게 한다.
TravelCourse readSharedCourse(String raw) {
  final lines = _lines(raw);
  final start = lines.indexWhere((line) => line.trim().isNotEmpty);
  if (start < 0) throw CourseInputError.format;
  final title = lines[start].trim();
  if (title.length > 400 || _day.hasMatch(title) || _url.hasMatch(title)) {
    throw CourseInputError.format;
  }
  final suffix = RegExp(r'^(.+) \(([^()]+)\)$').firstMatch(title);
  final days = <CourseDay>[];
  var number = 0;
  var stops = <CourseStop>[];
  var count = 0;
  var ended = false;
  ({int day, int index, String name, String url})? direction;
  for (var i = start + 1; i < lines.length; i++) {
    final line = lines[i].trimRight();
    if (ended && line.isNotEmpty) throw CourseLineError(i + 1);
    // 공유 글의 메모는 들여쓴다. 숫자로 시작하는 메모도 장소로 읽지 않는다.
    if (line.isEmpty || line.startsWith('   ')) continue;
    final note = _direction.firstMatch(line);
    if (note != null) {
      if (number == 0 ||
          direction != null ||
          i + 1 >= lines.length ||
          !_onlyMapUrl.hasMatch(lines[i + 1].trimRight())) {
        throw CourseLineError(i + 1);
      }
      direction = (
        day: int.parse(note[1] ?? note[2]!),
        index: int.parse(note[3]!) - 1,
        name: note[4]!,
        url: lines[++i].trimRight(),
      );
      continue;
    }
    if (direction != null &&
        !(line.startsWith('트립 스케줄러 ') || line.startsWith('Trip Scheduler '))) {
      throw CourseLineError(i + 1);
    }
    final header = _day.firstMatch(line);
    if (header != null) {
      if (number != 0) {
        if (stops.isEmpty) throw CourseLineError(i + 1);
        days.add(CourseDay(number, stops));
      }
      final next = int.parse(header[1] ?? header[2]!);
      if (next <= number || next > maxTripDays) throw CourseLineError(i + 1);
      number = next;
      stops = [];
      continue;
    }
    if (number == 0 &&
        (line.startsWith('일정 수정 ') || line.startsWith('Last edited '))) {
      continue;
    }
    if ((line.startsWith('트립 스케줄러 ') || line.startsWith('Trip Scheduler ')) &&
        number != 0) {
      ended = true;
      continue;
    }
    final item = _numbered.firstMatch(line);
    if (number == 0 ||
        item == null ||
        int.parse(item[1]!) != stops.length + 1) {
      throw CourseLineError(i + 1);
    }
    if (++count > maxCourseStops) throw CourseInputError.tooMany;
    var text = item[2]!.trim();
    String? link;
    final match = _url.firstMatch(text);
    if (match != null) {
      if (match.end != text.length || match.start == 0) {
        throw CourseLineError(i + 1);
      }
      link = match[0];
      text = text.substring(0, match.start).trimRight();
    } else if (i + 1 < lines.length &&
        _url.matchAsPrefix(lines[i + 1]) != null) {
      link = lines[++i].trimRight();
    }
    stops.add(_stop(text, link, shared: true));
  }
  if (number == 0 || stops.isEmpty) throw CourseInputError.format;
  days.add(CourseDay(number, stops));
  // 공유 글 끝의 길찾기는 일차·번호·이름이 모두 맞는 원래 행에만 연결한다.
  if (direction case final target?) {
    final pos = days.indexWhere((d) => d.number == target.day);
    if (pos < 0 || target.index < 0 || target.index >= days[pos].stops.length) {
      throw CourseInputError.format;
    }
    final list = days[pos].stops.toList();
    final item = list[target.index];
    if (item.name != target.name || item.linked) throw CourseInputError.format;
    final linked = _readLink(target.url, item.name);
    if (linked != null) {
      list[target.index] = CourseStop(
        linked,
        time: item.time,
        estimated: item.estimated,
      );
      days[pos] = CourseDay(target.day, list);
    }
  }
  return TravelCourse(
    title: suffix?[1] ?? title,
    city: suffix?[2] ?? title,
    days: days,
  );
}

final _mapTag = RegExp(
  r'^\[(?:카카오\s*맵|Kakao\s*Map|Google\s*Maps|구글\s*지도)\]\s*',
  caseSensitive: false,
);
final _onlyMapUrl = RegExp(r'^https://\S+$', caseSensitive: false);
final _chatHeader = RegExp(r'^\[[^\]]+\]\s+\[(?:오전|오후|AM|PM|\d{1,2}:)');
final _hour = RegExp(r'^(\d):([0-5]\d)\s+');

// 단순히 줄이 하나 더 있다는 이유로 다른 장소를 주소로 간주하지 않는다.
final _addressLine = RegExp(
  r'^(?:주소|도로명|지번|address)\s*[:：]|'
  r'(?:^|\s)(?:\S+(?:로|길|동|읍|면|리|가)|도로명)\s+(?:산\s*)?\d|'
  r'^\d+[ -]+[^,]+(?:,|\s(?:road|street|avenue|rd\.?|st\.?|ave\.?)(?:\s|$))|'
  r'〒\d{3}[-－]\d{4}',
  caseSensitive: false,
);

bool _mapShare(String link) {
  if (link.length > 4096) return false;
  final uri = Uri.tryParse(link);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.userInfo.isNotEmpty ||
      uri.hasPort ||
      uri.path.length < 2) {
    return false;
  }
  return switch (uri.host) {
    'map.kakao.com' ||
    'place.map.kakao.com' ||
    'kko.kakao.com' ||
    'maps.app.goo.gl' ||
    'maps.google.com' => true,
    'www.google.com' || 'google.com' => uri.path.startsWith('/maps/'),
    'goo.gl' => uri.path.startsWith('/maps/'),
    _ => false,
  };
}

/// 메시지에서 직접 골라 붙여 넣은 장소 목록. 알려진 지도 글의 주소 줄과
/// 단축 링크는 버린다. 원격 주소를 따라가거나 채팅 전체를 검색하지 않는다.
TravelCourse readPlaceList(String raw) {
  final stops = <CourseStop>[];
  final lines = _lines(raw);
  if (lines.any((s) => _day.hasMatch(s.trim()))) {
    throw CourseInputError.namesOnly;
  }
  final entries = [
    for (final (i, s) in lines.indexed)
      if (s.trim().isNotEmpty) (i + 1, s.trim()),
  ];
  for (var i = 0; i < entries.length; i++) {
    final number = entries[i].$1;
    var line = entries[i].$2.replaceFirst(_bullet, '');
    if (_chatHeader.hasMatch(line)) throw CourseLineError(number);
    final tagged = _mapTag.hasMatch(line);
    if (tagged) {
      line = line.replaceFirst(_mapTag, '');
      if (line.isEmpty &&
          i + 1 < entries.length &&
          !_mapTag.hasMatch(entries[i + 1].$2)) {
        line = entries[++i].$2;
      }
    }
    String? link;
    final match = _url.firstMatch(line);
    if (match != null) {
      if (match.end != line.length ||
          match.start == 0 ||
          !_mapShare(match[0]!)) {
        throw CourseLineError(number);
      }
      link = match[0];
      line = line.substring(0, match.start).trimRight();
    } else {
      // [카카오맵] 이름 / 도로명 주소 / 링크 순서인 경우에만 주소 한 줄을 건너뛴다.
      if (tagged &&
          i + 2 < entries.length &&
          !_mapTag.hasMatch(entries[i + 1].$2) &&
          !_url.hasMatch(entries[i + 1].$2) &&
          !_bullet.hasMatch(entries[i + 1].$2) &&
          !_chatHeader.hasMatch(entries[i + 1].$2) &&
          _onlyMapUrl.hasMatch(entries[i + 2].$2) &&
          _mapShare(entries[i + 2].$2)) {
        if (!_addressLine.hasMatch(entries[i + 1].$2)) {
          throw CourseLineError(entries[i + 1].$1);
        }
        i++;
      }
      if (i + 1 < entries.length && _onlyMapUrl.hasMatch(entries[i + 1].$2)) {
        link = entries[++i].$2;
        if (!_mapShare(link)) throw CourseLineError(entries[i].$1);
      }
    }
    if (line.trim().isEmpty || _chatHeader.hasMatch(line)) {
      throw CourseLineError(number);
    }
    if (stops.length >= maxCourseStops) throw CourseInputError.tooMany;
    if (_hour.hasMatch(line)) line = '0$line';
    stops.add(_stop(line, link));
  }
  if (stops.isEmpty) throw CourseInputError.format;
  return TravelCourse(title: '', city: '', days: [CourseDay(1, stops)]);
}

/// 복사해 온 위치를 특정 행에 직접 연결한다. 지원하지 않는 임의 URL은 실행하지 않는다.
NewPlace? pastedMapPosition(String text, String name) {
  final raw = text.trim();
  if (raw.length > 4096 || _badText.hasMatch(raw) || name.trim().isEmpty) {
    return null;
  }
  final pair = RegExp(
    r'^([+-]?\d{1,3}(?:\.\d+)?)\s*,\s*([+-]?\d{1,3}(?:\.\d+)?)$',
  ).firstMatch(raw);
  if (pair != null) {
    final lat = double.tryParse(pair[1]!);
    final lng = double.tryParse(pair[2]!);
    if (lat != null && lng != null && GeoPoint.isValid(lat, lng)) {
      return NewPlace.manualPin(lat: lat, lng: lng, userLabel: name);
    }
    return null;
  }
  return _readLink(raw, name);
}

CourseStop _stop(String raw, String? link, {bool shared = false}) {
  final text = raw.trim();
  if (text.isEmpty) throw CourseInputError.format;
  final estimated = text.startsWith('≈ ');
  final match = _leadingTime.firstMatch(estimated ? text.substring(2) : text);
  final timed = match != null && visitMinutes(match[1]) != null;
  final name = timed
      ? match[2]!.trim()
      : shared && text.startsWith('“') && text.endsWith('”') && text.length > 2
      ? text.substring(1, text.length - 1).trim()
      : text;
  if (name.isEmpty) throw CourseInputError.format;
  if (name.length > maxCourseNameLength) throw CourseInputError.tooLong;
  final linked = link == null ? null : _readLink(link, name);
  // 시간으로 시작하는 이름도 있다. 주소에 이름이 들어 있다면 원문과 대조한다.
  if (timed && linked == null && link != null) {
    final whole = _readLink(link, text);
    if (whole != null) return CourseStop(whole);
  }
  return CourseStop(
    linked ?? NewPlace.nameOnly(name),
    time: timed ? match[1] : null,
    estimated: estimated && timed,
  );
}

final _kakaoId = RegExp(r'^[0-9]{1,24}$');
final _googleId = RegExp(r'^[A-Za-z0-9_-]{1,512}$');

/// 붙여넣은 주소 자체는 절대 실행하지 않는다. 작성기가 생성하는 공식 URL과
/// 일치하는 경우만 지도 키 또는 사용자 핀으로 환원한다. 나머지는 이름만 남긴다.
NewPlace? _readLink(String raw, String label) {
  if (raw.length > 4096) return null;
  try {
    final uri = Uri.parse(raw);
    if (uri.scheme != 'https' ||
        uri.userInfo.isNotEmpty ||
        uri.hasPort ||
        uri.hasFragment) {
      return null;
    }
    PlaceProvider? provider;
    String? id;
    GeoPoint? point;
    GeoPoint? pair(String value) {
      final parts = value.split(',');
      if (parts.length != 2) return null;
      final lat = double.tryParse(parts.first);
      final lng = double.tryParse(parts.last);
      if (lat == null || lng == null || !GeoPoint.isValid(lat, lng)) {
        return null;
      }
      return GeoPoint(lat, lng);
    }

    switch (uri.host) {
      case 'place.map.kakao.com':
      case 'map.kakao.com':
        if (uri.pathSegments.isEmpty) return null;
        final last = uri.pathSegments.last;
        if (_kakaoId.hasMatch(last)) {
          provider = PlaceProvider.kakao;
          id = last;
        } else if (last.contains(',')) {
          point = pair(last.substring(last.indexOf(',') + 1));
        }
      case 'www.google.com':
        final query = uri.queryParameters;
        id = query['query_place_id'] ?? query['destination_place_id'];
        if (id != null) {
          if (!_googleId.hasMatch(id)) return null;
          provider = PlaceProvider.google;
        } else {
          point = pair(query['query'] ?? query['destination'] ?? '');
        }
      default:
        return null;
    }
    if (point == null && provider == null) return null;
    final target = PlaceLinkTarget(
      provider: provider ?? PlaceProvider.pin,
      label: label,
      providerPlaceId: id,
      pin: point,
    );
    if (target.viewUri?.toString() != raw &&
        target.directionsUri?.toString() != raw) {
      return null;
    }
    return point != null
        ? NewPlace.sharedPin(point, label)
        : NewPlace.sharedId(provider: provider!, id: id!, name: label);
  } on FormatException {
    return null;
  }
}
