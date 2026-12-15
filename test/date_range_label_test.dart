import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pj_trip/utils/date_range_label.dart';

void main() {
  final today = DateTime(2026, 12, 15);

  setUpAll(() async {
    await initializeDateFormatting('ko');
    await initializeDateFormatting('en');
  });

  String format(DateTime start, DateTime end, String localeName) =>
      formatDateRange(start, end, localeName: localeName, today: today);

  group('ko', () {
    test('같은 달: 끝은 일만', () {
      expect(
        format(DateTime(2026, 7, 1), DateTime(2026, 7, 4), 'ko'),
        '7월 1일 – 4일',
      );
      expect(
        format(DateTime(2027, 7, 1), DateTime(2027, 7, 4), 'ko'),
        '2027년 7월 1일 – 4일',
      );
    });

    test('같은 해 다른 달: 연도는 앞에만', () {
      expect(
        format(DateTime(2026, 7, 30), DateTime(2026, 8, 2), 'ko'),
        '7월 30일 – 8월 2일',
      );
      expect(
        format(DateTime(2027, 7, 30), DateTime(2027, 8, 2), 'ko'),
        '2027년 7월 30일 – 8월 2일',
      );
    });

    test('다른 해: 양쪽 모두 연도', () {
      expect(
        format(DateTime(2026, 12, 30), DateTime(2027, 1, 2), 'ko'),
        '2026년 12월 30일 – 2027년 1월 2일',
      );
    });

    test('하루짜리는 시작일만', () {
      expect(format(DateTime(2026, 7, 1), DateTime(2026, 7, 1), 'ko'), '7월 1일');
      expect(
        format(DateTime(2027, 7, 1), DateTime(2027, 7, 1), 'ko'),
        '2027년 7월 1일',
      );
    });
  });

  group('en', () {
    test('같은 달', () {
      expect(
        format(DateTime(2026, 7, 1), DateTime(2026, 7, 4), 'en'),
        'Jul 1 – 4',
      );
      expect(
        format(DateTime(2027, 7, 1), DateTime(2027, 7, 4), 'en'),
        'Jul 1 – 4, 2027',
      );
    });

    test('같은 해 다른 달', () {
      expect(
        format(DateTime(2026, 7, 30), DateTime(2026, 8, 2), 'en'),
        'Jul 30 – Aug 2',
      );
      expect(
        format(DateTime(2027, 7, 30), DateTime(2027, 8, 2), 'en'),
        'Jul 30 – Aug 2, 2027',
      );
    });

    test('다른 해', () {
      expect(
        format(DateTime(2026, 12, 30), DateTime(2027, 1, 2), 'en'),
        'Dec 30, 2026 – Jan 2, 2027',
      );
    });

    test('하루짜리', () {
      expect(format(DateTime(2026, 7, 1), DateTime(2026, 7, 1), 'en'), 'Jul 1');
      expect(
        format(DateTime(2027, 7, 1), DateTime(2027, 7, 1), 'en'),
        'Jul 1, 2027',
      );
    });
  });
}
