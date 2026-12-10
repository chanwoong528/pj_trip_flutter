import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/components/ui/bot_sheet_place_detail.dart';
import 'package:pj_trip/components/ui/bot_sheet_save_place.dart';
import 'package:pj_trip/components/ui/day_choice_chips.dart';
import 'package:pj_trip/components/ui/dialog_edit_travel.dart';
import 'package:pj_trip/components/ui/list/list_places.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';

const _placeA = ModelPlace(
  id: 1,
  tripId: 10,
  placeOrder: 0,
  provider: PlaceProvider.google,
  providerPlaceId: 'g-tower',
  userLabel: '도쿄 타워',
  memo: '전망대',
  visitTime: '10:00',
);
const _placeB = ModelPlace(
  id: 2,
  tripId: 10,
  placeOrder: 1,
  provider: PlaceProvider.google,
  providerPlaceId: 'g-sensoji',
);
const _placeC = ModelPlace(
  id: 3,
  tripId: 10,
  placeOrder: 2,
  provider: PlaceProvider.unlinked,
);

final _viewA = PlaceView(place: _placeA, order: 1, resolution: null);
final _viewB = PlaceView(
  place: _placeB,
  order: 2,
  resolution: Resolved(
    ResolvedPlace(title: '센소지', address: '다이토구', fetchedAt: DateTime(2026)),
  ),
);
final _viewAResolved = PlaceView(
  place: _placeA,
  order: 1,
  resolution: Resolved(
    ResolvedPlace(
      title: 'Tokyo Tower',
      address: 'Minato',
      fetchedAt: DateTime(2026),
    ),
  ),
);
const _viewOffline = PlaceView(place: _placeB, order: 2, resolution: Offline());
const _viewC = PlaceView(place: _placeC, order: 3, resolution: Unlinked());
const _trips = [
  ModelTrip(id: 10, travelId: 1, tripName: 'Day 1', tripOrder: 1),
  ModelTrip(id: 11, travelId: 1, tripName: 'Day 2', tripOrder: 2),
];

