import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/db/app_database.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/store/journal_memories.dart';
import 'package:pj_trip/store/pods_photo.dart' show invalidatePhotoProviders;
import 'package:pj_trip/store/pods_travel.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

ModelPhoto _photo(String id, int tripId) => ModelPhoto(
  id: id,
  tripId: tripId,
  filePath: 'photos/$id.jpg',
  sortOrder: 0,
  createdAt: '',
);

ModelTravel _travel(int id, List<ModelTrip> trips, {DateTime? start}) =>
    ModelTravel(
      id: id,
      travelName: 'Summer 산책',
      placeName: '부산',
      lat: 35,
      lng: 129,
      startDate: start,
      trips: trips,
    );

ModelTrip _day(
  int travelId,
  int order, {
  String journal = '',
  String? mood,
  String? cover,
  List<ModelPlace> places = const [],
}) => ModelTrip(
  id: travelId * 10 + order,
  travelId: travelId,
  tripName: '',
  tripOrder: order,
  journal: journal,
  mood: mood,
  coverPhotoId: cover,
  places: places,
);

const _stops = [
  ModelPlace(
    id: 1,
    tripId: 11,
    placeOrder: 0,
    provider: PlaceProvider.unlinked,
    userLabel: '예약만 한 식당',
    memo: '방문 예정',
    visitTime: '12:00',
  ),
  ModelPlace(
    id: 2,
    tripId: 11,
    placeOrder: 1,
    provider: PlaceProvider.unlinked,
    userLabel: '영도 다리',
    visited: true,
  ),
  ModelPlace(
    id: 3,
    tripId: 11,
    placeOrder: 2,
    provider: PlaceProvider.kakao,
    userQuery: '부산역',
    providerPlaceId: 'private-id',
    visited: true,
  ),
];

void main() {
  test('직접 연결한 사진은 방문 표시 없이도 장소로 찾고 미연결 사진은 제외한다', () {
    final travel = _travel(1, [_day(1, 1, places: _stops)]);
    final picture = _photo('food', 11);
    expect(
      journalMemories(
        [travel],
        {
          11: [picture],
        },
        query: '예약만',
      ),
      isEmpty,
    );
    final match = journalMemories(
      [travel],
      {
        11: [picture.withPlace(1)],
      },
      query: '예약만한식당',
    ).single;
    expect(match.photos.single.id, 'food');
    expect(match.trip.places.first.visited, isFalse);
  });

  test('방문 표시, 기분, 글, 확정 사진 중 하나라도 있는 날만 모은다', () {
    final travel = _travel(1, [
      _day(1, 1, places: _stops),
      _day(1, 2, mood: '기쁨'),
      _day(1, 3, journal: '일몰'),
      _day(1, 4),
      _day(1, 5, journal: ' \n ', mood: ' ', cover: '없는 사진'),
      _day(1, 6, places: [_stops.first]),
    ]);
    final memories = journalMemories(
      [travel],
      {
        14: [_photo('p', 14)],
        91: [_photo('다른 여행 사진', 91)],
      },
    );
    expect(memories.map((m) => m.trip.id), [14, 13, 12, 11]);
    expect(memories.last.cover, isNull);
    expect(travel.trips.first.tripOrder, 1);
  });

  test('연도를 넘어도 날짜 내림차순이며 날짜가 없는 여행은 뒤에 둔다', () {
    final memories = journalMemories([
      _travel(8, [_day(8, 1, journal: '하루')]),
      _travel(1, [
        _day(1, 2, journal: '새해'),
        _day(1, 1, journal: '연말'),
      ], start: DateTime(2026, 12, 31)),
      _travel(6, [_day(6, 1, journal: '첫날'), _day(6, 2, journal: '이튿날')]),
      _travel(2, [_day(2, 1, journal: '같은 날짜')], start: DateTime(2026, 12, 31)),
    ], {});
    expect(memories.map((m) => m.trip.id), [12, 21, 11, 81, 62, 61]);
    expect(memories.first.date, DateTime(2027));
    expect(memories.last.date, isNull);
  });

  test('선택한 표지가 없으면 같은 날의 첫 사진을 쓰고 원래 순서를 유지한다', () {
    final travel = _travel(1, [_day(1, 1, cover: 'b'), _day(1, 2, cover: 'b')]);
    final memories = journalMemories(
      [travel],
      {
        11: [_photo('a', 11), _photo('b', 11)],
        12: [_photo('c', 12), _photo('d', 12)],
      },
    );
    expect(memories.first.cover?.id, 'c');
    expect(memories.last.cover?.id, 'b');
    expect(memories.last.photos.map((p) => p.id), ['a', 'b']);
  });

  test('여행명, 도시, 날짜, 기록, 방문한 장소 이름을 검색한다', () {
    final travel = _travel(1, [
      _day(1, 1, places: _stops),
      _day(1, 2, journal: '붉게 물든\n저녁 바다'),
      _day(1, 3),
    ], start: DateTime(2026, 12, 31));
    Iterable<int> find(String query) =>
        journalMemories([travel], {}, query: query).map((m) => m.trip.id);
    for (final query in ['  ', ' SUMMER ', '부산']) {
      expect(find(query), [12, 11]);
    }
    for (final query in ['2027-01-01', '2027. 1. 1', '1월 1일', '물든 저녁']) {
      expect(find(query), [12]);
    }
    for (final query in ['영도다리', '부산역', '12/31']) {
      expect(find(query), [11]);
    }
    for (final query in ['식당', '방문 예정', 'private-id']) {
      expect(find(query), isEmpty);
    }
  });

  test('DB를 연결하지 않은 화면에서는 빈 사진 목록을 반환한다', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(await container.read(journalPhotosProvider.future), isEmpty);
  });

  test('확정 사진만 일차별 표시 순서로 읽고 사진 변경 후 갱신한다', () async {
    sqfliteFfiInit();
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: AppDatabase.openOptions,
    );
    addTearDown(db.close);
    await db.insert('travel', {'id': 1, 'travelName': '기록'});
    for (final day in [1, 2]) {
      await db.insert('trip', {'id': day, 'travelId': 1, 'tripOrder': day});
    }
    Map<String, Object?> row(String id, int tripId, int order) => {
      'id': id,
      'trip_id': tripId,
      'sort_order': order,
      'file_path': 'photos/$id.jpg',
      'created_at': '',
    };
    await db.insert('photo', row('c', 1, 2));
    await db.insert('photo', row('b', 1, 1));
    await db.insert('photo', row('a', 1, 1));
    await db.insert('photo_draft', {
      ...row('draft', 2, 1),
      'source': 'camera',
      'gallery_state': 'pending',
    });
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(journalPhotosProvider, (_, _) {});
    addTearDown(subscription.close);
    final first = await container.read(journalPhotosProvider.future);
    expect(first.keys, [1]);
    expect(first[1]!.map((p) => p.id), ['a', 'b', 'c']);

    await db.insert('photo', row('new', 2, 1));
    invalidatePhotoProviders(container.invalidate);
    final refreshed = await container.read(journalPhotosProvider.future);
    expect(refreshed[2]?.single.id, 'new');
  });
}
