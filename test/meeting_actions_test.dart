import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/components/ui/bot_sheet_place_detail.dart';
import 'package:pj_trip/components/ui/bot_sheet_place_quick.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/domain/place_view.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/services/place_resolver/place_resolver.dart';

const _view = PlaceView(
  place: ModelPlace(
    id: 12,
    tripId: 1,
    placeOrder: 0,
    provider: PlaceProvider.kakao,
    providerPlaceId: '123',
    userLabel: '서울역 1번 출구',
    visitTime: '09:30',
  ),
  order: 1,
  resolution: Offline(),
);

Future<void> _open(WidgetTester tester, Widget sheet) async {
  tester.view.physicalSize = const Size(360, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              enableDrag: false,
              builder: (_) => sheet,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Widget _detail({VoidCallback? onMeeting, Completer<void>? categorySave}) {
  return BotSheetPlaceDetail(
    view: _view,
    trips: const [ModelTrip(id: 1, travelId: 2, tripName: '서울', tripOrder: 1)],
    tripLabelOf: (trip) => '${trip.tripOrder}일차',
    onSubmit: (_) async {},
    onDelete: () async {},
    onSaveCategory: (_) => categorySave?.future ?? Future<void>.value(),
    onDirections: () {},
    onMeeting: onMeeting,
  );
}

void main() {
  testWidgets('마커에서 집합 공지를 열어도 빠른 동작 시트가 남는다', (tester) async {
    var meetings = 0;
    var details = 0;
    await _open(
      tester,
      BotSheetPlaceQuick(
        view: _view,
        onShowDetail: () => details++,
        onMeeting: () => meetings++,
      ),
    );

    await tester.tap(find.text('집합 공지'));
    await tester.pumpAndSettle();
    expect(meetings, 1);
    expect(details, 0);
    await tester.tap(find.text('자세히 보기'));
    expect(details, 1);
  });

  testWidgets('장소 상세에서 변경을 되돌리면 집합 공지를 다시 열 수 있다', (tester) async {
    var meetings = 0;
    await _open(tester, _detail(onMeeting: () => meetings++));
    final button = find.widgetWithText(FilledButton, '집합 공지');
    final l10n = AppLocalizations.of(tester.element(button));
    final name = find.byType(TextField).first;
    await tester.enterText(name, '서울역 2번 출구');
    await tester.pumpAndSettle();
    expect(find.text(l10n.meetingSaveFirst), findsOneWidget);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.enterText(name, _view.place.userLabel!);
    await tester.pumpAndSettle();
    expect(find.text(l10n.meetingSaveFirst), findsNothing);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(meetings, 1);
    expect(find.byType(BotSheetPlaceDetail), findsOneWidget);
  });

  testWidgets('분류 저장 중에는 편집 내용이 없어도 집합 공지를 잠근다', (tester) async {
    final saving = Completer<void>();
    await _open(tester, _detail(onMeeting: () {}, categorySave: saving));
    final button = find.widgetWithText(FilledButton, '집합 공지');
    await tester.tap(find.text('자동 · 기타'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('먹거리'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    saving.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
  });

  testWidgets('집합 공지 동작을 제공하지 않으면 버튼과 안내를 숨긴다', (tester) async {
    await _open(tester, _detail());
    await tester.enterText(find.byType(TextField).last, '개인 메모');
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(
      tester.element(find.byType(BotSheetPlaceDetail)),
    );
    expect(find.text(l10n.meetingAction), findsNothing);
    expect(find.text(l10n.meetingSaveFirst), findsNothing);
  });
}
