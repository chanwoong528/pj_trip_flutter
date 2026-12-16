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
  String get backupAllTrips => '전체 일정 백업';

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
    return '\"$name\" 여행과 저장된 장소, 일기, 앱에 넣은 사진을 모두 삭제할까요?';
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
    return '$day일차와 저장된 장소, 일기, 앱에 넣은 사진을 모두 삭제할까요?';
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
      '모든 여행의 일정과 개인 메모, 일기, 기분, 방문 기록이 파일에 담겨요. 일행에게 일정만 보내려면 여행 카드의 ‘공유’를 이용하세요.';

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
  String get photoShareTitle => '사진 공유';

  @override
  String get photoSelectAll => '전체 선택';

  @override
  String get photoDeselectAll => '전체 해제';

  @override
  String photoShareCount(int count) {
    return '사진 $count장 공유하기';
  }

  @override
  String photoShareMissing(int index) {
    return '$index번째 사진을 열 수 없어요. 이 사진을 빼고 다시 시도해 주세요.';
  }

  @override
  String get photoShareError => '공유창을 열지 못했어요. 다시 시도해 주세요.';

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

  @override
  String get meetingAction => '집합 공지';

  @override
  String get meetingSaveFirst => '변경 내용을 먼저 저장하면 집합 공지에 반영돼요.';

  @override
  String get meetingChoose => '어디에서 만날까요?';

  @override
  String get meetingOnly => '이 공지에서 바꾼 이름과 시간은 원래 일정에 저장되지 않아요.';

  @override
  String get meetingPlace => '만날 장소';

  @override
  String get meetingNameHint => '일행이 알아볼 수 있는 이름';

  @override
  String get meetingTime => '집합 시간';

  @override
  String get meetingSetTime => '시간 정하기';

  @override
  String get meetingLinkUnchanged => '이름을 바꿔도 길찾기는 원래 장소로 안내해요.';

  @override
  String meetingAdjust(int minutes) {
    return '+$minutes분';
  }

  @override
  String get meetingReset => '원래 시간';

  @override
  String get meetingNextDay => '다음 날';

  @override
  String get meetingChanged => '집합 시간 변경';

  @override
  String get meetingNote => '일행에게 한마디 (선택)';

  @override
  String get meetingNoteHint => '예) 2번 출구 앞에서 만나요.';

  @override
  String get meetingNoLink => '지도 링크가 없는 장소예요. 일행이 찾을 수 있도록 위치를 적어 주세요.';

  @override
  String get meetingShareFailed => '공유 창을 열지 못했어요. 공지를 복사해 주세요.';

  @override
  String get scheduleSameTime => '같은 시각';

  @override
  String get scheduleCheckOrder => '순서 확인';

  @override
  String scheduleConflictPair(
    int firstOrder,
    String firstTime,
    int secondOrder,
    String secondTime,
  ) {
    return '$firstOrder번 $firstTime → $secondOrder번 $secondTime';
  }

  @override
  String scheduleMore(int count) {
    return '$count건 더 보기';
  }

  @override
  String get scheduleLess => '접기';

  @override
  String get itineraryCards => '일정표 이미지';

  @override
  String get cardSharePage => '이 장 공유하기';

  @override
  String get cardPrivacy => '메모, 사진, 지도 링크는 이미지에 담기지 않아요.';

  @override
  String get cardRenderFailed => '이미지를 만들지 못했어요. 다시 시도해 주세요.';

  @override
  String get cardShareFailed => '공유 창을 열지 못했어요. 다시 시도해 주세요.';

  @override
  String get dayTiming => '시간표';

  @override
  String get timingTitle => '시간표 조정';

  @override
  String get timingPickDay => '조정할 일차를 선택하세요';

  @override
  String get timingHint => '조정을 시작할 장소를 누르세요. 예약 시간을 고정하고 저장하면 다음 조정에도 유지돼요.';

  @override
  String get timingUndo => '한 단계 취소';

  @override
  String get timingReset => '처음으로 되돌리기';

  @override
  String get timingLock => '시간 고정';

  @override
  String get timingSkipEmpty => '이번 채우기에서 제외';

  @override
  String get timingIncludeEmpty => '빈 시간 채우기에 포함';

  @override
  String get timingSkipped => '채우기 제외';

  @override
  String get timingLockSaved => '시간 고정 설정을 저장했어요';

  @override
  String get timingLocksSave => '시간 고정 설정 저장';

  @override
  String get timingSaveAll => '시간과 고정 설정 저장';

  @override
  String get timingDetailLock => '시간표를 조정해도 이 시간은 유지돼요. 시간을 지우면 고정도 풀려요.';

  @override
  String get timingRestoreAll => '저장 전 상태로 복원';

  @override
  String get timingRestoreAllCheck =>
      '이번에 저장한 시간과 고정 설정을 되돌릴까요? 이미 보낸 공지는 변경되지 않아요.';

  @override
  String get timingRestoredAll => '저장 전 상태로 복원했어요.';

  @override
  String timingLockProposal(String time) {
    return '공지 시간으로 고정 · $time';
  }

  @override
  String get mapPickStop => '갈 곳 선택';

  @override
  String get mapNextStop => '다음';

  @override
  String mapUntimedBetween(int count) {
    return '사이에 미정 $count곳';
  }

  @override
  String get mapConnect => '위치 연결';

  @override
  String get mapTimeLocked => '고정된 시간';

  @override
  String get mapChangeStop => '장소 바꾸기';

  @override
  String get timingUnlock => '시간 고정 해제';

  @override
  String get timingSelect => '여기부터 조정';

  @override
  String timingFrom(int number) {
    return '$number번부터 시간 조정';
  }

  @override
  String timingShift(int minutes) {
    return '$minutes분';
  }

  @override
  String get timingAuto => '빈 시간 채우기';

  @override
  String get timingStart => '시작 시간';

  @override
  String get timingGap => '장소 간격';

  @override
  String get timingApply => '적용';

  @override
  String get timingAutoHelp =>
      '선택한 장소부터 빈 시간만 채워요. 이미 정한 시간이 나오면 그 시각부터 다시 간격을 계산해요.';

  @override
  String get timingMidnight =>
      '날짜가 바뀌어 적용하지 않았어요. 간격을 줄이거나 해당 장소를 다른 일차로 옮겨 주세요.';

  @override
  String get timingConflict => '겹치거나 순서가 맞지 않는 시간이 있어요. 이대로 저장할까요?';

  @override
  String timingSave(int count) {
    return '$count곳 시간 저장';
  }

  @override
  String get timingSaved => '시간표를 저장했어요';

  @override
  String get timingChanges => '일정 시간 변경';

  @override
  String get timingRevert => '저장 전 시간으로 복원';

  @override
  String get timingRevertCheck => '이번에 저장한 시간을 모두 되돌릴까요? 이미 보낸 공지는 변경되지 않아요.';

  @override
  String get timingRestored => '저장 전 시간으로 복원했어요.';

  @override
  String get timingStale => '다른 곳에서 일정이 바뀌었어요. 시간표를 닫고 최신 일정에서 다시 열어 주세요.';

  @override
  String get timingDone => '완료';

  @override
  String get timingSend => '변경만 공유';

  @override
  String get timingFixed => '고정';

  @override
  String get timingClear => '시간 삭제';

  @override
  String get timingSet => '시간 지정';

  @override
  String get timingSavedTime => '시간표에 반영됨';

  @override
  String get timingOpen => '시간표에도 반영';

  @override
  String get timingDraft => '여기서 바꾼 내용은 공지에만 쓰여요. 시간을 저장하려면 ‘시간표에도 반영’을 누르세요.';

  @override
  String get timingNextDay =>
      '다음 날 시각은 공지에만 표시돼요. 일정을 옮기려면 장소 상세에서 일차를 바꿔 주세요.';

  @override
  String get timingDraftHint => '장소 이름과 한마디는 이 공지에만 들어가요.';

  @override
  String cardSendAll(int count) {
    return '전체 $count장 공유';
  }

  @override
  String timingContinue(String delta) {
    return '이후 일정도 $delta';
  }

  @override
  String get journalEditorTitle => '하루의 기록';

  @override
  String get journalMoodPrompt => '어떤 기분이었나요?';

  @override
  String get journalHint => '오래 기억하고 싶은 순간을 적어 보세요.';

  @override
  String get journalPrivate => '이 일기와 기분은 일정 공유에 포함되지 않아요.';

  @override
  String get journalMoodHappy => '행복해요';

  @override
  String get journalMoodCalm => '평온해요';

  @override
  String get journalMoodExcited => '설레요';

  @override
  String get journalMoodTired => '지쳤어요';

  @override
  String get journalMoodWistful => '아쉬워요';

  @override
  String get journalSaveFailed => '저장하지 못했어요. 작성한 내용은 그대로 있어요.';

  @override
  String get journalClearTitle => '이날의 기록을 지울까요?';

  @override
  String get journalClearBody => '일기와 기분은 지워지고 사진과 다녀온 곳은 남아요.';

  @override
  String get journalName => '여행 일기';

  @override
  String get journalShort => '일기';

  @override
  String get journalWrite => '일기 쓰기';

  @override
  String get journalEdit => '일기 수정';

  @override
  String get journalCover => '대표 사진 고르기';

  @override
  String get journalSelectCover => '이날을 떠올리게 하는 한 장';

  @override
  String get journalCoverDone => '대표 사진으로 저장했어요.';

  @override
  String get journalWhere => '다녀온 곳';

  @override
  String get journalWhereHint => '실제로 들른 곳에 발자국을 남겨 보세요.';

  @override
  String journalVisited(int count) {
    return '다녀온 곳 $count곳';
  }

  @override
  String get journalWritePrompt => '어떤 순간이 가장 먼저 떠오르나요?';

  @override
  String get journalAddPrompt => '사진 한 장, 짧은 글로 하루를 남겨 보세요.';

  @override
  String get journalOpenAll => '모아보기';

  @override
  String get journalAlbum => '추억 앨범';

  @override
  String get journalFind => '여행지, 다녀온 곳, 일기 검색';

  @override
  String get journalNone => '아직 남긴 기록이 없어요.';

  @override
  String get journalRecall => '다시 펼쳐 보는 여행';

  @override
  String get journalPickTrip => '어느 여행을 기록할까요?';

  @override
  String journalOnThisDay(int years) {
    return '$years년 전 오늘';
  }

  @override
  String get journalWriteAnother => '다른 여행 기록하기';

  @override
  String get journalNoResults => '일치하는 기록이 없어요.';

  @override
  String get journalPhotoHint => '사진으로 기억하기';

  @override
  String get journalError => '기록을 불러오지 못했어요.';

  @override
  String get journalVisitedAction => '다녀왔어요';

  @override
  String get journalResetVisit => '방문 표시 해제';

  @override
  String get journalAlbumCode => 'MEMORIES';

  @override
  String get sharePlaceView => '장소 보기';

  @override
  String get shareMapLinks => '지도 링크';

  @override
  String get dayRoute => '동선';

  @override
  String get routeTitle => '동선 비교';

  @override
  String get routeBasis => '실제 길과 이동 시간은 지도 앱에서 확인하세요.';

  @override
  String get routeCurrent => '현재 순서';

  @override
  String get routeSuggested => '추천 순서';

  @override
  String get routeNoChange => '이 조건에서 더 짧은 동선을 찾지 못했어요.';

  @override
  String get routeLockStart => '출발지 고정';

  @override
  String get routeLockEnd => '도착지 고정';

  @override
  String get routeLockTimes => '시간 있는 곳 고정';

  @override
  String get routeLockHint => '자물쇠로 원래 순서를 고정해요. 시간은 그대로예요.';

  @override
  String routeShorter(String distance) {
    return '$distance 단축';
  }

  @override
  String get routeUnmapped => '전체 거리를 알려면 ‘위치 확인’을 눌러 빠진 장소를 연결하세요.';

  @override
  String get routeCheck => '위치 확인';

  @override
  String routeFrom(int n) {
    return '기존 $n번';
  }

  @override
  String get routeApply => '추천 순서로 변경';

  @override
  String get routeApplied => '동선에 맞춰 순서를 바꿨어요.';

  @override
  String get routeRestore => '되돌리기';

  @override
  String get routeRestored => '원래 순서로 되돌렸어요.';

  @override
  String get routeStale => '일정이 변경되었어요. 최신 일정에서 다시 시도하세요.';

  @override
  String get routeDirect => '총 직선거리';

  @override
  String get journalVisitPrivacy => '방문 표시와 일기는 일정 공유에 포함되지 않아요.';

  @override
  String shareMissingLinks(int count) {
    return '지도 링크 없는 곳 $count곳';
  }

  @override
  String get shareMissingHint => '지도에서 해당 장소를 눌러 위치를 연결하면 일행이 길을 찾을 수 있어요.';

  @override
  String get shareMissingShow => '장소 확인';

  @override
  String routeMissing(int count) {
    return '위치 미확인 $count곳 · 확인된 구간만 비교';
  }

  @override
  String get routePartial => '위치가 없는 곳과 그 앞뒤는 그대로 두고, 이어진 구간의 직선거리만 비교해요.';

  @override
  String routeLockOne(String name) {
    return '$name 원래 순서에 고정';
  }

  @override
  String routeUnlockOne(String name) {
    return '$name 순서 고정 해제';
  }

  @override
  String get routeLocksSave => '고정 설정 저장';

  @override
  String get routeLocksDone => '고정 설정을 저장했어요.';

  @override
  String get routeLocksUndo => '이전 고정 설정으로 되돌렸어요.';

  @override
  String get routeBound => '위치가 없는 곳의 앞뒤는 고정돼요.';

  @override
  String get exportPhotoOption => '사진과 대표 사진 설정 포함 (ZIP)';

  @override
  String get exportPhotoNotice =>
      '앱에 넣은 사진과 개인 기록이 암호화 없이 담겨요. 사진첩 원본과 초안은 제외돼요. 본인만 접근할 수 있는 곳에 보관하세요.';

  @override
  String get exportNoPhoto => '사진을 제외한 JSON 파일로 저장해요.';

  @override
  String importPhotos(int count) {
    return '사진 $count장과 대표 사진 설정도 가져와요.';
  }

  @override
  String get backupBusy => '백업 파일 처리 중…';

  @override
  String get routeLoading => '장소 위치를 확인하고 있어요. 잠시 후 동선을 눌러 주세요.';

  @override
  String get photoBackupLimit => '사진 최대 5,000장, 파일당 8MB, ZIP 전체 1GB까지 지원해요.';

  @override
  String get photoBackupFailed =>
      '사진 백업을 완료하지 못했어요. 저장 공간, 사진 파일, 백업 용량을 확인하세요.';

  @override
  String get backupPhotoCheck => '사진 확인';

  @override
  String backupPhotoIssue(String travel, int day, int number) {
    return '‘$travel’ $day일차의 $number번째 사진을 읽지 못했어요. 사진이 누락된 백업은 만들지 않았어요. 해당 사진을 확인하거나 사진을 제외하고 다시 내보내세요.';
  }

  @override
  String get courseImport => '코스 받기';

  @override
  String get courseImportTitle => '코스 가져오기';

  @override
  String get courseShareSource => '받은 일정표';

  @override
  String get courseListSource => '장소 목록';

  @override
  String get coursePasteText => '붙여넣고 확인';

  @override
  String get coursePasteGuide => '받은 일정표를 제목부터 마지막 줄까지 복사하세요.';

  @override
  String get courseListGuide =>
      '한 줄에 한 곳씩 적거나 채팅에서 복사하세요. 시각은 이름 앞에, 지도 링크는 뒤나 다음 줄에 넣으세요.';

  @override
  String get courseTextExample =>
      '부산 겨울 바다 (부산)\n\n[2일차]\n1. 09:00 해운대역\n2. 해운대해수욕장';

  @override
  String get courseListExample => '09:00 해운대역\n해운대해수욕장\n미포 정거장\n15:30 송정 바다 카페';

  @override
  String get courseInputError =>
      '제목, 일차, 장소 번호를 확인해 주세요. 이름만 있다면 ‘장소 목록’을 선택하세요.';

  @override
  String get courseTooLong => '글이나 장소 이름이 너무 길어요. 하루씩 나눠 보세요.';

  @override
  String get courseTooMany => '한 번에 200곳까지 담을 수 있어요.';

  @override
  String get courseListError => '일차와 번호가 있는 글은 ‘받은 일정표’에서 열어 보세요.';

  @override
  String get courseReview => '코스 확인';

  @override
  String get courseNew => '내 여행으로 만들기';

  @override
  String get courseRevisit => '이 코스로 새 여행';

  @override
  String get coursePrivacy => '선택한 장소와 시각만 가져와요. 날짜, 개인 메모, 사진은 옮기지 않아요.';

  @override
  String get courseEditInput => '원문 수정';

  @override
  String get courseChooseDay => '담을 일정';

  @override
  String get courseAll => '전체 일정';

  @override
  String courseSaveCount(int count) {
    return '$count곳으로 계속';
  }

  @override
  String courseAddCount(String day, int count) {
    return '$day에 $count곳 담기';
  }

  @override
  String courseAddedCount(String day, int count) {
    return '$day에 $count곳을 담았어요.';
  }

  @override
  String get courseAddList => '여러 장소 한 번에 담기';

  @override
  String get courseNamedOnly => '이름만 담기';

  @override
  String get courseConfirmedPin => '공유 핀';

  @override
  String get courseGoogle => 'Google 지도';

  @override
  String get courseKakao => '카카오맵';

  @override
  String courseSelect(String place) {
    return '$place 포함';
  }

  @override
  String get courseEditStop => '이름과 시간 확인';

  @override
  String get courseTimeHint => '24시간제 · 예) 14:30';

  @override
  String get courseTimeInvalid => '00:00부터 23:59 사이로 적어 주세요.';

  @override
  String get courseKeepTime => '방문 시간 가져오기';

  @override
  String get courseMix =>
      '이 여행의 지도와 맞지 않는 장소가 있어요. 해당 장소의 연결을 빼거나 선택을 해제해 주세요.';

  @override
  String get courseWrongCity => '지도 링크와 같은 지역의 여행지를 선택해 주세요.';

  @override
  String get coursePickCity => '이 코스를 담을 여행지를 골라 주세요.';

  @override
  String get courseReviewInfo =>
      '이름이나 시각을 눌러 고치세요. 여행지를 고르면 위치를 찾아 동선을 짤 수 있어요.';

  @override
  String courseSummary(String days, int count) {
    return '$days · $count곳 · 코스 확인';
  }

  @override
  String courseRouteDiff(String before, String after) {
    return '직선거리 $before → $after';
  }

  @override
  String get courseRouteOriginal => '담은 순서';

  @override
  String get courseRouteShorter => '추천 순서';

  @override
  String get courseNoTime => '시각을 이름에 포함';

  @override
  String get courseNameEmpty => '장소 이름을 입력해 주세요.';

  @override
  String get routeNoSlots => '모든 장소의 순서가 고정돼 있어요. 순서를 비교하려면 두 곳 이상 고정을 풀어 주세요.';

  @override
  String get routeOneSlot => '순서를 바꿀 수 있는 곳이 한 곳뿐이에요. 한 곳 더 고정을 풀면 비교할 수 있어요.';

  @override
  String get routeNotEnoughLocated =>
      '위치를 확인한 같은 구간 안에 순서를 바꿀 수 있는 곳이 두 곳 이상 필요해요.';

  @override
  String routeAutoHint(String distance) {
    return '직선거리 $distance 단축 가능 · 동선 비교';
  }

  @override
  String routeInsertHint(String distance) {
    return '마지막 장소를 옮기면 직선 $distance 단축';
  }

  @override
  String get routeInsertTry => '마지막 장소만 옮겨 보기';

  @override
  String routeInsertDescription(String stop, String before) {
    return '$before 다음에 $stop 방문을 넣어요. 나머지 장소의 순서와 시각은 그대로예요.';
  }

  @override
  String get routeBackToCompare => '전체 순서 비교로 돌아가기';

  @override
  String get routeInsertionTitle => '마지막 장소 위치 추천';

  @override
  String get routeInsertApply => '이 사이에 넣기';

  @override
  String get courseIncludeGuide => '코스 받는 법 함께 보내기';

  @override
  String get courseIncludeDetail => '일행은 앱 없이도 길찾기 링크를 열 수 있어요.';

  @override
  String get courseGuideLine => '이 글을 복사해 홈의 ‘코스 받기’에 붙여넣으세요.';

  @override
  String get shareCurrentEmpty => '이날은 담은 장소가 없어요. 다른 날이나 전체 일정을 골라 주세요.';

  @override
  String get memoryPass => '추억 티켓';

  @override
  String get memoryPassShare => '티켓 보내기';

  @override
  String get memoryPassShareBoth => '티켓과 코스 보내기';

  @override
  String get memoryPassGuide => '고른 사진과 장소로 티켓 한 장을 만들어요. 원본 사진과 일기는 보내지 않아요.';

  @override
  String get memoryPassNote => '티켓에 남길 한마디';

  @override
  String get memoryPassNoteHint => '예) 해가 질 때까지 걸었던 날';

  @override
  String get memoryPassCity => '여행의 하루';

  @override
  String get memoryPassDate => '여행 날짜 표시';

  @override
  String get memoryPassPhoto => '티켓 사진';

  @override
  String get memoryPassNoPhoto => '사진 없이';

  @override
  String get memoryPassPlaces => '다녀온 곳 골라 담기';

  @override
  String get memoryPassNoStops => '일기에서 다녀온 곳을 표시하면 골라 담을 수 있어요.';

  @override
  String memoryPassMore(int count) {
    return '+$count곳';
  }

  @override
  String get memoryPassCap =>
      '티켓에는 처음 네 곳과 남은 개수를 표시해요. 코스 글에는 선택한 곳이 모두 들어가요.';

  @override
  String get memoryPassAttach => '길찾기 코스 글도 보내기';

  @override
  String get memoryPassTextInfo =>
      '받는 앱에 따라 사진만 전달될 수 있어요. 코스 글을 따로 복사할 수 있어요.';

  @override
  String get memoryPassCopy => '코스 글 복사';

  @override
  String get memoryPassPreview => '보낼 코스 글';

  @override
  String get memoryPassPhotoFailed =>
      '선택한 사진을 열 수 없어요. 다른 사진을 고르거나 사진 없이 만들어 주세요.';

  @override
  String memoryPassPickPhoto(int number) {
    return '티켓 사진 $number번';
  }

  @override
  String get courseExampleTitle => '부산 하루 코스로 체험하기';

  @override
  String get courseExampleDetail => '예약 시각은 그대로 두고 여섯 곳을 더 짧게 도는 순서를 찾아보세요.';

  @override
  String get courseExampleNotice => '예시 위치는 대략적이에요. 저장하기 전에 지도에서 확인하세요.';

  @override
  String get courseExampleBack => '입력으로 돌아가기';

  @override
  String get courseInputPrivacy => '기기에서 먼저 읽어요. 장소 외의 대화는 빼고 붙여넣으세요.';

  @override
  String routeLocateCount(int count) {
    return '동선 비교를 위해 위치 $count곳 확인';
  }

  @override
  String get routeShareNew => '바뀐 순서로 일행에게 공유';

  @override
  String courseBadLine(int line) {
    return '$line번째 줄을 확인하세요. 덧붙인 말을 빼고 일차와 장소 번호를 확인해 주세요.';
  }

  @override
  String get leaveTitle => '출발 시각 계산';

  @override
  String get leaveRouteHint => '방문 시각을 눌러 출발 시간을 계산하세요.';

  @override
  String leaveTarget(String time, String place) {
    return '$time까지 · $place';
  }

  @override
  String get leaveGuide => '지도 앱에서 출발지와 이동 수단을 확인한 후 시간을 입력하세요.';

  @override
  String leaveVia(int count) {
    return '중간에 들르는 $count곳의 이동과 체류 시간도 더해 주세요.';
  }

  @override
  String get leaveMinutes => '총 이동 시간(분)';

  @override
  String get leaveLimit => '이동 시간은 1분 이상, 여유 시간까지 합쳐 24시간 이내로 입력하세요.';

  @override
  String get leaveBuffer => '도착 전 여유 시간';

  @override
  String leaveBy(String time) {
    return '$time까지 출발';
  }

  @override
  String leavePrevDay(String time) {
    return '전날 $time까지 출발';
  }

  @override
  String leaveRemaining(String time, String duration) {
    return '앞선 $time 약속부터 출발까지 $duration 남아요.';
  }

  @override
  String leaveTight(String time) {
    return '앞선 $time 약속과 출발 시각이 같아요.';
  }

  @override
  String leaveConflict(String time, String duration) {
    return '앞선 $time 약속보다 $duration 먼저 떠나야 해요. 시간을 조정하세요.';
  }

  @override
  String get leavePreview => '입력한 시간으로만 계산해요. 일정은 바뀌지 않아요.';

  @override
  String leaveHours(int hours) {
    return '$hours시간';
  }

  @override
  String get pinSketch => '핀을 이은 직선 동선';

  @override
  String get pinSketchOffline => '지도 연결 전 · 핀 동선';

  @override
  String courseCopyTitle(String name) {
    return '$name (사본)';
  }

  @override
  String get coursePlanner => '장소 연결과 동선';

  @override
  String get coursePlanNow => '위치 찾고 동선 짜기';

  @override
  String get coursePlanAgain => '일차별 동선 짜기';

  @override
  String coursePlanOverview(int linked, int total) {
    return '길찾기 $linked/$total곳';
  }

  @override
  String get coursePlanPending => '확인이 필요한 곳부터 보여요. 각 장소를 눌러 지점을 바꿀 수 있어요.';

  @override
  String get coursePlanLocal =>
      '저장한 장소를 먼저 확인했어요. 새 장소는 이름을 눌러 지도 링크나 좌표를 연결하세요.';

  @override
  String coursePlanConsent(String provider) {
    return '검색을 누르면 위치가 필요한 장소 이름이나 ID를 $provider에 보내요.';
  }

  @override
  String coursePlanSearch(int count) {
    return '$count곳 검색하기';
  }

  @override
  String coursePlanBusy(int count, int total) {
    return '$count/$total곳 검색 중';
  }

  @override
  String get coursePlanStop => '검색 중지';

  @override
  String coursePlanChoose(int count) {
    return '후보 $count곳 · 지점 선택';
  }

  @override
  String get coursePlanSelect => '연결할 지점 선택';

  @override
  String get coursePlanNone => '다른 이름으로 찾아보기';

  @override
  String get coursePlanNameOnly => '이름만 남기기';

  @override
  String coursePlanSaved(String trip) {
    return '내 여행 · $trip';
  }

  @override
  String get coursePlanUse => '선택한 위치 적용';

  @override
  String coursePlanUseRoute(int days) {
    return '$days일 동선 적용';
  }

  @override
  String get coursePlanOriginal => '입력 순서 유지';

  @override
  String get coursePlanOrder => '가까운 순으로 정리';

  @override
  String get coursePlanTripDays => '나눠서 여행할 기간';

  @override
  String get coursePlanLodge => '매일 출발하고 돌아올 숙소';

  @override
  String get coursePlanNoLodge => '숙소 지정 안 함';

  @override
  String coursePlanDistance(String distance) {
    return '직선거리 합계 $distance';
  }

  @override
  String get coursePlanTimeNote => '직접 적은 시각은 유지해요. 날짜를 나눴다면 예약일을 확인하세요.';

  @override
  String get coursePlanDone => '먼저 위치를 확인하면 가까운 곳끼리 묶을 수 있어요.';

  @override
  String coursePlanFix(int count) {
    return '$count곳 한 번에 연결하기';
  }

  @override
  String get coursePlanManual => '직접 핀 찍기';

  @override
  String get coursePlanUndo => '정리 전으로 되돌리기';

  @override
  String get coursePlanLookUp => '위치 확인';

  @override
  String get coursePlanRetry => '남은 장소 다시 찾기';

  @override
  String get coursePlanFindOther => '검색어 바꾸기';

  @override
  String get coursePlanReady => '연결된 장소는 공유할 때 지도 링크가 함께 나가요.';

  @override
  String get coursePlanQuickAdd => '장소 목록으로 시작';

  @override
  String get coursePlanReviewPin => '지도에서 위치 확인';

  @override
  String get coursePlanNotFound => '검색 결과 없음 · 다시 찾기';

  @override
  String get paceTitle => '이동과 체류 시간';

  @override
  String get pacePlan => '이동시간으로 일정 맞추기';

  @override
  String get paceHelp =>
      '직접 적은 시각은 약속으로 두고, 예상 시각은 다시 계산해요. 구간마다 이동과 체류 시간을 확인하세요.';

  @override
  String get paceOnlyTimes => '빈칸과 예상 시각만 다시 채워요. 이동·체류 시간은 이 화면에서만 사용해요.';

  @override
  String get paceStart => '첫 장소 도착';

  @override
  String get paceBuffer => '예약 전 여유';

  @override
  String get paceWalk => '도보';

  @override
  String get paceDrive => '자동차';

  @override
  String get paceTransit => '대중교통';

  @override
  String paceMove(int minutes) {
    return '이동 $minutes분';
  }

  @override
  String paceVisit(int minutes) {
    return '체류 $minutes분';
  }

  @override
  String paceMin(int n) {
    return '$n분';
  }

  @override
  String get paceEstimate => '직선거리로 도보 시간 채우기';

  @override
  String get paceEstimateHint => '시속 4km로 직선거리를 걷는 가정이에요. 신호와 우회는 지도에서 확인하세요.';

  @override
  String get paceSourceManual => '직접 입력';

  @override
  String get paceSourceWalk => '직선 도보 추정';

  @override
  String paceSourceLive(String provider) {
    return '지금 조회 · $provider';
  }

  @override
  String paceApiHint(String provider) {
    return '조회하면 출발·도착 위치 또는 장소 ID를 $provider에 보내요. 현재 기준이라 여행 당일과 다를 수 있어요.';
  }

  @override
  String paceFetch(int count) {
    return '$count개 구간 조회';
  }

  @override
  String get paceFetchOne => '이 구간 다시 조회';

  @override
  String get paceFetchFailed => '조회하지 못한 구간은 지도에서 확인한 시간을 입력하세요.';

  @override
  String paceMissing(int count) {
    return '이동시간 $count개 필요';
  }

  @override
  String paceEnd(String time) {
    return '$time 마지막 장소 도착';
  }

  @override
  String get paceMidnight => '자정을 넘는 일정이에요. 시간을 줄이거나 다음 날로 나눠 보세요.';

  @override
  String get paceEnter => '이동시간 입력';

  @override
  String get paceStay => '머무는 시간';

  @override
  String paceLate(String time, int n) {
    return '$time 도착 예상 · $n분 늦어요';
  }

  @override
  String paceWarn(int count) {
    return '$count곳 예약에 늦어요';
  }

  @override
  String paceMargin(String time, int n) {
    return '$time 도착 예상 · $n분 여유';
  }

  @override
  String paceFix(int n) {
    return '체류 $n분 줄여 여유 확보';
  }

  @override
  String get paceFixed => '예약 유지';

  @override
  String get paceReview => '시간표에 적용';

  @override
  String get paceNothing => '시각 확인 완료';

  @override
  String paceCheck(String place) {
    return '$place까지 이동';
  }

  @override
  String get paceHint => '분 단위';

  @override
  String paceRange(int min) {
    return '$min~1,439분으로 입력해 주세요.';
  }

  @override
  String get paceUndo => '체류시간 되돌리기';

  @override
  String get paceNoTime => '앞 구간 확인 필요';

  @override
  String paceOvernight(String time) {
    return '다음 날 $time';
  }

  @override
  String get paceMayWalk => '도보 추정치가 있어요.';

  @override
  String get paceReviewEdit => '예약을 지키려면 앞 일정이나 이동수단을 조정해 보세요.';

  @override
  String get paceAllSet => '마칠 때까지';

  @override
  String get goMode => '여행 모드';

  @override
  String get goNext => '다음 목적지';

  @override
  String goCount(int done, int total) {
    return '$done/$total곳 방문';
  }

  @override
  String get goVisit => '다녀왔어요 · 다음 장소';

  @override
  String get goComplete => '오늘 일정 완료';

  @override
  String get goReady => '사진과 함께 오늘을 남겨 보세요.';

  @override
  String get goNow => '현재 위치에서 다시 짜기';

  @override
  String get goPrivacy =>
      '현재 위치를 한 번만 확인해 남은 장소의 직선거리를 비교해요. 위치는 기기에 저장하거나 공유하지 않아요.';

  @override
  String get goDisabled => '위치 서비스가 꺼져 있어요. 기존 순서로 계속할 수 있어요.';

  @override
  String get goDenied => '위치 접근을 허용하면 지금 있는 곳에서 다시 짤 수 있어요.';

  @override
  String get goBlocked => '기기 설정에서 이 앱의 위치 접근을 허용해 주세요.';

  @override
  String get goUnavailable => '위치를 확인하지 못했어요. 다시 시도해 주세요.';

  @override
  String get goMissing => '남은 장소의 위치를 모두 연결하면 동선을 다시 짤 수 있어요.';

  @override
  String get goCurrent => '현재 위치 기준 직선거리';

  @override
  String get goNone => '남은 순서를 바꿔도 직선거리가 짧아지지 않아요.';

  @override
  String get goKeep => '다녀온 곳과 직접 정한 약속, 순서를 고정한 곳은 그대로 둬요.';

  @override
  String get goStart => '지금 위치';

  @override
  String goEstimate(int n) {
    return '도보 약 $n분 · 직선거리 기준';
  }

  @override
  String get goCheckLeave => '출발 시각 계산';

  @override
  String goLeave(String time) {
    return '여유 10분 포함 · $time 출발';
  }

  @override
  String get goOther => '나머지 일정';

  @override
  String get goShow => '일정 지도 열기';

  @override
  String get goSeen => '다녀온 곳';

  @override
  String get goRevert => '이전 동선 복원';

  @override
  String get goLiveId => '목적지 변경';

  @override
  String goDirections(String map) {
    return '$map 길찾기';
  }

  @override
  String get goDomestic => '카카오맵';

  @override
  String get goAbroad => '구글맵';

  @override
  String get goAuto => '예약 시간은 현지 시각으로 확인하세요.';

  @override
  String get storyTitle => '여행 돌아보기';

  @override
  String get storyMap => '다녀온 곳 지도';

  @override
  String storyJourney(int days, int stops, int photos) {
    return '$days일의 기록 · $stops곳 · 사진 $photos장';
  }

  @override
  String get storyVisited => '방문 표시한 곳만 일정 순서로 이었어요.';

  @override
  String storyMissing(int n) {
    return '위치가 있는 $n곳만 표시했어요.';
  }

  @override
  String get storyReplay => '다녀온 곳으로 새 여행';

  @override
  String get storyShare => '다녀온 코스 추천하기';

  @override
  String get storyShareHint =>
      '다녀온 곳의 이름과 지도 링크만 추천해요. 여행 날짜, 시각, 사진, 메모, 일기는 빠져요.';

  @override
  String get storyYear => '지난 오늘의 여행';

  @override
  String get storyUnmapped => '지도 위치를 확인할 수 없어요. 방문 목록은 그대로 볼 수 있어요.';

  @override
  String get storyDetails => '이날 일기 열기';

  @override
  String get paceApproximate => '예상 시각 · 고정하면 유지';

  @override
  String get paceRecalculate => '순서를 바꾸면 남은 장소의 예상 시각은 비워요. 직접 지정한 시각은 유지해요.';

  @override
  String coursePlanSavedReview(int n) {
    return '예전 여행에서 찾은 $n곳 확인';
  }

  @override
  String get coursePlanSavedCheck => '같은 이름의 다른 지점일 수 있어요. 이번에도 갈 곳만 선택하세요.';

  @override
  String coursePlanSavedAccept(int n) {
    return '선택한 $n곳 연결';
  }

  @override
  String courseMapLine(int n) {
    return '$n번째 줄을 확인하세요. 카카오맵이나 Google 지도 링크 앞에 장소 이름을 적어 주세요.';
  }

  @override
  String paceFromLast(String time) {
    return '직전 장소에서 $time까지 출발';
  }

  @override
  String get courseFirstDayOnly => '장소를 1일차에 담고 나머지 날은 비워 둬요.';

  @override
  String get courseSetAside => '목록 잠시 빼두기';

  @override
  String get coursePinPaste => '지도 링크나 좌표로 연결';

  @override
  String get coursePinHelp =>
      '위도, 경도 또는 장소 ID가 들어 있는 카카오맵·Google 지도 링크를 붙여넣으세요. 단축 링크는 위치를 확인할 수 없어요.';

  @override
  String get coursePinInvalid => '위치와 여행지가 맞는지, 링크에 장소 ID가 있는지 확인하세요.';

  @override
  String get coursePinPlaceholder => '예) 35.1587, 129.1604';

  @override
  String get coursePinConnect => '이 위치 연결';

  @override
  String get goToday => '오늘 일정 · 여행 모드 열기';

  @override
  String pacePostpone(String name, String day) {
    return '$day로 미루기 · $name';
  }

  @override
  String paceMoved(String day) {
    return '$day로 옮겼어요.';
  }

  @override
  String paceMoveInfo(String day) {
    return '$day 맨 뒤에 시각 없이 추가해요. 오늘의 예상 시각도 함께 저장해요. 다음 날의 이동시간은 따로 확인하세요.';
  }

  @override
  String get paceDirect => '바뀐 구간의 이동시간';

  @override
  String get paceMoveConfirm => '이동하고 시간표 저장';

  @override
  String get paceOtherLate => '다른 예약에 늦거나 자정을 넘어요. 다른 구간도 먼저 확인하세요.';

  @override
  String get paceBeforeMove => '시간표를 먼저 저장하고 다시 열면 다음 날로 옮길 수 있어요.';

  @override
  String get paceMoveRemaining => '나머지 구간의 이동시간을 입력하면 다음 날로 미룰 수 있어요.';

  @override
  String get paceMoveUndo => '되돌리기';

  @override
  String get coursePlanNoCoords => '길찾기 링크는 있어요. 순서를 비교하려면 각 장소의 위치를 확인하세요.';

  @override
  String get coursePlanPinEdit => '위치 바꾸기';

  @override
  String get coursePlanInput => '입력한 위치로 복원';

  @override
  String get coursePlanHotel => '숙소';

  @override
  String coursePlanWaypoints(int n, String distance) {
    return '$n곳 · 직선 $distance';
  }

  @override
  String get goFind => '길찾기 위치 연결';

  @override
  String get goHereToStop => '현재 위치에서 도보 시간 보기';

  @override
  String get goNeedsOthers => '다른 장소도 연결하면 남은 동선을 다시 짤 수 있어요.';

  @override
  String get pacePlaceShift => '다른 날로 옮기면 예상 시각은 비워요.';

  @override
  String get paceEstimateLabel => '예상 시각';

  @override
  String get courseResumeList => '빼둔 장소 목록 다시 열기';

  @override
  String get timedWalkHint =>
      '입력한 시간과 직선 도보 추정치(시속 4km)로 비교해요. 실제 길은 지도에서 확인하세요.';

  @override
  String get timedBlocked => '예약 여유, 영업시간 또는 마지막 도착 시각을 확인하세요.';

  @override
  String timedReady(int n) {
    return '시간 조건 충족 예상 · 예약 전 여유 $n분 기준';
  }

  @override
  String get timedRelease => '예약 시각은 지키고 순서만 다시 비교';

  @override
  String get timedDetour => '시간을 맞추려면 이 순서가 좋아요.';

  @override
  String get unverifiedClosedDays => '여행 날짜를 정하면 정기 휴무도 확인해요.';

  @override
  String get checkOpeningHours => '영업시간 확인 필요';

  @override
  String get timedCourse => '입력한 시간과 직선 도보 추정치를 반영했어요.';

  @override
  String timedCourseConflict(String days) {
    return '$days · 예약 여유, 영업시간 또는 도착 마감을 맞추기 어려워요. 일차와 순서를 확인하세요.';
  }

  @override
  String planClear(String label) {
    return '$label 지우기';
  }

  @override
  String get planBounds => '출발·마감 설정';

  @override
  String planBoundsHint(String place) {
    return '첫 장소에서 시작할 수 있는 시각과 기차·비행기 출발 시각 등을 정해요. 마지막 장소인 ‘$place’까지 가는 시간을 확인해요.';
  }

  @override
  String get planEarliest => '첫 장소 도착 가능 시각';

  @override
  String get planEnd => '교통편 출발 또는 일정 마감';

  @override
  String get planReserve => '미리 도착할 시간';

  @override
  String planReach(String place, String time) {
    return '$place · $time까지 도착';
  }

  @override
  String get planBoundsInvalid => '첫 장소 도착보다 마감이 빨라요. 시각이나 여유 시간을 조정하세요.';

  @override
  String get planHoursHelp =>
      '직접 확인한 현지 영업시간과 정기 휴무를 입력하세요. 임시 휴무나 심야 영업은 지도에서 확인해 주세요.';

  @override
  String get planViewHours => '지도에서 장소 확인';

  @override
  String get planOpen => '영업 시작';

  @override
  String get planClose => '영업 종료';

  @override
  String get planDaysOff => '정기 휴무일';

  @override
  String get planHoursInvalid => '영업 종료는 시작보다 늦어야 해요.';

  @override
  String get planClearHours => '영업시간과 휴무 지우기';

  @override
  String get planHours => '영업시간';

  @override
  String planOff(String days) {
    return '$days 휴무';
  }

  @override
  String get planClosed => '이날은 정기 휴무예요.';

  @override
  String get planTooEarly => '예약이 영업 시작보다 빨라요.';

  @override
  String get planTooLate => '영업 종료까지 방문을 마치기 어려워요.';

  @override
  String planWait(int n) {
    return '영업 시작까지 $n분 대기';
  }

  @override
  String planMissed(int n) {
    return '마지막 도착 시각보다 $n분 늦어요';
  }

  @override
  String get paceSettingsPending => '이동·체류와 영업시간 설정도 함께 저장해요.';

  @override
  String get paceSettingsSaved => '일정 계산에 쓴 입력값을 이 기기에 저장했어요.';

  @override
  String get paceSaveAll => '시간표와 설정 저장';

  @override
  String get paceRemember =>
      '시간표를 저장하면 직접 입력한 시간과 이동수단을 기억해요. 지도 조회 결과는 저장하지 않아요.';

  @override
  String get paceKeep => '조건만 적용하고 기존 예상 시각 비우기';

  @override
  String get paceApplyConditions => '계산 조건 적용';

  @override
  String delayStart(String place, String time) {
    return '$place 도착 예상 · $time';
  }

  @override
  String get delayPreview => '남은 일정 미리보기';

  @override
  String get delayTitle => '늦어졌어요';

  @override
  String delayBase(String place, String time) {
    return '$place · $time 기준';
  }

  @override
  String get delayHelp =>
      '첫 미방문 장소에 얼마나 늦게 도착하나요? 남은 일정만 다시 계산해요. 이동시간이 비어 있는 도보 구간은 직선거리로 추정해요.';

  @override
  String get delayNoTime => '예정 시각이 없어 기준을 임시로 잡았어요. 예상 도착 시각을 직접 정할 수 있어요.';

  @override
  String get delayChoose => '예상 도착 시각 직접 선택';

  @override
  String get delayNoChange => '바꿀 예상 시각이 없어요. 예약은 그대로예요.';

  @override
  String get delayKeep => '다녀온 장소와 직접 정한 예약 시각은 그대로 둬요.';

  @override
  String get delaySave => '남은 시간표 저장';

  @override
  String get delaySaved => '남은 일정을 조정했어요.';

  @override
  String get draftFailed => '임시저장을 확인할 수 없어요.';

  @override
  String draftContinue(int n) {
    return '작성 중인 여행 $n개';
  }

  @override
  String get draftUntitled => '이름 없는 여행';

  @override
  String draftSummary(int days, int n) {
    return '$days일 · 장소 $n곳';
  }

  @override
  String get draftRemove => '초안 삭제';

  @override
  String get draftRemoveCheck => '작성 중인 이 여행을 지울까요?';

  @override
  String get draftRestored => '작성하던 여행을 불러왔어요.';

  @override
  String get draftSaved => '이 기기에 임시저장됨';

  @override
  String get resetBookingDays => '빈 일차가 있어요 · 예약일 다시 정하기';

  @override
  String get bookingAuto => '예약일 자동 배치';

  @override
  String bookingFixed(String day) {
    return '$day에 예약 고정';
  }

  @override
  String get wishTitle => '장소 후보 보관함';

  @override
  String get wishExists => '이미 보관한 후보예요.';

  @override
  String get wishSaved => '장소 후보로 보관했어요.';

  @override
  String get wishNameRequired => '후보로 보관하려면 이름을 입력하세요.';

  @override
  String get wishStore => '후보로 보관';

  @override
  String wishRemoveCheck(int n) {
    return '후보 $n곳을 보관함에서 뺄까요?';
  }

  @override
  String get wishRemoveHint => '이미 일정에 넣은 장소는 그대로 남아요.';

  @override
  String get wishRemove => '보관함에서 빼기';

  @override
  String wishConfirm(int n) {
    return '$n곳을 일정에 추가할까요?';
  }

  @override
  String get wishKeep =>
      '일차 끝에 추가해요. 도착 마감이 있는 날은 마지막 목적지 앞에 넣어요. 후보는 보관함에 남아요.';

  @override
  String wishAlreadyPlanned(String places) {
    return '이미 일정에 있어요 · $places';
  }

  @override
  String get wishAddPlan => '일정에 추가';

  @override
  String get wishReload => '후보 다시 불러오기';

  @override
  String get wishHelp => '날짜는 나중에 정해도 돼요. 가고 싶은 곳을 모은 뒤 골라서 일정을 짜세요.';

  @override
  String get wishPlaceholder => '장소 이름 · 여러 곳은 한 줄에 하나씩';

  @override
  String get wishPaste => '목록 가져오기';

  @override
  String get wishNone => '선택 해제';

  @override
  String get wishAll => '모두 선택';

  @override
  String get wishEmpty => '아직 모아 둔 곳이 없어요.\n검색한 장소도 여기에 보관할 수 있어요.';

  @override
  String wishCount(int n, int count) {
    return '후보 $n곳 · $count곳 선택';
  }

  @override
  String get wishLinked => '지도 연결됨';

  @override
  String get wishName => '이름만 저장';

  @override
  String wishFrom(String day) {
    return '$day부터 추가';
  }

  @override
  String wishAppend(int n) {
    return '선택한 $n곳 바로 추가';
  }

  @override
  String get wishPlan => '위치 연결하고 동선 짜기';

  @override
  String get wishAdded => '선택한 후보를 일정에 추가했어요.';

  @override
  String get shareCompact => '한 곳만';

  @override
  String get shareOnlyDirection => '길찾기 링크를 보낼 장소';

  @override
  String get cardAddLink => '이 장의 길찾기 한 곳 함께 보내기';

  @override
  String get cardLinkHint => '이미지와 별도로 글을 첨부해요. 받는 앱에 따라 링크가 빠질 수 있어요.';

  @override
  String get photoLinkPlace => '장소 연결';

  @override
  String get photoUnlinkPlace => '연결 해제';

  @override
  String get photoPlaceHint =>
      '이날의 장소를 고르면 앨범에서 장소 이름으로 찾을 수 있어요. 방문 체크는 그대로예요.';

  @override
  String photoPlaceNamed(String name) {
    return '$name · 변경';
  }

  @override
  String get recapFinished => '이번 여행의 기록';

  @override
  String recapProgress(int total, int done) {
    return '전체 $total곳 중 $done곳 방문 체크';
  }

  @override
  String recapHighlight(int day) {
    return '$day일차에 사진을 가장 많이 남겼어요';
  }

  @override
  String recapKept(int photos, int entries) {
    return '사진 $photos장 · 일기 $entries일';
  }

  @override
  String recapLeft(int n) {
    return '방문 체크하지 않은 $n곳으로 새 일정 짜기';
  }

  @override
  String recapPreview(int day) {
    return '$day일차 사진 보기';
  }

  @override
  String get timedUnknown =>
      '입력하지 않은 이동 시간이 있어요. 이동과 체류 시간에서 확인하면 순서를 다시 비교할 수 있어요.';

  @override
  String get timedLimitLocked => '마지막 도착 시각을 지키기 위해 도착지를 고정했어요.';

  @override
  String timedStartBy(String time) {
    return '$time 출발 기준';
  }

  @override
  String get timedKeepOrder => '시각 유지하고 순서 적용';

  @override
  String get timedEditOrder => '계속 조정';

  @override
  String get timedCourseConfirm => '시간을 다시 확인해 주세요';

  @override
  String get timedCourseHotel =>
      '숙소에서 바로 출발해요. 입력한 숙소 체류 시간과 영업시간은 돌아올 때만 적용해요.';

  @override
  String delayFirstLate(int n) {
    return '첫 예약보다 $n분 늦어요. 예약은 그대로 두고 그다음 일정부터 다시 계산해요.';
  }

  @override
  String get delayEstimate => '앞선 일정과 입력한 이동 시간 또는 직선 도보 시간을 기준으로 계산했어요.';

  @override
  String get planDayCopyReset => '날짜나 숙소를 새로 나누면 기존 출발·마감과 구간 설정은 적용되지 않아요.';

  @override
  String photoSearchMatch(String name, int count) {
    return '$name 사진 $count장 보기';
  }

  @override
  String photoSearchGroup(int count) {
    return '검색한 장소의 사진 $count장 보기';
  }

  @override
  String get paceRestoreCheck =>
      '시간표와 이동·체류 시간, 영업시간 설정을 저장 전 상태로 되돌릴까요? 이미 보낸 공지는 그대로 남아요.';

  @override
  String get paceSavedOnly => '계산 조건을 저장했어요';

  @override
  String get draftUnreadable => '열 수 없는 여행 초안';

  @override
  String get draftUnavailable => '저장된 내용은 이 기기에 남아 있어요.';

  @override
  String wishUnreadable(int n) {
    return '후보 $n개는 열 수 없어 따로 보존했어요. 나머지 장소는 계속 사용할 수 있어요.';
  }

  @override
  String get wishClean => '열 수 없는 항목 지우기';

  @override
  String get wishCleanCheck => '읽을 수 없는 항목은 복구할 수 없게 돼요. 나머지 장소와 일정은 그대로 남아요.';

  @override
  String wishCarry(int n) {
    return '여행을 만들면 빼둔 $n곳이 후보 보관함에 남아요.';
  }

  @override
  String get planOffline => '지도 없이도 일정을 만들 수 있어요';

  @override
  String get retryPlanningMap => '지도 다시 열기';

  @override
  String get startLocalDay => '도시를 고르거나 장소를 먼저 담아보세요.';

  @override
  String get planOpenDays => '정기 휴무를 피해 예약 없는 장소의 날짜를 조정했어요.';
}
