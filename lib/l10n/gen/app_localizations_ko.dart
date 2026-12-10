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
  String get heroTitle => '어디로 떠나볼까요?';

  @override
  String get heroSubtitle => '지도 위에서 하루하루 일정을 짜보세요.';

  @override
  String get createTrip => '여행 만들기';

  @override
  String get noTrips => '계획된 여행이 없습니다';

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
  String get tripNameLabel => '여행 이름';

  @override
  String get startDateLabel => '시작일 (선택)';

  @override
  String get startDateNotSet => '시작일 미정';

  @override
  String get clearDate => '날짜 지우기';

  @override
  String get enterInfo => '여행 이름과 기간을 입력해주세요.';

  @override
  String invalidDays(int min, int max) {
    return '기간은 $min일에서 $max일 사이로 입력해주세요.';
  }

  @override
  String get successCreate => '여행 계획이 생성되었습니다!';

  @override
  String get noTravelInfo => '여행 정보가 없습니다';

  @override
  String get searchPlaceHint => '장소를 검색하세요';

  @override
  String get searchResultHere => '검색 결과가 여기에 표시됩니다';

  @override
  String get searchResults => '검색 결과';

  @override
  String get noSearchResults => '검색 결과가 없습니다';

  @override
  String get searchFailed => '검색에 실패했습니다. 네트워크 연결을 확인하고 다시 시도해주세요.';

  @override
  String get errorOccurred => '문제가 발생했습니다. 다시 시도해주세요.';

  @override
  String dayLabel(int day) {
    return '$day일차';
  }

  @override
  String deleteTravelConfirm(String name) {
    return '\"$name\" 여행과 저장된 장소를 모두 삭제할까요?';
  }

  @override
  String travelDeleted(String name) {
    return '$name 여행을 삭제했습니다.';
  }

  @override
  String get noPlacesYet => '아직 추가된 장소가 없습니다';

  @override
  String get directions => '길찾기';

  @override
  String get directionsFailed => '지도 앱을 열 수 없습니다.';

  @override
  String get memo => '메모';

  @override
  String get memoHint => '예약 정보, 준비물 등';

  @override
  String get visitTime => '방문 시간';

  @override
  String get visitTimeNotSet => '미정';

  @override
  String get clearTime => '시간 지우기';

  @override
  String get moveToDay => '일차';

  @override
  String get editTravel => '여행 정보 수정';

  @override
  String get addDay => '일차 추가';

  @override
  String get deleteDay => '현재 일차 삭제';

  @override
  String deleteDayConfirm(int day) {
    return '$day일차와 저장된 장소를 모두 삭제할까요?';
  }

  @override
  String maxDaysReached(int max) {
    return '여행은 최대 $max일까지 만들 수 있습니다.';
  }

  @override
  String get exportBackup => '백업 내보내기';

  @override
  String get importBackup => '백업 가져오기';

  @override
  String get backupFailed => '백업 파일을 만들지 못했습니다.';

  @override
  String restoreDone(int count) {
    return '여행 $count개를 가져왔습니다.';
  }

  @override
  String get restoreFailed => '올바른 백업 파일이 아닙니다.';

  @override
  String get more => '더보기';

  @override
  String placeLabel(int order) {
    return '장소 $order';
  }

  @override
  String get relinkNeeded => '위치를 다시 연결해 주세요';

  @override
  String get relinkPlace => '다시 검색해 연결';

  @override
  String get statusOffline => '오프라인';

  @override
  String get statusOfflineHint => '오프라인이에요. 이름과 주소는 연결되면 보여요.';

  @override
  String get statusNotFound => '찾을 수 없음';

  @override
  String get statusNotFoundHint => '장소를 찾을 수 없어요. 폐업했거나 정보가 바뀌었을 수 있어요.';

  @override
  String get statusQuotaExceeded => '조회 한도 초과';

  @override
  String get statusQuotaExceededHint => '오늘 장소 조회 한도를 넘었어요. 잠시 후 다시 열어 주세요.';

  @override
  String get statusUnlinked => '연결 안 됨';

  @override
  String get statusFailed => '불러오지 못함';

  @override
  String get statusFailedHint => '장소 정보를 불러오지 못했어요.';

  @override
  String get myLabel => '내가 부를 이름';

  @override
  String get myLabelHelper => '직접 이름을 쓰면 오프라인에서도 보여요.';

  @override
  String get saveOnlineNotice => '장소 이름·주소와 지도 위치는 온라인에서 확인할 수 있어요.';

  @override
  String get longPressKoreaNotice =>
      '검색 지도에서 찍은 위치는 저장할 수 없어요. 직접 핀 찍기로 저장하세요.';

  @override
  String get manualPin => '직접 핀 찍기';

  @override
  String get manualPinGuide => '지도를 탭해서 위치를 고르세요.';

  @override
  String get manualPinNameHint => '이 위치의 이름 (예: 숙소 앞 카페)';

  @override
  String get manualPinNeedPoint => '먼저 지도에서 위치를 탭해 주세요.';

  @override
  String get openInKakaoMap => '카카오맵에서 보기';

  @override
  String get openInGoogleMaps => 'Google 지도에서 보기';

  @override
  String get openInMap => '지도에서 보기';

  @override
  String get dataSources => '데이터 출처';

  @override
  String get dataSourcesIntro => '이 앱은 아래 서비스의 지도와 장소 정보를 사용합니다.';

  @override
  String get dataSourceOsmTitle => 'OpenStreetMap';

  @override
  String get dataSourceOsmBody =>
      '여행지(도시) 검색: © OpenStreetMap contributors. 데이터는 ODbL(Open Database License)로 제공됩니다.';

  @override
  String get dataSourceGoogleTitle => 'Google';

  @override
  String get dataSourceGoogleBody =>
      '해외 지도와 장소 정보: Google Maps Platform. 지도 데이터 © Google.';

  @override
  String get dataSourceKakaoTitle => '카카오';

  @override
  String get dataSourceKakaoBody => '장소 검색: 카카오맵 오픈 API. 국내 지도: 카카오맵.';

  @override
  String get openLicensePage => '라이선스 보기';

  @override
  String get poweredByGoogle => 'Powered by Google';

  @override
  String mapPinsReady(int ready, int total) {
    return '지도 위치 $ready/$total곳 표시 중';
  }

  @override
  String get placeFallback => '장소';
}
