import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pj_trip/components/ui/bot_sheet_find_trip.dart';
import 'package:pj_trip/components/ui/day_choice_chips.dart';
import 'package:pj_trip/components/ui/photo/photo_file_image.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_photo.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_journal_album.dart';
import 'package:pj_trip/store/journal_memories.dart';
import 'package:pj_trip/store/pods_photo.dart'
    show
        photoDirectoryProvider,
        dayPhotosProvider,
        dayPhotoDraftsProvider,
        dayUnsavedPhotosProvider;
import 'package:pj_trip/store/pods_travel.dart';
import 'package:pj_trip/utils/trip_label.dart';

const _entry = ModelTrip(
  id: 1,
  travelId: 1,
  tripOrder: 1,
  tripName: '',
  mood: 'happy',
  journal: '바다에서 만난\n첫 일출',
  coverPhotoId: 'second',
  places: [
    ModelPlace(
      id: 1,
      tripId: 1,
      placeOrder: 0,
      provider: PlaceProvider.unlinked,
      userLabel: '광안리',
      visited: true,
      memo: '개인 메모',
    ),
    ModelPlace(
      id: 2,
      tripId: 1,
      placeOrder: 1,
      provider: PlaceProvider.unlinked,
      userLabel: '못 간 식당',
    ),
  ],
);

const _empty = ModelTrip(id: 2, travelId: 1, tripOrder: 2, tripName: '');

ModelTravel _travel(List<ModelTrip> days, {DateTime? start}) => ModelTravel(
  id: 1,
  travelName: '여름휴가',
  placeName: '부산',
  lat: 35,
  lng: 129,
  startDate: start,
  trips: days,
);

