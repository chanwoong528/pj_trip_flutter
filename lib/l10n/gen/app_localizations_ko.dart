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
  String get myTrips => 'My Trips';

  @override
  String get heroTitle => '어디로 떠나볼까요?';

  @override
  String get heroSubtitle => '장소와 시간을 담아 일행에게 일정을 보내세요.';

  @override
  String get findTrips => '내 여행 찾기';

  @override
  String get findTripsHint => '여행, 장소, 연도';

  @override
  String get noMatchingTrips => '일치하는 여행이 없어요.';

  @override
  String get createTrip => '여행 만들기';

  @override
  String get noTrips => '계획된 여행이 없습니다';

  @override
  String get departuresCode => 'DEPARTURES';

  @override
  String get departuresTitle => '어디로 떠날까요?';

  @override
  String planTripTo(String city, String needsEuro) {
    String _temp0 = intl.Intl.selectLogic(needsEuro, {
      'true': '으로',
      'other': '로',
    });
    return '$city$_temp0 새 여행 만들기';
  }

  @override
  String tripDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count일',
    );
    return '$_temp0';
  }

  @override
  String tripPlaceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '장소 $count곳',
      zero: '장소 없음',
    );
    return '$_temp0';
  }

  @override
  String get openTravel => '열기';

  @override
  String get decreaseDay => '하루 줄이기';

  @override
  String get increaseDay => '하루 늘리기';

  @override
  String get setStartDate => '시작일 정하기 (선택)';

  @override
  String get enterTripName => '여행 이름을 입력해주세요.';

  @override
  String get backupAllTrips => '전체 일정 백업 · 사진 제외';

  @override
  String get importAction => '가져오기';

  @override
  String importConfirmBody(int count) {
    return '여행 $count개를 추가합니다.';
  }

  @override
  String importLegacyNotice(int count) {
    return '(구버전 장소 $count곳은 위치 재연결 필요)';
  }

  @override
  String get importDuplicateNotice =>
      '기존 여행은 그대로 두고 추가돼요. 같은 백업을 다시 가져오면 여행이 중복으로 생겨요.';

  @override
  String get restoreEmpty => '백업에 여행이 없습니다.';

  @override
  String get cancel => '취소';

  @override
  String get save => '저장';

  @override
  String get delete => '삭제';

  @override
  String get share => '공유';

  @override
  String get whereTo => '어디로 떠나시나요?';

  @override
  String get quickDestinations => '여행지 바로 선택';

  @override
  String get howManyDays => '기간';

  @override
  String get tripNameLabel => '여행 이름';

  @override
  String get startDateLabel => '시작일 (선택)';

  @override
  String get startDateNotSet => '시작일 미정';

  @override
  String get clearDate => '날짜 지우기';

  @override
  String get noTravelInfo => '여행 정보가 없습니다';

  @override
  String get searchPlaceHint => '장소 이름';

  @override
  String get searchResultHere => '장소 이름을 확인하고 검색해 주세요.';

  @override
  String get pastePlaceGuide => '지도 앱에서 복사한 글을 붙여넣으면 장소 이름만 남겨요.';

  @override
  String get pastePlace => '장소 붙여넣기';

  @override
  String get pastePlaceUnavailable => '붙여넣을 글이 없어요. 장소 이름을 복사하거나 직접 입력해 주세요.';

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
  String get mapUnavailable => '지도를 열 수 없어요.';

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
  String get exportAction => '내보내기';

  @override
  String get exportBackupNotice =>
      '모든 여행의 일정과 개인 메모가 파일에 담겨요. 사진은 제외됩니다. 일행에게 일정만 보내려면 여행 카드의 ‘공유’를 이용하세요.';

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
  String get homeMenu => '백업 및 데이터 출처';

  @override
  String placeLabel(int order) {
    return '장소 $order';
  }

  @override
  String get relinkNeeded => '위치를 다시 연결해 주세요';

  @override
  String get statusNameOnly => '이름만 저장';

  @override
  String get statusNameOnlyHint => '위치를 연결하면 지도에 표시하고 길찾기를 쓸 수 있어요.';

  @override
  String get connectPlace => '지도에 연결';

  @override
  String addNameOnly(int day) {
    return '$day일차에 이름만 담기';
  }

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
  String get statusQuotaExceededHint =>
      '장소 조회 한도를 넘었어요. 저장한 이름·순서·메모는 그대로 볼 수 있어요.';

  @override
  String get statusUnlinked => '연결 안 됨';

  @override
  String get statusFailed => '불러오지 못함';

  @override
  String get statusFailedHint => '장소 정보를 불러오지 못했어요.';

  @override
  String get myLabel => '내가 부를 이름';

  @override
  String get myLabelHelper => '목록·공유 일정에 이 이름이 표시돼요';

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
  String get manualPinOfflineGuide => '이름만 먼저 담고 위치는 나중에 연결할 수 있어요.';

  @override
  String get saveNameOnly => '이름만 담기';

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

  @override
  String get searchPlace => '장소 검색';

  @override
  String addToDay(int day) {
    return '$day일차에 추가';
  }

  @override
  String addToDayShort(int day) {
    return '$day일차에 담기';
  }

  @override
  String get addedMark => '담음 ✓';

  @override
  String addedToDay(int day) {
    return '$day일차에 담았어요';
  }

  @override
  String get undo => '취소';

  @override
  String get targetDay => '담을 일차';

  @override
  String get manualPinFromSearch => '찾는 곳이 없나요? 지도에서 직접 찍기';

  @override
  String get emptyDayTitle => '아직 담은 장소가 없어요';

  @override
  String get firstPlaceHint => '첫 장소를 담아 보세요';

  @override
  String get travelSavedOpenFailed => '여행은 저장됐어요. 다시 열어 주세요.';

  @override
  String get reopenTrip => '여행 다시 열기';

  @override
  String get pickOnMap => '지도에서 직접 찍기';

  @override
  String deletePlaceConfirm(String name, int day) {
    return '‘$name’ 장소를 $day일차에서 삭제할까요?';
  }

  @override
  String get discardChangesTitle => '변경 사항을 저장하지 않았어요';

  @override
  String get keepEditing => '계속 편집';

  @override
  String get discardChanges => '변경 버리기';

  @override
  String get retry => '다시 시도';

  @override
  String searchFailedFor(String query) {
    return '‘$query’ 검색에 실패했어요. 네트워크 연결을 확인하고 다시 시도해 주세요.';
  }

  @override
  String reorderHandle(String name) {
    return '$name 순서 바꾸기';
  }

  @override
  String get addDayShort => '일차';

  @override
  String get homeTitle => '여행';

  @override
  String get createNewTrip => '새 여행 만들기';

  @override
  String dayChip(String day) {
    return 'DAY $day';
  }

  @override
  String myTripsCode(int count) {
    return 'BOARDING PASSES · $count';
  }

  @override
  String get ticketDate => 'DATE';

  @override
  String get ticketDays => 'DAYS';

  @override
  String get ticketStops => 'STOPS';

  @override
  String ticketStopCount(int count) {
    return '$count곳';
  }

  @override
  String get ticketDone => 'DONE';

  @override
  String ticketDDay(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'D-$days',
      zero: 'D-DAY',
    );
    return '$_temp0';
  }

  @override
  String ticketDDaySemantics(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '출발 $days일 전',
      zero: '오늘 출발',
    );
    return '$_temp0';
  }

  @override
  String get ticketDoneSemantics => '지난 여행';

  @override
  String panelCode(String code, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count DAYS',
      one: '1 DAY',
    );
    return '$code · $_temp0';
  }

  @override
  String stopCode(String stop, String day) {
    return 'STOP $stop · DAY $day';
  }

  @override
  String get departureCity => '서울';

  @override
  String get sharePreviewTitle => '보내기 전에 확인';

  @override
  String shareModifiedAt(String dateTime) {
    return '일정 수정 $dateTime';
  }

  @override
  String get shareAllDays => '전체 일정';

  @override
  String get viewItinerary => '일정 보기';

  @override
  String get shareCopy => '복사';

  @override
  String get shareCopied => '복사됨';

  @override
  String get shareCopyFailed => '복사하지 못했어요. 다시 시도하거나 본문을 길게 눌러 복사해 주세요.';

  @override
  String get shareIncludeMemo => '메모 포함';

  @override
  String get shareIncludeAppLink => '앱 링크 포함';

  @override
  String get shareIncludeMemoHelper => '메모는 나만 볼 내용일 수 있어 기본으로 빼고 보냅니다.';

  @override
  String get shareSend => '보내기';

  @override
  String get searchQuotaExceeded =>
      '지금은 장소 검색을 쓸 수 없어요(이용 한도 초과). 저장한 일정은 그대로 볼 수 있어요.';

  @override
  String get pastedLinkOnly => '링크만으로는 장소를 찾을 수 없어요. 장소 이름을 입력해 주세요.';

  @override
  String get photoAdd => '사진 넣기';

  @override
  String get photoCamera => '찍기';

  @override
  String get photoPick => '가져오기';

  @override
  String get photoDone => '완료';

  @override
  String get photoHint => '찍은 사진은 모두 사진첩에 저장해요. 다음 화면에서 일정에 넣을 사진을 골라요.';

  @override
  String get photoDenied => '카메라를 열 수 없어요. 사진첩에서 가져올 수 있어요.';

  @override
  String get photoMore => '더 가져오기';

  @override
  String photoConfirm(int day, int count) {
    return '$day일차에 $count장 넣기';
  }

  @override
  String photoSuccess(int count, int day) {
    return '$count장을 $day일차에 넣었어요';
  }

  @override
  String photoPartial(int total, int count) {
    return '$total장 중 $count장 넣었어요';
  }

  @override
  String photoLabel(int day, int index, int total) {
    return '$day일차 사진 $index/$total';
  }

  @override
  String get photoRemove => '일차에서 제거';

  @override
  String get photoRemovePrompt => '일차에서 제거할까요? 사진첩 원본은 남아요';

  @override
  String photoResume(int count) {
    return '사진 $count장 이어서 고르기';
  }

  @override
  String photoRetry(int count) {
    return '사진첩 저장 실패 $count장 · 다시 시도';
  }

  @override
  String get photoDiscard => '초안 버리기';

  @override
  String photoUsage(int count, int mb) {
    return '앱에 저장된 사진 $count장 · ${mb}MB';
  }

  @override
  String photoCount(int count) {
    return '$count장';
  }

  @override
  String get photoError => '사진을 처리하지 못했어요. 다시 시도해 주세요.';

  @override
  String photoStripLabel(int count) {
    return 'PHOTOS · $count';
  }

  @override
  String photoDiscardUnsavedPrompt(int count) {
    return '사진첩에 없는 원본 $count장이 영구히 삭제돼요';
  }

  @override
  String photoDeleteUnsavedWarning(int count) {
    return '사진첩에 저장되지 않은 사진 $count장도 함께 삭제돼요';
  }

  @override
  String get shareItinerary => '일정 공유';

  @override
  String get photoSectionLabel => 'PHOTOS';

  @override
  String photoDraftPending(int count) {
    return '사진 $count장을 아직 고르지 않았어요';
  }

  @override
  String photoUnsavedPending(int count) {
    return '사진첩에 저장하지 못한 사진 $count장';
  }

  @override
  String get photoResumeShort => '이어서 고르기';

  @override
  String get photoDiscardShort => '버리기';

  @override
  String photoJump(int count) {
    return '사진 $count ›';
  }

  @override
  String photoJumpSemantics(int count) {
    return '이 일차 사진 $count장으로 이동';
  }

  @override
  String photoDoneCount(int count) {
    return '완료 ($count장)';
  }

  @override
  String photoViewerTitle(int day, int index, int total) {
    return '$day일차 · $index/$total';
  }

  @override
  String get photoShare => '사진 공유';

  @override
  String get placeCategory => '분류';

  @override
  String get placeCategoryFood => '먹거리';

  @override
  String get placeCategoryDrink => '마실거리';

  @override
  String get placeCategorySight => '볼거리';

  @override
  String get placeCategoryStay => '잘 곳';

  @override
  String get placeCategoryShop => '살거리';

  @override
  String get placeCategoryMove => '이동';

  @override
  String get placeCategoryEtc => '기타';

  @override
  String placeCategoryAuto(String category) {
    return '자동 · $category';
  }

  @override
  String get placeCategoryKeepAuto => '자동으로 두기';

  @override
  String get placeCategoryPickerTitle => '분류 고르기';

  @override
  String placeCategoryEditSemantics(String category) {
    return '분류: $category. 두 번 탭하면 바꿀 수 있어요';
  }

  @override
  String visitTimeSpoken(String hour, String minute) {
    return '$hour시 $minute분';
  }

  @override
  String visitTimeSpokenHour(String hour) {
    return '$hour시';
  }

  @override
  String get showPlaceDetail => '자세히 보기';

  @override
  String previousDayLastPlace(int day) {
    return '어제 · $day일차 마지막 장소';
  }

  @override
  String get previousDayBadge => '어제';

  @override
  String get startupFailedCode => 'DELAYED';

  @override
  String get startupFailedTitle => '앱을 준비하지 못했어요';

  @override
  String get startupFailedBody => '저장된 여행을 여는 중에 문제가 생겼어요. 잠시 후 다시 시도해 주세요.';

  @override
  String get startupRetry => '다시 시도';

  @override
  String get shareNothingToSend => '아직 보낼 장소가 없어요. 일차에 장소를 담은 뒤 보내 주세요.';

  @override
  String shareUnnamedPlaces(int count) {
    return '이름을 정하지 않은 장소 $count곳';
  }

  @override
  String get shareUnnamedPlacesHelper => '적은 이름이 공유 글에 들어가고, 이 장소의 이름으로 저장돼요.';

  @override
  String shareUnnamedPlaceField(String day, String place) {
    return '$day · $place';
  }

  @override
  String searchScopeNearby(String area) {
    return '$area 근처 결과';
  }

  @override
  String searchScopeWidened(String area) {
    return '$area 근처 결과가 적어 전국 결과도 함께 보여 줘요';
  }

  @override
  String get searchScopeNationwide => '전국 결과';

  @override
  String get searchNationwide => '전국에서 찾기';

  @override
  String searchNearbyOnly(String area) {
    return '$area 근처만';
  }
}
