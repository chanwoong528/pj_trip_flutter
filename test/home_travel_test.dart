import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pj_trip/components/ui/start_date_field.dart';
import 'package:pj_trip/components/ui/travel_card.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_travel.dart';
import 'package:pj_trip/db/model/model_trip.dart';
import 'package:pj_trip/db/travel_repository.dart';
import 'package:pj_trip/domain/place_candidate.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/screens/screen_travel.dart';

const _busan = PlaceCandidate(
  title: '부산광역시',
  address: '대한민국',
  lat: 35.1796,
  lng: 129.0756,
);

Widget _app(Widget child, {double textScale = 1}) {
  return MaterialApp(
    locale: const Locale('ko'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: app!,
    ),
    home: Scaffold(body: child),
  );
}

/// 여행 만들기 폼을 스크롤 가능한 부모 안에 띄우고, 제출된 기간을 기록한다.
class _FormHarness extends StatefulWidget {
  const _FormHarness({required this.onSubmitted});

  final void Function(String name, int dayCount) onSubmitted;

  @override
  State<_FormHarness> createState() => _FormHarnessState();
}

class _FormHarnessState extends State<_FormHarness> {
  final nameController = TextEditingController(text: _busan.title);
  int dayCount = defaultTripDays;
  DateTime? startDate;

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: TravelCreateForm(
        destination: _busan,
        nameController: nameController,
        onNameChanged: (_) {},
        dayCount: dayCount,
        onDayCountChanged: (count) => setState(() => dayCount = count),
        startDate: startDate,
        onStartDateChanged: (date) => setState(() => startDate = date),
        isSaving: false,
        onSubmit: () => widget.onSubmitted(nameController.text, dayCount),
      ),
    );
  }
}