Widget _app(Widget child) {
  return MaterialApp(
    locale: const Locale('ko'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('ListPlaces: 빈 일차는 검색·직접 핀 버튼, 행에는 삭제 버튼이 없다(A1·A8)', (
    tester,
  ) async {
    var searchOpened = 0;
    var manualPinOpened = 0;
    await tester.pumpWidget(
      _app(
        ListPlaces(
          places: const [],
          onTapPlace: (_) {},
          onReorder: (_, _) {},
          onSearchPlace: () => searchOpened++,
          onManualPin: () => manualPinOpened++,
        ),
      ),
    );
    expect(find.text('아직 담은 장소가 없어요'), findsOneWidget);
    await tester.tap(find.text('장소 검색'));
    await tester.tap(find.text('지도에서 직접 찍기'));
    expect(searchOpened, 1);
    expect(manualPinOpened, 1);

    final tapped = <int>[];
    await tester.pumpWidget(
      _app(
        ListPlaces(
          places: [_viewA, _viewB, _viewC],
          onTapPlace: (view) => tapped.add(view.place.id),
          onReorder: (_, _) {},
          onSearchPlace: () {},
          onManualPin: () {},
        ),
      ),
    );

    // 제목: 사용자 이름 → 실시간 상호 → "장소 N".
    expect(find.text('도쿄 타워'), findsOneWidget);
    expect(find.text('센소지'), findsOneWidget);
    expect(find.text('장소 3'), findsOneWidget);
    // 시간·메모가 있으면 그것을, 없으면 실시간 주소를 보조 줄에 보여준다.
    expect(find.text('10:00 · 전망대'), findsOneWidget);
    expect(find.text('다이토구'), findsOneWidget);
    // 연결 안 된 장소는 다시 연결하라고 안내한다.
    expect(find.text('위치를 다시 연결해 주세요'), findsOneWidget);
    expect(find.text('연결 안 됨'), findsOneWidget);

    await tester.tap(find.text('센소지'));
    expect(tapped, [2]);
    expect(find.byTooltip('삭제'), findsNothing, reason: '목록에서 바로 지우지 않는다');
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
    expect(
      find.bySemanticsLabel('도쿄 타워 순서 바꾸기'),
      findsOneWidget,
      reason: '정렬 손잡이에 낭독 이름이 있다(A11)',
    );
  });

  testWidgets('ListPlaces: 오프라인이면 "장소 N"과 오프라인 칩', (tester) async {
    await tester.pumpWidget(
      _app(
        ListPlaces(
          places: const [_viewOffline],
          onTapPlace: (_) {},
          onReorder: (_, _) {},
          onSearchPlace: () {},
          onManualPin: () {},
        ),
      ),
    );

    expect(find.text('장소 2'), findsOneWidget);
    expect(find.text('오프라인'), findsOneWidget);
  });

  testWidgets('BotSheetPlaceDetail: 메모 수정과 일차 이동을 저장한다', (tester) async {
    PlaceDetailEdit? submitted;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (context) => BotSheetPlaceDetail(
                view: PlaceView(
                  place: _placeA,
                  order: 1,
                  resolution: Resolved(
                    ResolvedPlace(
                      title: 'Tokyo Tower',
                      address: 'Minato City',
                      fetchedAt: DateTime(2026),
                    ),
                  ),
                ),
                trips: _trips,
                tripLabelOf: (trip) => '${trip.tripOrder}일차',
                onSubmit: (edit) async => submitted = edit,
                onDelete: () async {},
                onDirections: () {},
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('도쿄 타워'), findsNWidgets(2), reason: '제목과 이름 입력란');
    expect(
      find.text('Tokyo Tower'),
      findsNWidgets(2),
      reason: '실시간 상호와 이름 칸 placeholder',
    );
    expect(find.text('Minato City'), findsOneWidget, reason: '실시간 주소');
    expect(find.text('10:00'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, '저장'))
          .onPressed,
      isNull,
      reason: '바뀐 것이 없으면 저장할 수 없다',
    );

    await tester.enterText(find.byType(TextField).first, ' 타워 전망대 ');
    await tester.enterText(find.byType(TextField).last, '  예약 완료 ');
    await tester.tap(find.text('1일차'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2일차').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('시간 지우기'));
    await tester.pump();
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();

    expect(submitted!.userLabel, '타워 전망대');
    expect(submitted!.memo, '예약 완료');
    expect(submitted!.tripId, 11);
    expect(submitted!.visitTime, isNull);
    expect(find.text('도쿄 타워'), findsNothing, reason: '저장하면 시트가 닫힌다');
  });

  testWidgets('BotSheetSavePlace: 이름 칸은 비어 있고 상호는 placeholder로만 보인다', (
    tester,
  ) async {
    String? savedLabel = 'unset';
    int? savedTripId;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (context) => BotSheetSavePlace(
                candidate: const PlaceCandidate(
                  title: '해운대해수욕장',
                  address: '부산 해운대구',
                  lat: 35.1587,
                  lng: 129.1604,
                  provider: PlaceProvider.kakao,
                  providerPlaceId: '7942812',
                  userQuery: '해운대',
                ),
                trips: _trips,
                initialTripId: 10,
                tripLabelOf: (trip) => '${trip.tripOrder}일차',
                onSave: (label, tripId) async {
                  savedLabel = label;
                  savedTripId = tripId;
                },
                onDirections: null,
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final labelField = tester.widget<TextField>(find.byType(TextField));
    expect(labelField.controller!.text, isEmpty);
    expect(labelField.decoration!.hintText, '해운대해수욕장');
    expect(
      labelField.focusNode?.hasFocus ?? false,
      isFalse,
      reason: '자동 포커스 없음',
    );
    expect(labelField.decoration!.helperText, '목록·공유 일정에 이 이름이 표시돼요');

    // 저장 대상 일차가 칩과 버튼에 보인다(A4).
    expect(find.text('1일차에 추가'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '2일차'));
    await tester.pump();
    expect(find.text('2일차에 추가'), findsOneWidget);

    await tester.tap(find.text('2일차에 추가'));
    await tester.pumpAndSettle();
    expect(savedLabel, isNull, reason: '빈칸이면 이름 없이 저장한다');
    expect(savedTripId, 11);
  });

  testWidgets('BotSheetSavePlace: 저장할 수 없는 주소 미리보기는 직접 핀 찍기로 안내한다', (
    tester,
  ) async {
    var manualPinOpened = false;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (context) => BotSheetSavePlace(
                candidate: const PlaceCandidate(
                  title: '서울 중구 세종대로 110',
                  address: '',
                  lat: 37.5663,
                  lng: 126.9779,
                ),
                trips: _trips,
                initialTripId: 10,
                tripLabelOf: (trip) => '${trip.tripOrder}일차',
                onSave: (_, _) async => fail('must not save'),
                onDirections: null,
                onManualPin: () => manualPinOpened = true,
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.textContaining('일차에 추가'), findsNothing);
    expect(find.textContaining('직접 핀 찍기로 저장하세요'), findsOneWidget);
    await tester.tap(find.text('직접 핀 찍기'));
    await tester.pumpAndSettle();
    expect(manualPinOpened, isTrue);
  });

  testWidgets('BotSheetPlaceDetail: 삭제는 메뉴에서 확인을 받은 뒤에만 한다(A1)', (
    tester,
  ) async {
    var deleteCount = 0;
    await _openDetailSheet(
      tester,
      onSubmit: (_) async {},
      onDelete: () async => deleteCount++,
    );

    expect(find.byTooltip('삭제'), findsNothing, reason: '바로 지우는 버튼이 없다');
    await tester.tap(find.byTooltip('더보기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();
    expect(find.text('‘도쿄 타워’ 장소를 1일차에서 삭제할까요?'), findsOneWidget);

    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(deleteCount, 0);
    expect(find.byType(BotSheetPlaceDetail), findsOneWidget);

    await tester.tap(find.byTooltip('더보기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, '삭제'));
    await tester.pumpAndSettle();
    expect(deleteCount, 1);
    expect(find.byType(BotSheetPlaceDetail), findsNothing);
  });

  testWidgets('BotSheetPlaceDetail: 저장이 실패하면 입력과 일차를 남기고 닫히지 않는다(A2)', (
    tester,
  ) async {
    var submitCount = 0;
    await _openDetailSheet(
      tester,
      onSubmit: (_) async {
        submitCount++;
        throw StateError('db failed');
      },
      onDelete: () async {},
    );

    await tester.enterText(find.byType(TextField).last, '새 메모');
    await tester.tap(find.text('1일차'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2일차').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, '저장'));
    await tester.pumpAndSettle();

    expect(submitCount, 1);
    expect(find.byType(BotSheetPlaceDetail), findsOneWidget);
    expect(find.text('새 메모'), findsOneWidget);
    expect(find.text('2일차'), findsOneWidget, reason: '고른 일차가 남는다');
    expect(find.text('문제가 발생했습니다. 다시 시도해주세요.'), findsWidgets);
  });

  testWidgets('BotSheetPlaceDetail: 변경이 있으면 닫기 전에 계속 편집/변경 버리기를 묻는다(A2)', (
    tester,
  ) async {
    await _openDetailSheet(
      tester,
      onSubmit: (_) async {},
      onDelete: () async {},
    );

    // 변경이 없으면 그냥 닫힌다.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byType(BotSheetPlaceDetail), findsNothing);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '바뀐 메모');
    await tester.pump();

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('계속 편집'), findsOneWidget);
    await tester.tap(find.text('계속 편집'));
    await tester.pumpAndSettle();
    expect(find.text('바뀐 메모'), findsOneWidget);

    // 아래로 밀어도 묻는다.
    await tester.fling(
      find.byType(BotSheetPlaceDetail),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('변경 버리기'), findsOneWidget);
    await tester.tap(find.text('변경 버리기'));
    await tester.pumpAndSettle();
    expect(find.byType(BotSheetPlaceDetail), findsNothing);
  });

  testWidgets('BotSheetPlaceDetail: 저장 중에는 닫기·편집을 잠그고, 끝난 뒤에만 닫힌다(A2)', (
    tester,
  ) async {
    final saveCompleter = Completer<void>();
    await _openDetailSheet(
      tester,
      onSubmit: (_) => saveCompleter.future,
      onDelete: () async {},
    );

    await tester.enterText(find.byType(TextField).last, '바뀐 메모');
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, '저장'));
    await tester.pump();

    // 바깥을 눌러도 버리기 대화상자가 뜨지 않고 시트가 남는다.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('변경 버리기'), findsNothing);
    expect(find.byType(BotSheetPlaceDetail), findsOneWidget);
    for (final field in tester.widgetList<TextField>(find.byType(TextField))) {
      expect(field.enabled, isFalse, reason: '저장 중에는 편집할 수 없다');
    }
    expect(
      tester
          .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, '저장'))
          .onPressed,
      isNull,
    );

    saveCompleter.complete();
    await tester.pumpAndSettle();
    expect(find.byType(BotSheetPlaceDetail), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('open'), findsOneWidget, reason: '시트만 닫히고 아래 화면은 남는다');
  });

  testWidgets('DayChoiceChips: 선택된 일차가 화면 밖이면 처음부터 보이도록 스크롤한다', (tester) async {
    final manyTrips = [
      for (var order = 1; order <= 30; order++)
        ModelTrip(id: order, travelId: 1, tripName: '', tripOrder: order),
    ];
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: SizedBox(
            width: 320,
            child: DayChoiceChips(
              trips: manyTrips,
              selectedTripId: 30,
              tripLabelOf: (trip) => '${trip.tripOrder}일차',
              onSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('30일차').hitTestable(), findsOneWidget);
    expect(find.text('1일차').hitTestable(), findsNothing);
  });

  testWidgets('BotSheetPlaceDetail: 주 행동은 길찾기, 연결 안 된 장소는 다시 검색해 연결(A9)', (
    tester,
  ) async {
    var relinkCount = 0;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              enableDrag: false,
              builder: (context) => BotSheetPlaceDetail(
                view: _viewC,
                trips: _trips,
                tripLabelOf: (trip) => '${trip.tripOrder}일차',
                onSubmit: (_) async {},
                onDelete: () async {},
                onRelink: () => relinkCount++,
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('길찾기'), findsNothing);
    await tester.tap(find.widgetWithText(ElevatedButton, '다시 검색해 연결'));
    await tester.pumpAndSettle();
    expect(relinkCount, 1);
  });

  testWidgets('DialogEditTravel: 이름이 비면 저장할 수 없다', (tester) async {
    TravelInfoEdit? result;
    const travel = ModelTravel(
      id: 1,
      travelName: '도쿄 여행',
      placeName: '도쿄',
      lat: 35.6895,
      lng: 139.6917,
    );
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showDialog<TravelInfoEdit>(
              context: context,
              builder: (context) => const DialogEditTravel(travel: travel),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(find.byType(DialogEditTravel), findsOneWidget);

    await tester.enterText(find.byType(TextField), '봄 도쿄');
    await tester.pump();
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(result!.travelName, '봄 도쿄');
    expect(result!.startDate, isNull);
  });
  testWidgets('DialogEditTravel: 저장이 실패하면 입력값을 남기고 다시 시도할 수 있다', (
    tester,
  ) async {
    var attempt = 0;
    final submitted = <String>[];
    TravelInfoEdit? result;
    const travel = ModelTravel(
      id: 1,
      travelName: '도쿄 여행',
      placeName: '도쿄',
      lat: 35.6895,
      lng: 139.6917,
    );
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showDialog<TravelInfoEdit>(
              context: context,
              builder: (context) => DialogEditTravel(
                travel: travel,
                onSubmit: (edit) async {
                  submitted.add(edit.travelName);
                  attempt++;
                  if (attempt == 1) throw StateError('db failed');
                },
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '봄 도쿄');
    await tester.pump();
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();

    expect(
      find.byType(DialogEditTravel),
      findsOneWidget,
      reason: '실패하면 닫히지 않는다',
    );
    expect(find.text('봄 도쿄'), findsOneWidget, reason: '입력값이 남는다');
    expect(find.text('문제가 발생했습니다. 다시 시도해주세요.'), findsOneWidget);
    expect(result, isNull);

    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(submitted, ['봄 도쿄', '봄 도쿄']);
    expect(find.byType(DialogEditTravel), findsNothing);
    expect(result!.travelName, '봄 도쿄');
  });
}

Future<void> _openDetailSheet(
  WidgetTester tester, {
  required Future<void> Function(PlaceDetailEdit edit) onSubmit,
  required Future<void> Function() onDelete,
}) async {
  await tester.pumpWidget(
    _app(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            enableDrag: false,
            builder: (context) => BotSheetPlaceDetail(
              view: _viewAResolved,
              trips: _trips,
              tripLabelOf: (trip) => '${trip.tripOrder}일차',
              onSubmit: onSubmit,
              onDelete: onDelete,
              onDirections: () {},
            ),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}
