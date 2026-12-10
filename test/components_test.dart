import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/components/ui/bot_sheet_place_detail.dart';
import 'package:pj_trip/components/ui/bot_sheet_save_place.dart';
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
  testWidgets('ListPlaces: 빈 목록 안내와 탭·삭제 콜백', (tester) async {
    await tester.pumpWidget(
      _app(
        ListPlaces(
          places: const [],
          onTapPlace: (_) {},
          onRemovePlace: (_) {},
          onReorder: (_, _) {},
        ),
      ),
    );
    expect(find.text('아직 추가된 장소가 없습니다'), findsOneWidget);

    final tapped = <int>[];
    final removed = <int>[];
    await tester.pumpWidget(
      _app(
        ListPlaces(
          places: [_viewA, _viewB, _viewC],
          onTapPlace: (view) => tapped.add(view.place.id),
          onRemovePlace: (view) => removed.add(view.place.id),
          onReorder: (_, _) {},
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
    await tester.tap(find.byTooltip('삭제').first);
    expect(tapped, [2]);
    expect(removed, [1]);
  });

  testWidgets('ListPlaces: 오프라인이면 "장소 N"과 오프라인 칩', (tester) async {
    await tester.pumpWidget(
      _app(
        ListPlaces(
          places: const [_viewOffline],
          onTapPlace: (_) {},
          onRemovePlace: (_) {},
          onReorder: (_, _) {},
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
                onSubmit: (edit) => submitted = edit,
                onDelete: () {},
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
                onSave: (label) async => savedLabel = label,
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

    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(savedLabel, isNull, reason: '빈칸이면 이름 없이 저장한다');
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
                onSave: (_) async => fail('must not save'),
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

    expect(find.text('저장'), findsNothing);
    expect(find.textContaining('직접 핀 찍기로 저장하세요'), findsOneWidget);
    await tester.tap(find.text('직접 핀 찍기'));
    await tester.pumpAndSettle();
    expect(manualPinOpened, isTrue);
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
}
