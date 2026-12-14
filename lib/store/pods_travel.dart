import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sqflite/sqflite.dart';

import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/store/pods_photo.dart';

part 'pods_travel.g.dart';

/// main()에서 연 DB로 override 한다.
@Riverpod(keepAlive: true)
Database database(Ref ref) {
  throw UnimplementedError('databaseProvider must be overridden in main().');
}

@Riverpod(keepAlive: true)
TravelRepository travelRepository(Ref ref) {
  return TravelRepository(
    ref.watch(databaseProvider),
    photos: ref.watch(photoRepositoryProvider),
  );
}

/// 홈 화면의 여행 목록. 데이터가 바뀌면 invalidate 한다.
@riverpod
Future<List<ModelTravel>> travelList(Ref ref) {
  return ref.watch(travelRepositoryProvider).getTravels();
}
