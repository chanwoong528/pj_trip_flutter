import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/components/ui/pin_route_sketch.dart';
import 'package:pj_trip/components/ui/photo/photo_file_image.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/geo_point.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/l10n/gen/app_localizations_ko.dart';
import 'package:pj_trip/screens/screen_story.dart';
import 'package:pj_trip/domain/trip_recap.dart';
import 'package:pj_trip/services/course_reader.dart';
import 'package:pj_trip/services/memory_pass.dart';
import 'package:pj_trip/store/current_travel/pods_current_travel.dart';
import 'package:pj_trip/store/journal_memories.dart';
import 'package:pj_trip/store/map_sdk.dart';
import 'package:pj_trip/store/pods_photo.dart' show photoDirectoryProvider;

final travel = ModelTravel(
  id: 101,
  travelName: '비밀 여행',
  placeName: '부산',
  lat: 35.18,
  lng: 129.1,
  startDate: DateTime(2025, 7, 1),
  trips: [
    for (final n in [1, 2])
      ModelTrip(
        id: 10 * n,
        travelId: 101,
        tripName: '여행 기록',
        tripOrder: n,
        journal: '$n 일기',
        mood: 'happy',
        places: [
          for (final i in [1, 2, 3])
            ModelPlace(
              id: n * 10 + i,
              tripId: n * 10,
              placeOrder: i - 1,
              provider: PlaceProvider.pin,
              pin: GeoPoint(35.17 + i * .01, 129.15),
              pinSource: PinSource.manualPin,
              userLabel: i == 3 ? '안 간 곳' : '$n 카페 $i',
              memo: '개인 메모',
              visitTime: '1$i:00',
              visited: i != 3,
            ),
        ],
      ),
  ],
);
void main() {
  test('여행 종료는 달력과 체크 기준이고, 남은 장소만 옛 예약과 메모 없이 가져온다', () {
    final underway = TripRecap(travel, DateTime(2025, 7, 2, 23, 59));
    expect(underway.finished, isFalse);
    expect(underway.remainingCourse((i) => '장소 $i'), isNull);
    final recap = TripRecap(travel, DateTime(2025, 7, 3));
    expect(recap.finished, isTrue);
    expect(recap.visited, 4);
    expect(recap.entries, 2);
    expect(recap.unchecked, 2);
    final next = recap.remainingCourse((i) => '장소 $i')!;
    expect(next.days, hasLength(2));
    expect(next.stops.map((s) => s.name), ['안 간 곳', '안 간 곳']);
    expect(
      next.stops.every((s) => s.time == null && s.place.pin != null),
      isTrue,
    );
    expect(next.title, '부산');
    final checked = ModelTravel(
      id: 1,
      travelName: 'a',
      placeName: 'b',
      lat: 0,
      lng: 0,
      trips: [
        for (final d in travel.trips)
          d.copyWith(places: d.places.take(2).toList()),
      ],
    );
    expect(TripRecap(checked, DateTime(2025, 2, 1)).finished, isTrue);
    final blank = ModelTravel(
      id: 1,
      travelName: 'a',
      placeName: 'b',
      lat: 0,
      lng: 0,
      trips: [
        checked.trips.first,
        checked.trips.last.copyWith(places: []),
      ],
    );
    expect(TripRecap(blank, DateTime(2025, 2, 1)).finished, isFalse);
  });
  test('기념일은 검색 밖에서 먼저, 추천 코스에서는 기록과 예약을 빼고 새 번호를 준다', () {
    final entries = journalMemories([travel], {});
    final sorted = anniversariesFirst(entries, DateTime(2026, 7, 1));
    expect(sorted.first.trip.tripOrder, 1);
    expect(entries.first.trip.tripOrder, 2);
    final copy = storyCourse(travel, sorted, AppLocalizationsKo());
    expect(copy.travelName, '부산');
    expect(copy.startDate, isNull);
    final places = copy.trips.expand((t) => t.places);
    expect(places.map((p) => p.id), [1, 2, 3, 4]);
    expect(
      places.every(
        (p) =>
            !p.visited &&
            p.memo.isEmpty &&
            p.visitTime == null &&
            p.userLabel != '안 간 곳',
      ),
      isTrue,
    );
    expect(
      copy.trips.every(
        (d) => d.journal.isEmpty && d.coverPhotoId == null && d.mood == null,
      ),
      isTrue,
    );
  });
  testWidgets('돌아보기의 한 장짜리 사진은 카드 너비를 쓰고 여러 장이면 옆으로 넘긴다', (t) async {
    t.view.physicalSize = const Size(390, 1500);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final scope = ProviderContainer(
      overrides: [
        // 파일을 열기 전에도 같은 배치를 유지해야 한다.
        photoDirectoryProvider.overrideWith(
          (ref) => Completer<Directory>().future,
        ),
        journalPhotosProvider.overrideWith(
          (ref) async => {
            for (final day in travel.trips)
              day.id: [
                for (var i = 0; i < day.tripOrder; i++)
                  ModelPhoto(
                    id: '${day.id}-$i',
                    tripId: day.id,
                    filePath: '${day.id}-$i.jpg',
                    sortOrder: i,
                    createdAt: '2025-07-01',
                  ),
              ],
          },
        ),
      ],
    );
    addTearDown(scope.dispose);
    scope.read(currentTravelProvider.notifier).select(travel);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: scope,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ScreenStory(travelId: travel.id),
        ),
      ),
    );
    await t.pumpAndSettle();
    final pictures = find.byType(PhotoFileImage);
    expect(find.text('전체 6곳 중 4곳 방문 체크'), findsOneWidget);
    expect(find.text('사진 3장 · 일기 2일'), findsOneWidget);
    expect(find.text('2일차에 사진을 가장 많이 남겼어요'), findsOneWidget);
    expect(find.byKey(const ValueKey('story-next')), findsOneWidget);
    expect(pictures, findsNWidgets(3));
    expect(t.getSize(pictures.first).width, greaterThan(280));
    expect(t.getSize(pictures.last).width, 220);
  });
  testWidgets('여행 기록에는 일기가 보이고 공유 글에는 체크한 곳의 길찾기만 보인다', (t) async {
    final scope = ProviderContainer(
      overrides: [
        journalPhotosProvider.overrideWith((ref) async => {}),
        mapRetryProvider(true).overrideWith((_) => () async {}),
      ],
    );
    addTearDown(scope.dispose);
    scope.read(currentTravelProvider.notifier).select(travel);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: scope,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ScreenStory(travelId: travel.id),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('1 일기'), findsOneWidget);
    expect(find.textContaining('안 간 곳'), findsNothing);
    await t.tap(find.byKey(const ValueKey('story-map-10')));
    await t.pumpAndSettle();
    expect(
      t.widget<PinRouteSketch>(find.byType(PinRouteSketch)).points,
      hasLength(2),
    );
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('story-share')));
    await t.pumpAndSettle();
    final shared = t
        .widget<SelectableText>(
          find.byKey(const ValueKey('share-preview-text')),
        )
        .data!;
    expect(readSharedCourse(shared).stops, hasLength(4));
    expect('https://map.kakao.com/link/to/'.allMatches(shared), hasLength(4));
    for (final term in ['일기', '안 간 곳', '비밀', '개인', '11:00', '2025']) {
      expect(shared, isNot(contains(term)));
    }
    expect(RegExp(r'https?://').allMatches(shared), hasLength(4));
  });
}
