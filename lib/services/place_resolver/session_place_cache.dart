import 'package:pj_trip/constant/constant.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';

/// 카카오 로컬 API는 언어 인자가 없어 응답이 언어와 무관하다.
const String _languageIndependentKey = '*';

/// API 응답을 앱이 켜져 있는 동안만 메모리에 두는 캐시. 디스크에 쓰지 않는다.
///
/// 키는 공급자·장소 ID·응답 언어다. 언어를 바꾸면 다른 언어로 받은 상호·주소를 쓰지 않는다.
class SessionPlaceCache {
  SessionPlaceCache({
    Duration ttl = kSessionPlaceCacheTtl,
    DateTime Function()? now,
  }) : _ttl = ttl,
       _now = now ?? DateTime.now;

  final Duration _ttl;
  final DateTime Function() _now;
  final Map<String, ResolvedPlace> _entries = {};

  String _key(PlaceProvider provider, String placeId, String languageCode) {
    final language = provider == PlaceProvider.kakao
        ? _languageIndependentKey
        : languageCode;
    return '${provider.dbValue}:$language:$placeId';
  }

  ResolvedPlace? get(
    PlaceProvider provider,
    String placeId, {
    required String languageCode,
  }) {
    final key = _key(provider, placeId, languageCode);
    final entry = _entries[key];
    if (entry == null) return null;

    final isExpired = _now().difference(entry.fetchedAt) >= _ttl;
    if (isExpired) {
      _entries.remove(key);
      return null;
    }
    return entry;
  }

  void put(
    PlaceProvider provider,
    String placeId,
    ResolvedPlace place, {
    required String languageCode,
  }) {
    _entries[_key(provider, placeId, languageCode)] = place;
  }

  void clear() => _entries.clear();
}
