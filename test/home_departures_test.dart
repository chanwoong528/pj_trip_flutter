import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pj_trip/components/ui/home_departures.dart';
import 'package:pj_trip/components/ui/ticket_shape.dart';
import 'package:pj_trip/constant/app_theme.dart';
import 'package:pj_trip/constant/constant.dart';
import 'package:pj_trip/l10n/gen/app_localizations.dart';
import 'package:pj_trip/utils/city_code.dart';

Widget _app(
  Widget child, {
  Locale locale = const Locale('ko'),
  double textScale = 1,
  ThemeData? theme,
}) {
  return MaterialApp(
    locale: locale,
    theme: theme,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: app!,
    ),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  test('대표 도시: 해외 6곳(사진) 다음 국내 6곳, 사진 파일이 실제로 있다', () {
    expect(representativeCities.map((city) => city.name), [
      '서울',
      '도쿄',
      '뉴욕',
      '런던',
      '파리',
      '다낭',
      '제주',
      '부산',
      '강릉',
      '경주',
      '여수',
      '전주',
    ]);
    for (final city in representativeCities.take(6)) {
      expect(File(city.image!).existsSync(), isTrue, reason: city.name);
    }
    for (final city in representativeCities.skip(6)) {
      // 대한민국 본토·제주 범위 안의 좌표.
      expect(city.lat, inInclusiveRange(33, 39), reason: city.name);
      expect(city.lng, inInclusiveRange(124, 132), reason: city.name);
    }
  });

  test('도시 코드: city_code 규칙(표 또는 영문 앞 3글자)과 일치', () {
    final codes = {
      for (final city in representativeCities)
        city.name: cityCodeOf(city.name, englishName: city.englishName),
    };
    expect(codes, {
      '서울': 'SEL',
      '도쿄': 'TYO',
      '뉴욕': 'NYC',
      '런던': 'LON',
      '파리': 'PAR',
      '다낭': 'DAD',
      '제주': 'CJU',
      '부산': 'PUS',
      '강릉': 'KAG',
      '경주': 'GYE',
      '여수': 'RSU',
      '전주': 'JEO',
    });
  });

  test('needsEuroParticle: 받침(ㄹ 제외)이 있으면 으로', () {
    expect(needsEuroParticle('부산'), isTrue);
    expect(needsEuroParticle('강릉'), isTrue);
    expect(needsEuroParticle('제주'), isFalse);
    expect(needsEuroParticle('서울'), isFalse);
    expect(needsEuroParticle('Jeju'), isFalse);
    expect(needsEuroParticle(''), isFalse);
  });

  testWidgets('티켓마다 도시 코드와 이름을 보여 준다', (tester) async {
    await tester.pumpWidget(_app(HomeDepartures(onSelectCity: (_) {})));

    expect(find.text('DEPARTURES'), findsOneWidget);
    expect(find.text('어디로 떠날까요?'), findsOneWidget);
    for (final city in representativeCities) {
      expect(
        find.text(cityCodeOf(city.name, englishName: city.englishName)),
        findsOneWidget,
      );
      expect(find.text(city.name), findsOneWidget);
    }
  });

  testWidgets('티켓을 누르면 그 도시로 콜백한다', (tester) async {
    final selected = <RepresentativeCity>[];
    await tester.pumpWidget(_app(HomeDepartures(onSelectCity: selected.add)));

    await tester.tap(find.text('런던'));
    await tester.tap(find.text('도쿄'));

    expect(selected.map((city) => city.name), ['런던', '도쿄']);
    final candidate = selected.first.toPlaceCandidate();
    expect(candidate.title, '런던');
    expect(candidate.lat, selected.first.lat);
  });

  testWidgets('티켓은 버튼 Semantics와 "…로 새 여행 만들기" 라벨을 가진다', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(HomeDepartures(onSelectCity: (_) {})));

    for (final label in ['서울로 새 여행 만들기', '뉴욕으로 새 여행 만들기', '경주로 새 여행 만들기']) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        matchesSemantics(label: label, isButton: true, hasTapAction: true),
      );
    }
    expect(find.bySemanticsLabel('어디로 떠날까요?'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('영어: 영문 이름, "Plan a trip to …" 라벨', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(HomeDepartures(onSelectCity: (_) {}), locale: const Locale('en')),
    );

    expect(find.text('Where to next?'), findsOneWidget);
    expect(find.text('New York'), findsOneWidget);
    expect(find.text('뉴욕'), findsNothing);
    expect(find.bySemanticsLabel('Plan a trip to New York'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('터치 영역 44 이상(iOS 기준), 글자 1.5배에서도 넘치지 않는다', (tester) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(320, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(HomeDepartures(onSelectCity: (_) {}), textScale: 1.5),
    );

    expect(tester.takeException(), isNull);
    final chipSize = tester.getSize(find.bySemanticsLabel('전주로 새 여행 만들기'));
    expect(chipSize.height, greaterThanOrEqualTo(44));
    handle.dispose();
  });

  testWidgets('좁은 화면에서 글자를 2배로 키워도 영문 도시 이름이 잘리지 않는다', (tester) async {
    tester.view.physicalSize = const Size(320, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        HomeDepartures(onSelectCity: (_) {}),
        theme: AppTheme.lightTheme,
        locale: const Locale('en'),
        textScale: 2,
      ),
    );
    for (final city in representativeCities) {
      final name = find.text(city.englishName);
      final paragraph = tester.renderObject<RenderParagraph>(name);
      expect(paragraph.didExceedMaxLines, isFalse, reason: city.englishName);
      final picture = find.descendant(
        of: find.ancestor(of: name, matching: find.byType(Stack)).first,
        matching: find.byType(Positioned),
      );
      expect(
        tester.getRect(name).right,
        lessThan(tester.getRect(picture).left),
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('다크 모드: 미니 티켓이 테마 종이색과 절취선 모양을 쓴다', (tester) async {
    await tester.pumpWidget(
      _app(
        HomeDepartures(onSelectCity: (_) {}),
        theme: ThemeData(
          brightness: Brightness.dark,
          extensions: const [AppColors.dark],
        ),
      ),
    );

    final tickets = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((box) => box.decoration)
        .whereType<ShapeDecoration>()
        .where((decoration) => decoration.shape is MiniTicketBorder);
    expect(tickets, hasLength(representativeCities.length));
    expect(tickets.first.color, AppColors.dark.ticket);
  });
}