ModelTravel _travel({
  required String travelName,
  DateTime? startDate,
  int dayCount = 3,
}) {
  return ModelTravel(
    id: 1,
    travelName: travelName,
    placeName: '부산광역시',
    lat: _busan.lat,
    lng: _busan.lng,
    startDate: startDate,
    trips: [
      for (int order = 1; order <= dayCount; order++)
        ModelTrip(
          id: order,
          travelId: 1,
          tripName: 'Day $order',
          tripOrder: order,
          places: order == 1
              ? const [
                  ModelPlace(
                    id: 1,
                    tripId: 1,
                    placeOrder: 0,
                    provider: PlaceProvider.unlinked,
                  ),
                  ModelPlace(
                    id: 2,
                    tripId: 1,
                    placeOrder: 1,
                    provider: PlaceProvider.unlinked,
                  ),
                ]
              : const [],
        ),
    ],
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  testWidgets('예전 여행과 먼 미래 여행도 기존 시작일로 달력을 열 수 있다', (tester) async {
    final year = DateTime.now().year;
    for (final date in [DateTime(year - 5, 2, 10), DateTime(year + 7, 8, 2)]) {
      await tester.pumpWidget(
        _app(StartDateField(date: date, onChanged: (_) {})),
      );
      await tester.tap(find.byType(StartDateField));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester
            .widget<DatePickerDialog>(find.byType(DatePickerDialog))
            .initialDate,
        date,
      );
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
    }
  });

  group('TravelCreateForm (B2 기간 기본값·스테퍼)', () {
    testWidgets('기간은 1일로 시작하고, 건드리지 않아도 1일로 만든다', (tester) async {
      int? submittedDays;
      await tester.pumpWidget(
        _app(_FormHarness(onSubmitted: (_, days) => submittedDays = days)),
      );

      expect(defaultTripDays, 1);
      expect(find.text('1일'), findsOneWidget);
      await tester.tap(find.text('여행 만들기'));
      await tester.pump();

      expect(submittedDays, 1);
    });

    testWidgets('최소 1일에서는 줄일 수 없고, 늘리면 바로 반영된다', (tester) async {
      await tester.pumpWidget(_app(_FormHarness(onSubmitted: (_, _) {})));

      final decrease = find.widgetWithIcon(IconButton, Icons.remove_rounded);
      final increase = find.widgetWithIcon(IconButton, Icons.add_rounded);
      expect(tester.widget<IconButton>(decrease).onPressed, isNull);

      await tester.tap(increase);
      await tester.pump();
      expect(find.text('2일'), findsOneWidget);
      expect(tester.widget<IconButton>(decrease).onPressed, isNotNull);

      await tester.tap(decrease);
      await tester.pump();
      expect(find.text('1일'), findsOneWidget);
    });

    testWidgets('최대 일수에서는 더 늘릴 수 없다', (tester) async {
      await tester.pumpWidget(_app(_FormHarness(onSubmitted: (_, _) {})));

      for (int day = defaultTripDays; day < maxTripDays; day++) {
        await tester.tap(find.byTooltip('하루 늘리기'));
        await tester.pump();
      }

      expect(find.text('$maxTripDays일'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.add_rounded),
            )
            .onPressed,
        isNull,
      );
    });

    testWidgets('예전 빈칸 오류 문구 없이, 시작일은 접힌 채 시작한다', (tester) async {
      await tester.pumpWidget(_app(_FormHarness(onSubmitted: (_, _) {})));

      expect(find.textContaining('기간을 입력'), findsNothing);
      expect(find.text('시작일 정하기 (선택)'), findsOneWidget);
      expect(find.text('시작일 (선택)'), findsNothing);

      await tester.tap(find.text('시작일 정하기 (선택)'));
      await tester.pump();
      expect(find.text('시작일 (선택)'), findsOneWidget);
    });
  });

  testWidgets('TravelCreateForm (B1): 좁은 높이·큰 글씨에서도 넘치지 않고 만들기 버튼까지 스크롤된다', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 300) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    int? submittedDays;
    await tester.pumpWidget(
      _app(
        _FormHarness(onSubmitted: (_, days) => submittedDays = days),
        textScale: 1.5,
      ),
    );

    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('여행 만들기'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('여행 만들기'));
    await tester.pump();
    expect(submittedDays, 1);
  });

  group('TravelCard (B5)', () {
    testWidgets('출발 당일과 여행 중인 일차, 지난 여행을 구별한다', (tester) async {
      final now = DateTime.now();
      for (final (elapsed, stamp) in [
        (-1, 'D-1'),
        (0, 'D-DAY'),
        (1, 'DAY 02'),
        (2, 'DAY 03'),
        (3, 'DONE'),
      ]) {
        final start = DateTime(now.year, now.month, now.day - elapsed);
        final travel = _travel(travelName: '부산 여행', startDate: start);
        await tester.pumpWidget(
          _app(
            TravelCard(
              travel: travel,
              onTap: () {},
              onEdit: () {},
              onDelete: (_) {},
              onShare: (_) {},
            ),
          ),
        );
        expect(find.text(stamp), findsOneWidget);
        if (elapsed == 1) {
          expect(travel.dayIndexOn(now), 1);
          expect(find.bySemanticsLabel(RegExp('2일차')), findsOneWidget);
        }
      }
    });

    testWidgets('이름과 여행지가 같으면 한 번만, 기간·장소 수를 보여 준다', (tester) async {
      await tester.pumpWidget(
        _app(
          TravelCard(
            travel: _travel(travelName: '부산광역시'),
            onTap: () {},
            onEdit: () {},
            onDelete: (_) {},
            onShare: (_) {},
          ),
        ),
      );

      expect(find.text('부산광역시'), findsOneWidget);
      // 티켓 아래 DAYS / STOPS 칸.
      expect(find.text('3일'), findsOneWidget);
      expect(find.text('2곳'), findsOneWidget);
    });

    testWidgets('시작일이 있으면 날짜 범위를 보여 준다', (tester) async {
      await tester.pumpWidget(
        _app(
          TravelCard(
            travel: _travel(
              travelName: '부산 여행',
              startDate: DateTime(2030, 3, 14),
            ),
            onTap: () {},
            onEdit: () {},
            onDelete: (_) {},
            onShare: (_) {},
          ),
        ),
      );

      expect(find.text('부산 여행'), findsOneWidget);
      expect(find.text('부산광역시'), findsOneWidget);
      expect(find.textContaining('2030년 3월 14일 – 16일'), findsOneWidget);
      expect(find.text('2곳'), findsOneWidget);
    });

    testWidgets('⋯ 메뉴에서 열기·수정·공유·삭제를 고를 수 있고, 카드는 버튼으로 읽힌다', (tester) async {
      final calls = <String>[];
      await tester.pumpWidget(
        _app(
          TravelCard(
            travel: _travel(travelName: '부산 여행'),
            onTap: () => calls.add('open'),
            onEdit: () => calls.add('edit'),
            onDelete: (_) => calls.add('delete'),
            onShare: (_) => calls.add('share'),
          ),
        ),
      );

      final semantics = tester.getSemantics(
        find.bySemanticsLabel(RegExp('부산 여행')),
      );
      expect(semantics.flagsCollection.isButton, isTrue);
      expect(
        semantics,
        isSemantics(isButton: true, hasTapAction: true),
        reason: '스크린 리더에서 카드를 바로 열 수 있다',
      );
      tester.semantics.tap(find.semantics.byLabel(RegExp('부산 여행')));
      await tester.pump();
      expect(calls, ['open']);
      calls.clear();

      for (final (label, call) in [
        ('열기', 'open'),
        ('여행 정보 수정', 'edit'),
        ('공유', 'share'),
        ('삭제', 'delete'),
      ]) {
        await tester.tap(find.byTooltip('더보기'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        expect(calls.last, call);
      }
      expect(calls, ['open', 'edit', 'share', 'delete']);
    });

    testWidgets('공유 쪽으로 밀면 아래 조각이 절취선에서 꺾여 벌어지고, 삭제 쪽으로 밀면 그대로다', (
      tester,
    ) async {
      // 아래 조각의 기울기(0이면 붙어 있음). 오른쪽 위를 축으로 돈다.
      double stubTilt() {
        final transform = tester.widget<Transform>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Transform && widget.alignment == Alignment.topRight,
          ),
        );
        return transform.transform.entry(1, 0);
      }

      await tester.pumpWidget(
        _app(
          TravelCard(
            travel: _travel(travelName: '부산광역시'),
            onTap: () {},
            onEdit: () {},
            onDelete: (_) {},
            onShare: (_) {},
          ),
        ),
      );
      expect(stubTilt(), 0);

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(TravelCard)),
      );
      await gesture.moveBy(const Offset(20, 0));
      await gesture.moveBy(const Offset(80, 0));
      await tester.pump();
      // 반시계 회전이라 sin 성분이 음수다(왼쪽이 내려감).
      expect(stubTilt(), lessThan(0));
      await gesture.moveBy(const Offset(-200, 0));
      await tester.pump();
      expect(stubTilt(), 0);
      await gesture.up();
      await tester.pumpAndSettle();
    });
  });
}
