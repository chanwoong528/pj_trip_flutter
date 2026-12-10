import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:pj_trip/db/google_coord_cache.dart';
import 'package:pj_trip/services/place_resolver/google_place_resolver.dart';
import 'package:pj_trip/services/place_resolver/kakao_place_resolver.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';
import 'package:pj_trip/services/place_resolver/session_place_cache.dart';
import 'package:pj_trip/services/service_search.dart';

part 'pods_place_view.g.dart';

/// main()에서 연 구글 좌표 캐시로 override 한다.
@Riverpod(keepAlive: true)
GoogleCoordCache googleCoordCache(Ref ref) {
  throw UnimplementedError(
    'googleCoordCacheProvider must be overridden in main().',
  );
}

@Riverpod(keepAlive: true)
ServiceSearch serviceSearch(Ref ref) => ServiceSearch();

/// 앱이 켜져 있는 동안만 유지되는 API 응답 캐시(메모리).
@Riverpod(keepAlive: true)
SessionPlaceCache sessionPlaceCache(Ref ref) => SessionPlaceCache();

@Riverpod(keepAlive: true)
PlaceResolver placeResolver(Ref ref) {
  final search = ref.watch(serviceSearchProvider);
  final cache = ref.watch(sessionPlaceCacheProvider);
  return CompositePlaceResolver(
    kakao: KakaoPlaceResolver(search: search, cache: cache),
    google: GooglePlaceResolver(
      search: search,
      cache: cache,
      coordCache: ref.watch(googleCoordCacheProvider),
    ),
  );
}

/// 저장한 장소 하나를 화면에 보여 주려고 다시 찾는다. 화면에서 안 보이면 버린다.
@riverpod
Future<PlaceResolution> placeResolution(Ref ref, ResolveRequest request) {
  return ref.watch(placeResolverProvider).resolve(request);
}
