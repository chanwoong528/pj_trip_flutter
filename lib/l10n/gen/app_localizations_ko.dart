// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => '트립 스케줄러';

  @override
  String get myTrips => '나의 여행';

  @override
  String get planYourTrip => '여행을 계획해보세요';

  @override
  String get createTrip => '여행 만들기';

  @override
  String get noTrips => '계획된 여행이 없습니다';

  @override
  String get searchLocation => '장소 검색';

  @override
  String get tripName => '여행 이름';

  @override
  String get duration => '기간 (일)';

  @override
  String get cancel => '취소';

  @override
  String get save => '저장';

  @override
  String get delete => '삭제';

  @override
  String get share => '공유';

  @override
  String get days => '일';

  @override
  String get whereTo => '어디로 떠나시나요?';

  @override
  String get howManyDays => '며칠 동안?';

  @override
  String get enterInfo => '여행 이름과 기간을 입력해주세요.';

  @override
  String get successCreate => '여행 계획이 생성되었습니다!';
}