Future<void> _open(
  WidgetTester tester,
  List<ModelTravel> travels, {
  bool narrow = false,
  Future<Map<int, List<ModelPhoto>>> Function()? loadPhotos,
}) async {
  tester.view.physicalSize = narrow
      ? const Size(320, 568)
      : const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        travelListProvider.overrideWith((_) async => travels),
        journalPhotosProvider.overrideWith(
          (_) async => loadPhotos == null
              ? const <int, List<ModelPhoto>>{}
              : await loadPhotos(),
        ),
        // 실제 파일을 열지 않고도 목록이 선택한 표지 경로를 확인한다.
        photoDirectoryProvider.overrideWith(
          (_) => Completer<Directory>().future,
        ),
        for (final day in travels.expand((travel) => travel.trips)) ...[
          dayPhotosProvider(day.id).overrideWith((_) async => const []),
          dayPhotoDraftsProvider(day.id).overrideWith((_) async => const []),
          dayUnsavedPhotosProvider(day.id).overrideWith((_) async => const []),
        ],
      ],
      child: MaterialApp(
        locale: Locale(narrow ? 'en' : 'ko'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: narrow ? AppTheme.darkTheme : AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(narrow ? 1.6 : 1)),
          child: child!,
        ),
        home: const JournalAlbum(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  testWidgets('장소로 검색하면 표지 대신 해당 장소 사진을 보여 주고 바로 연다', (tester) async {
    await _open(
      tester,
      [
        _travel([_entry]),
      ],
      loadPhotos: () async => {
        1: [
          for (final id in ['first', 'second'])
            ModelPhoto(
              id: id,
              tripId: 1,
              filePath: 'photos/$id.jpg',
              sortOrder: 0,
              createdAt: '',
              placeId: id == 'first' ? 2 : null,
            ),
        ],
      },
    );
    final picture = find.byType(PhotoFileImage);
    expect(
      tester.widget<PhotoFileImage>(picture).relativePath,
      'photos/second.jpg',
    );
    await tester.enterText(find.byType(TextField).first, '못 간 식당');
    await tester.pumpAndSettle();
    expect(
      tester.widget<PhotoFileImage>(picture).relativePath,
      'photos/first.jpg',
    );
    final photos = find.byKey(const ValueKey('album-photos-1'));
    await tester.ensureVisible(photos);
    await tester.pumpAndSettle();
    await tester.tap(photos);
    await tester.pumpAndSettle();
    expect(find.text('1일차 · 1/1'), findsOneWidget);
    expect(find.text('못 간 식당 · 변경'), findsOneWidget);
    expect(_entry.places.last.visited, isFalse);
  });

  testWidgets('대표 사진과 기분, 방문한 장소, 기념일을 보여 주고 기록이 없는 날은 숨긴다', (tester) async {
    final today = DateTime.now();
    final previous = DateTime(today.year - 4, today.month, today.day);
    await _open(
      tester,
      [
        _travel([_entry, _empty], start: previous),
      ],
      loadPhotos: () async => {
        1: [
          for (final id in ['first', 'second'])
            ModelPhoto(
              id: id,
              tripId: 1,
              filePath: 'photos/$id.jpg',
              sortOrder: 0,
              createdAt: '',
            ),
        ],
      },
    );
    final cover = tester.widget<PhotoFileImage>(find.byType(PhotoFileImage));
    expect(cover.relativePath, 'photos/second.jpg');
    expect(find.text('4년 전 오늘'), findsOneWidget);
    expect(
      find.text('${formatFullDate(previous, 'ko')} · 1일차'),
      findsOneWidget,
    );
    expect(find.text('여름휴가'), findsOneWidget);
    expect(find.text('행복해요'), findsOneWidget);
    expect(find.text('바다에서 만난 첫 일출'), findsOneWidget);
    expect(find.text('광안리'), findsOneWidget);
    expect(find.text('못 간 식당'), findsNothing);
    expect(find.textContaining('개인 메모'), findsNothing);
  });

  testWidgets('검색은 입력 즉시 반영되고 검색어를 지우면 모든 기록이 돌아온다', (tester) async {
    await _open(tester, [
      _travel([
        _entry,
        const ModelTrip(
          id: 2,
          travelId: 1,
          tripOrder: 2,
          tripName: '',
          journal: '밤 산책',
        ),
      ]),
    ]);
    final input = find.byType(TextField);
    expect(find.text('밤 산책'), findsOneWidget);
    await tester.enterText(input, '광안리');
    await tester.pumpAndSettle();
    expect(find.text('밤 산책'), findsNothing);
    expect(find.text('바다에서 만난 첫 일출'), findsOneWidget);
    await tester.enterText(input, '못 간 식당');
    await tester.pumpAndSettle();
    expect(find.text('일치하는 기록이 없어요.'), findsOneWidget);
    final clear = MaterialLocalizations.of(
      tester.element(input),
    ).clearButtonTooltip;
    await tester.tap(find.byTooltip(clear));
    await tester.pumpAndSettle();
    expect(find.text('여름휴가'), findsNWidgets(2));
  });

  testWidgets('기록이 없으면 저장한 여행을 고르는 시트를 연다', (tester) async {
    await _open(tester, [
      _travel([_empty]),
    ]);
    expect(find.text('아직 남긴 기록이 없어요.'), findsOneWidget);
    await tester.tap(find.text('어느 여행을 기록할까요?'));
    await tester.pumpAndSettle();
    expect(find.byType(BotSheetFindTrip), findsOneWidget);
    expect(find.text('여름휴가'), findsOneWidget);
  });

  testWidgets('기록을 누르면 해당 여행에서 선택한 일차가 열린다', (tester) async {
    await _open(tester, [
      _travel([
        _entry,
        const ModelTrip(
          id: 2,
          travelId: 1,
          tripOrder: 2,
          tripName: '',
          journal: '둘째 날 오후',
        ),
      ]),
    ]);
    await tester.tap(find.text('둘째 날 오후'));
    await tester.pumpAndSettle();
    final chips = tester.widget<DayChoiceChips>(find.byType(DayChoiceChips));
    expect(chips.selectedTripId, 2);
    expect(find.text('둘째 날 오후'), findsOneWidget);
  });

  testWidgets('여행이 하나도 없을 때는 새 여행을 만들 수 있다', (tester) async {
    await _open(tester, []);
    expect(find.text('여행 만들기'), findsOneWidget);
    expect(find.text('어느 여행을 기록할까요?'), findsNothing);
  });

  testWidgets('사진 정보를 읽지 못하면 다시 시도할 수 있다', (tester) async {
    var attempts = 0;
    await _open(
      tester,
      [
        _travel([_entry]),
      ],
      loadPhotos: () async {
        if (++attempts == 1) throw StateError('load failed');
        return {};
      },
    );
    expect(find.text('기록을 불러오지 못했어요.'), findsOneWidget);
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('여름휴가'), findsOneWidget);
    expect(attempts, 2);
  });

  testWidgets('작은 화면에서 영어와 큰 글씨를 함께 사용해도 방문 기록을 볼 수 있다', (tester) async {
    await _open(tester, [
      _travel([_entry]),
    ], narrow: true);
    await tester.ensureVisible(find.text('광안리'));
    await tester.pumpAndSettle();
    expect(find.text('Happy'), findsOneWidget);
    expect(find.text('1 visited'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
