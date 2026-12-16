import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/components/ui/bot_sheet_departure.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/domain/departure.dart';
import 'package:pj_trip/domain/place_provider.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';

void main() {
  test('저장된 두 시각과 직접 입력한 이동 시간으로만 계산하고 다음 약속과의 충돌을 표시한다', () {
    Departure? check(
      int travel, {
      String appointment = '17:00',
      int buffer = 10,
    }) => calculateDeparture(
      appointment: appointment,
      travelMinutes: travel,
      bufferMinutes: buffer,
      previousAppointment: '12:00',
    );
    expect(check(35), (clock: '16:15', previousDay: false, freeMinutes: 255));
    expect(check(290)!.freeMinutes, 0);
    expect(check(295)!.freeMinutes, -5);
    expect(check(35, appointment: '00:30')!.clock, '23:45');
    expect(check(35, appointment: '00:30')!.previousDay, isTrue);
    expect(check(20, appointment: '00:30')!.previousDay, isFalse);
    expect(check(1430)!.previousDay, isTrue);
    expect(check(1431), isNull);
    expect(check(-1), isNull);
    expect(check(1, buffer: -1), isNull);
    expect(check(1, appointment: '24:00'), isNull);
    expect(check(0), isNull);
  });

  testWidgets('출발 안내는 긴 이름·작은 화면·영문 큰 글씨·키보드에서도 계산된다', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (ctx, child) => MediaQuery(
          data: MediaQuery.of(
            ctx,
          ).copyWith(textScaler: TextScaler.linear(1.65)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (ctx) => TextButton(
              onPressed: () => showDepartureSheet(
                ctx,
                stops: [
                  ModelPlace(
                    id: 1,
                    tripId: 1,
                    placeOrder: 0,
                    provider: PlaceProvider.google,
                    providerPlaceId: 'abcd',
                    userLabel: 'Long station name ' * 5,
                    visitTime: '00:15',
                  ),
                ],
                target: 0,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('leave-directions')), findsOneWidget);
    expect(find.byKey(const ValueKey('leave-result')), findsNothing);
    const key = ValueKey('leave-minutes');
    final field = find.byKey(key);
    await t.ensureVisible(field);
    await t.enterText(field, '30');
    t.view.viewInsets = const FakeViewPadding(bottom: 240);
    await t.pumpAndSettle();
    final result = find.byKey(const ValueKey('leave-result'));
    await t.ensureVisible(result);
    await t.pumpAndSettle();
    expect(t.widget<Text>(result).data, 'Leave by 23:35 the day before');
    expect(t.takeException(), isNull);
    await t.enterText(field, '0');
    await t.pumpAndSettle();
    expect(result, findsNothing);
    expect(t.takeException(), isNull);
  });
}
