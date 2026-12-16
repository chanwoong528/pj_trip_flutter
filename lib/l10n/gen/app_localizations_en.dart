// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Trip Scheduler';

  @override
  String get myTrips => 'My Trips';

  @override
  String get heroTitle => 'Where to next?';

  @override
  String get heroSubtitle =>
      'Add places and times, then share your plan with friends.';

  @override
  String get findTrips => 'Find a trip';

  @override
  String get findTripsHint => 'Trip, place or year';

  @override
  String get noMatchingTrips => 'No matching trips.';

  @override
  String get createTrip => 'Create Trip';

  @override
  String get noTrips => 'No trips planned yet';

  @override
  String get departuresCode => 'DEPARTURES';

  @override
  String get departuresTitle => 'Where to next?';

  @override
  String planTripTo(String city, String needsEuro) {
    return 'Plan a trip to $city';
  }

  @override
  String tripDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String tripPlaceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '1 place',
      zero: 'No places',
    );
    return '$_temp0';
  }

  @override
  String get openTravel => 'Open';

  @override
  String get decreaseDay => 'Remove a day';

  @override
  String get increaseDay => 'Add a day';

  @override
  String get setStartDate => 'Set start date (optional)';

  @override
  String get enterTripName => 'Please enter a trip name.';

  @override
  String get backupAllTrips => 'Back up all trips';

  @override
  String get importAction => 'Import';

  @override
  String importConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trips',
      one: '1 trip',
    );
    return 'This will add $_temp0.';
  }

  @override
  String importLegacyNotice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '1 place',
    );
    return '($_temp0 from an older backup will need to be relinked.)';
  }

  @override
  String get importDuplicateNotice =>
      'Your existing trips stay as they are. Importing the same backup again will add duplicate trips.';

  @override
  String get restoreEmpty => 'This backup has no trips.';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get share => 'Share';

  @override
  String get whereTo => 'Where do you want to go?';

  @override
  String get quickDestinations => 'Quick picks';

  @override
  String get howManyDays => 'Duration';

  @override
  String get tripNameLabel => 'Trip name';

  @override
  String get startDateLabel => 'Start date (optional)';

  @override
  String get startDateNotSet => 'No start date';

  @override
  String get clearDate => 'Clear date';

  @override
  String get noTravelInfo => 'No travel information';

  @override
  String get searchPlaceHint => 'Place name';

  @override
  String get searchResultHere => 'Check the place name, then search.';

  @override
  String get pastePlaceGuide =>
      'Paste a place from a maps app to fill in just the name.';

  @override
  String get pastePlace => 'Paste a place';

  @override
  String get pastePlaceUnavailable =>
      'No text to paste. Copy a place name or type it here.';

  @override
  String get searchResults => 'Search results';

  @override
  String get noSearchResults => 'No results found';

  @override
  String get searchFailed =>
      'Search failed. Check your connection and try again.';

  @override
  String get errorOccurred => 'Something went wrong. Please try again.';

  @override
  String dayLabel(int day) {
    return 'Day $day';
  }

  @override
  String deleteTravelConfirm(String name) {
    return 'Delete \"$name\" and all its places, journal entries and in-app photos?';
  }

  @override
  String travelDeleted(String name) {
    return '$name deleted.';
  }

  @override
  String get noPlacesYet => 'No places added yet';

  @override
  String get directions => 'Directions';

  @override
  String get directionsFailed => 'Could not open a maps app.';

  @override
  String get mapUnavailable => 'Map unavailable';

  @override
  String get memo => 'Memo';

  @override
  String get memoHint => 'Reservation, things to bring, etc.';

  @override
  String get visitTime => 'Visit time';

  @override
  String get visitTimeNotSet => 'Not set';

  @override
  String get clearTime => 'Clear time';

  @override
  String get moveToDay => 'Day';

  @override
  String get editTravel => 'Edit trip info';

  @override
  String get addDay => 'Add a day';

  @override
  String get deleteDay => 'Delete this day';

  @override
  String deleteDayConfirm(int day) {
    return 'Delete Day $day and all its places, journal entries and in-app photos?';
  }

  @override
  String maxDaysReached(int max) {
    return 'A trip can have up to $max days.';
  }

  @override
  String get exportBackup => 'Export backup';

  @override
  String get exportAction => 'Export';

  @override
  String get exportBackupNotice =>
      'Includes all trips, private memos, journal entries, moods and visits. To send an itinerary to friends, use Share on the trip card.';

  @override
  String get importBackup => 'Import backup';

  @override
  String get backupFailed => 'Could not create the backup.';

  @override
  String restoreDone(int count) {
    return '$count trip(s) imported.';
  }

  @override
  String get restoreFailed => 'This is not a valid backup file.';

  @override
  String get more => 'More';

  @override
  String get homeMenu => 'Backups and data sources';

  @override
  String placeLabel(int order) {
    return 'Place $order';
  }

  @override
  String get relinkNeeded => 'Please reconnect the location';

  @override
  String get statusNameOnly => 'Name only';

  @override
  String get statusNameOnlyHint =>
      'Link a location to see it on the map and get directions.';

  @override
  String get connectPlace => 'Link to a location';

  @override
  String addNameOnly(int day) {
    return 'Add name only to Day $day';
  }

  @override
  String get relinkPlace => 'Search again to reconnect';

  @override
  String get statusOffline => 'Offline';

  @override
  String get statusOfflineHint =>
      'You\'re offline. Names and addresses appear when you\'re connected.';

  @override
  String get statusNotFound => 'Not found';

  @override
  String get statusNotFoundHint =>
      'This place couldn\'t be found. It may have closed or changed.';

  @override
  String get statusQuotaExceeded => 'Lookup limit reached';

  @override
  String get statusQuotaExceededHint =>
      'The place lookup limit was reached. Your saved names, order and memos are still here.';

  @override
  String get statusUnlinked => 'Not linked';

  @override
  String get statusFailed => 'Couldn\'t load';

  @override
  String get statusFailedHint => 'Couldn\'t load the place details.';

  @override
  String get myLabel => 'Your name for this place';

  @override
  String get myLabelHelper =>
      'This name appears in your list and shared itinerary.';

  @override
  String get saveOnlineNotice =>
      'The place name, address and map position are shown when you\'re online.';

  @override
  String get longPressKoreaNotice =>
      'Points picked on the search map can\'t be saved. Use Drop a pin instead.';

  @override
  String get manualPin => 'Drop a pin';

  @override
  String get manualPinGuide => 'Tap the map to choose a spot.';

  @override
  String get manualPinOfflineGuide =>
      'Save the name now and link a location later.';

  @override
  String get saveNameOnly => 'Add name only';

  @override
  String get manualPinNameHint =>
      'Name for this spot (e.g. cafe near the hotel)';

  @override
  String get manualPinNeedPoint => 'Tap a spot on the map first.';

  @override
  String get openInKakaoMap => 'Open in KakaoMap';

  @override
  String get openInGoogleMaps => 'Open in Google Maps';

  @override
  String get openInMap => 'Open in map';

  @override
  String get dataSources => 'Data sources';

  @override
  String get dataSourcesIntro =>
      'This app uses maps and place data from the services below.';

  @override
  String get dataSourceOsmTitle => 'OpenStreetMap';

  @override
  String get dataSourceOsmBody =>
      'Destination (city) search: © OpenStreetMap contributors. Data is available under the Open Database License (ODbL).';

  @override
  String get dataSourceGoogleTitle => 'Google';

  @override
  String get dataSourceGoogleBody =>
      'Maps and place data outside Korea: Google Maps Platform. Map data © Google.';

  @override
  String get dataSourceKakaoTitle => 'Kakao';

  @override
  String get dataSourceKakaoBody =>
      'Place search: KakaoMap Open API. Maps in Korea: KakaoMap.';

  @override
  String get openLicensePage => 'View license';

  @override
  String get poweredByGoogle => 'Powered by Google';

  @override
  String mapPinsReady(int ready, int total) {
    return 'Showing $ready of $total places on the map';
  }

  @override
  String get placeFallback => 'Place';

  @override
  String get searchPlace => 'Search places';

  @override
  String addToDay(int day) {
    return 'Add to Day $day';
  }

  @override
  String addToDayShort(int day) {
    return 'Add to Day $day';
  }

  @override
  String get addedMark => 'Added ✓';

  @override
  String addedToDay(int day) {
    return 'Added to Day $day';
  }

  @override
  String get undo => 'Undo';

  @override
  String get targetDay => 'Add to';

  @override
  String get manualPinFromSearch => 'Can\'t find it? Drop a pin on the map';

  @override
  String get emptyDayTitle => 'No places in this day yet';

  @override
  String get firstPlaceHint => 'Add your first place';

  @override
  String get travelSavedOpenFailed =>
      'Your trip was saved. Try opening it again.';

  @override
  String get reopenTrip => 'Open trip again';

  @override
  String get pickOnMap => 'Drop a pin on the map';

  @override
  String deletePlaceConfirm(String name, int day) {
    return 'Delete ‘$name’ from Day $day?';
  }

  @override
  String get discardChangesTitle => 'You have unsaved changes';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get discardChanges => 'Discard changes';

  @override
  String get retry => 'Try again';

  @override
  String searchFailedFor(String query) {
    return 'Couldn\'t search for ‘$query’. Check your connection and try again.';
  }

  @override
  String reorderHandle(String name) {
    return 'Reorder $name';
  }

  @override
  String get addDayShort => 'Day';

  @override
  String get homeTitle => 'Trips';

  @override
  String get createNewTrip => 'New Trip';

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
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stops',
      one: '1 stop',
    );
    return '$_temp0';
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
      other: 'Departs in $days days',
      one: 'Departs in 1 day',
      zero: 'Departs today',
    );
    return '$_temp0';
  }

  @override
  String get ticketDoneSemantics => 'Past trip';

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
  String get departureCity => 'Seoul';

  @override
  String get sharePreviewTitle => 'Preview before sending';

  @override
  String shareModifiedAt(String dateTime) {
    return 'Last edited $dateTime';
  }

  @override
  String get shareAllDays => 'All days';

  @override
  String get viewItinerary => 'View itinerary';

  @override
  String get shareCopy => 'Copy';

  @override
  String get shareCopied => 'Copied';

  @override
  String get shareCopyFailed =>
      'Couldn’t copy the itinerary. Try again or press and hold the preview to copy it.';

  @override
  String get shareIncludeMemo => 'Include memos';

  @override
  String get shareIncludeAppLink => 'Include a link to the app';

  @override
  String get shareIncludeMemoHelper =>
      'Memos may be private notes. They are left out unless you turn this on.';

  @override
  String get shareSend => 'Send';

  @override
  String get searchQuotaExceeded =>
      'Place search is unavailable right now (usage limit reached). Your saved itinerary is still here.';

  @override
  String get pastedLinkOnly =>
      'A link alone can\'t be searched. Please type the place name.';

  @override
  String get photoAdd => 'Add photos';

  @override
  String get photoCamera => 'Take photos';

  @override
  String get photoPick => 'Import photos';

  @override
  String get photoDone => 'Done';

  @override
  String get photoHint =>
      'Every photo you take is saved to your library. Choose which ones to add to your itinerary on the next screen.';

  @override
  String get photoDenied =>
      'Camera unavailable. You can import photos from your library.';

  @override
  String get photoMore => 'Import more';

  @override
  String photoConfirm(int day, int count) {
    return 'Add $count to day $day';
  }

  @override
  String photoSuccess(int count, int day) {
    return 'Added $count to day $day';
  }

  @override
  String photoPartial(int total, int count) {
    return 'Added $count of $total';
  }

  @override
  String photoLabel(int day, int index, int total) {
    return 'Day $day photo $index of $total';
  }

  @override
  String get photoRemove => 'Remove from day';

  @override
  String get photoRemovePrompt =>
      'Remove from this day? The original stays in your library.';

  @override
  String photoResume(int count) {
    return 'Continue choosing photos ($count)';
  }

  @override
  String photoRetry(int count) {
    return 'Retry saving $count to your library';
  }

  @override
  String get photoDiscard => 'Discard drafts';

  @override
  String photoUsage(int count, int mb) {
    return 'Photos stored in app: $count · $mb MB';
  }

  @override
  String photoCount(int count) {
    return '$count photos';
  }

  @override
  String get photoError => 'Could not process the photo. Please try again.';

  @override
  String photoStripLabel(int count) {
    return 'PHOTOS · $count';
  }

  @override
  String photoDiscardUnsavedPrompt(int count) {
    return '$count originals that are not in your library will be permanently deleted.';
  }

  @override
  String photoDeleteUnsavedWarning(int count) {
    return '$count photos not saved to your library will also be deleted.';
  }

  @override
  String get shareItinerary => 'Share';

  @override
  String get photoSectionLabel => 'PHOTOS';

  @override
  String photoDraftPending(int count) {
    return '$count photo(s) not chosen yet';
  }

  @override
  String photoUnsavedPending(int count) {
    return '$count photo(s) not saved to your library';
  }

  @override
  String get photoResumeShort => 'Continue choosing';

  @override
  String get photoDiscardShort => 'Discard';

  @override
  String photoJump(int count) {
    return 'Photos $count ›';
  }

  @override
  String photoJumpSemantics(int count) {
    return 'Go to $count photo(s) of this day';
  }

  @override
  String photoDoneCount(int count) {
    return 'Done ($count)';
  }

  @override
  String photoViewerTitle(int day, int index, int total) {
    return 'Day $day · $index/$total';
  }

  @override
  String get photoShare => 'Share photo';

  @override
  String get photoShareTitle => 'Share photos';

  @override
  String get photoSelectAll => 'Select all';

  @override
  String get photoDeselectAll => 'Deselect all';

  @override
  String photoShareCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Share $count photos',
      one: 'Share 1 photo',
    );
    return '$_temp0';
  }

  @override
  String photoShareMissing(int index) {
    return 'Can’t open photo $index. Deselect it and try again.';
  }

  @override
  String get photoShareError =>
      'Couldn’t open the share sheet. Please try again.';

  @override
  String get placeCategory => 'Category';

  @override
  String get placeCategoryFood => 'Food';

  @override
  String get placeCategoryDrink => 'Cafe';

  @override
  String get placeCategorySight => 'Sights';

  @override
  String get placeCategoryStay => 'Stay';

  @override
  String get placeCategoryShop => 'Shopping';

  @override
  String get placeCategoryMove => 'Transit';

  @override
  String get placeCategoryEtc => 'Other';

  @override
  String placeCategoryAuto(String category) {
    return 'Auto · $category';
  }

  @override
  String get placeCategoryKeepAuto => 'Keep automatic';

  @override
  String get placeCategoryPickerTitle => 'Choose a category';

  @override
  String placeCategoryEditSemantics(String category) {
    return 'Category: $category. Double tap to change';
  }

  @override
  String visitTimeSpoken(String hour, String minute) {
    return '$hour:$minute';
  }

  @override
  String visitTimeSpokenHour(String hour) {
    return '$hour o\'clock';
  }

  @override
  String get showPlaceDetail => 'View details';

  @override
  String previousDayLastPlace(int day) {
    return 'Yesterday · last stop of Day $day';
  }

  @override
  String get previousDayBadge => 'Yday';

  @override
  String get startupFailedCode => 'DELAYED';

  @override
  String get startupFailedTitle => 'We couldn\'t get the app ready';

  @override
  String get startupFailedBody =>
      'Something went wrong while opening your saved trips. Please try again in a moment.';

  @override
  String get startupRetry => 'Try again';

  @override
  String get shareNothingToSend =>
      'There are no places to send yet. Add places to a day first.';

  @override
  String shareUnnamedPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places have no name',
      one: '1 place has no name',
    );
    return '$_temp0';
  }

  @override
  String get shareUnnamedPlacesHelper =>
      'The names you enter go into the message and are saved to these places.';

  @override
  String shareUnnamedPlaceField(String day, String place) {
    return '$day · $place';
  }

  @override
  String searchScopeNearby(String area) {
    return 'Results near $area';
  }

  @override
  String searchScopeWidened(String area) {
    return 'Few results near $area, so results from all of Korea follow';
  }

  @override
  String get searchScopeNationwide => 'Results from all of Korea';

  @override
  String get searchNationwide => 'Search all of Korea';

  @override
  String searchNearbyOnly(String area) {
    return 'Near $area only';
  }

  @override
  String get meetingAction => 'Meet up';

  @override
  String get meetingSaveFirst =>
      'Save changes first to include them in the meetup.';

  @override
  String get meetingChoose => 'Where will you meet?';

  @override
  String get meetingOnly => 'Edits here apply only to this message.';

  @override
  String get meetingPlace => 'Meeting point';

  @override
  String get meetingNameHint => 'A name your group will recognize';

  @override
  String get meetingTime => 'Meeting time';

  @override
  String get meetingSetTime => 'Set time';

  @override
  String get meetingLinkUnchanged =>
      'Changing the name keeps directions to the original place.';

  @override
  String meetingAdjust(int minutes) {
    return '+$minutes min';
  }

  @override
  String get meetingReset => 'Reset time';

  @override
  String get meetingNextDay => 'Next day';

  @override
  String get meetingChanged => 'New meetup time';

  @override
  String get meetingNote => 'Message for the group (optional)';

  @override
  String get meetingNoteHint => 'e.g. Meet outside Exit 2.';

  @override
  String get meetingNoLink =>
      'No map link is available. Add a landmark to help your group find you.';

  @override
  String get meetingShareFailed =>
      'Could not open sharing. Try copying the message.';

  @override
  String get scheduleSameTime => 'Same time';

  @override
  String get scheduleCheckOrder => 'Check order';

  @override
  String scheduleConflictPair(
    int firstOrder,
    String firstTime,
    int secondOrder,
    String secondTime,
  ) {
    return 'Stop $firstOrder at $firstTime → Stop $secondOrder at $secondTime';
  }

  @override
  String scheduleMore(int count) {
    return 'Show $count more';
  }

  @override
  String get scheduleLess => 'Show less';

  @override
  String get itineraryCards => 'Itinerary cards';

  @override
  String get cardSharePage => 'Share this page';

  @override
  String get cardPrivacy => 'Notes, photos and map links are left out.';

  @override
  String get cardRenderFailed => 'Could not create the image. Try again.';

  @override
  String get cardShareFailed => 'Could not share this image. Try again.';

  @override
  String get dayTiming => 'Schedule';

  @override
  String get timingTitle => 'Adjust times';

  @override
  String get timingPickDay => 'Choose a day to adjust';

  @override
  String get timingHint =>
      'Tap a stop to start there. Save a time lock to keep that time in future adjustments.';

  @override
  String get timingUndo => 'Undo last edit';

  @override
  String get timingReset => 'Reset edits';

  @override
  String get timingLock => 'Lock time';

  @override
  String get timingSkipEmpty => 'Skip when filling times';

  @override
  String get timingIncludeEmpty => 'Include when filling times';

  @override
  String get timingSkipped => 'Skip fill';

  @override
  String get timingLockSaved => 'Time locks saved';

  @override
  String get timingLocksSave => 'Save time locks';

  @override
  String get timingSaveAll => 'Save times and locks';

  @override
  String get timingDetailLock =>
      'This time stays fixed when adjusting the schedule. Clearing it also removes the lock.';

  @override
  String get timingRestoreAll => 'Restore previous settings';

  @override
  String get timingRestoreAllCheck =>
      'Restore the previous times and locks? Messages already sent will stay the same.';

  @override
  String get timingRestoredAll => 'Previous times and locks restored.';

  @override
  String timingLockProposal(String time) {
    return 'Lock at meetup time · $time';
  }

  @override
  String get mapPickStop => 'Choose a stop';

  @override
  String get mapNextStop => 'Next';

  @override
  String mapUntimedBetween(int count) {
    return '$count untimed in between';
  }

  @override
  String get mapConnect => 'Link place';

  @override
  String get mapTimeLocked => 'Locked time';

  @override
  String get mapChangeStop => 'Change stop';

  @override
  String get timingUnlock => 'Unlock time';

  @override
  String get timingSelect => 'Adjust from here';

  @override
  String timingFrom(int number) {
    return 'Adjust from stop $number';
  }

  @override
  String timingShift(int minutes) {
    return '$minutes min';
  }

  @override
  String get timingAuto => 'Fill missing times';

  @override
  String get timingStart => 'Start time';

  @override
  String get timingGap => 'Time between stops';

  @override
  String get timingApply => 'Apply';

  @override
  String get timingAutoHelp =>
      'Fill untimed stops from here. Each existing time sets the starting point for the next interval.';

  @override
  String get timingMidnight =>
      'This would cross midnight. Use a shorter interval or move the stop to another day.';

  @override
  String get timingConflict =>
      'Some times overlap or are out of order. Save anyway?';

  @override
  String timingSave(int count) {
    return 'Save changes ($count)';
  }

  @override
  String get timingSaved => 'Schedule saved';

  @override
  String get timingChanges => 'Schedule update';

  @override
  String get timingRevert => 'Restore previous times';

  @override
  String get timingRevertCheck =>
      'Restore all the times you just changed? Messages already sent will stay the same.';

  @override
  String get timingRestored => 'Previous times restored.';

  @override
  String get timingStale =>
      'The schedule has changed elsewhere. Close and reopen it to edit the latest version.';

  @override
  String get timingDone => 'Done';

  @override
  String get timingSend => 'Share changes';

  @override
  String get timingFixed => 'Locked';

  @override
  String get timingClear => 'Remove time';

  @override
  String get timingSet => 'Set time';

  @override
  String get timingSavedTime => 'Saved in schedule';

  @override
  String get timingOpen => 'Update schedule';

  @override
  String get timingDraft =>
      'Edits apply to this message. Choose Update schedule to save the new time.';

  @override
  String get timingNextDay =>
      'Next-day times are for this notice only. To move the stop, change its day in place details.';

  @override
  String get timingDraftHint =>
      'The name and message are for this notice only.';

  @override
  String cardSendAll(int count) {
    return 'Share all $count';
  }

  @override
  String timingContinue(String delta) {
    return 'Shift later stops $delta';
  }

  @override
  String get journalEditorTitle => 'Daily journal';

  @override
  String get journalMoodPrompt => 'How did you feel that day?';

  @override
  String get journalHint => 'Write about a moment you want to remember.';

  @override
  String get journalPrivate =>
      'Your journal and mood stay out of shared itineraries.';

  @override
  String get journalMoodHappy => 'Happy';

  @override
  String get journalMoodCalm => 'Calm';

  @override
  String get journalMoodExcited => 'Excited';

  @override
  String get journalMoodTired => 'Tired';

  @override
  String get journalMoodWistful => 'Wistful';

  @override
  String get journalSaveFailed => 'Couldn’t save. Your draft is still here.';

  @override
  String get journalClearTitle => 'Clear this day’s entry?';

  @override
  String get journalClearBody =>
      'Your journal and mood will be cleared. Photos and visits will stay.';

  @override
  String get journalName => 'Travel journal';

  @override
  String get journalShort => 'Journal';

  @override
  String get journalWrite => 'Write an entry';

  @override
  String get journalEdit => 'Edit entry';

  @override
  String get journalCover => 'Choose cover photo';

  @override
  String get journalSelectCover => 'A photo to remember the day';

  @override
  String get journalCoverDone => 'Cover photo saved.';

  @override
  String get journalWhere => 'Places I visited';

  @override
  String get journalWhereHint => 'Mark the places you actually visited.';

  @override
  String journalVisited(int count) {
    return '$count visited';
  }

  @override
  String get journalWritePrompt => 'What comes to mind first?';

  @override
  String get journalAddPrompt => 'Keep the day in a photo or a few words.';

  @override
  String get journalOpenAll => 'View all';

  @override
  String get journalAlbum => 'Memories';

  @override
  String get journalFind => 'Search trips, places and entries';

  @override
  String get journalNone => 'No memories yet.';

  @override
  String get journalRecall => 'Revisit a trip';

  @override
  String get journalPickTrip => 'Choose a trip to write about';

  @override
  String journalOnThisDay(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years years ago today',
      one: 'A year ago today',
    );
    return '$_temp0';
  }

  @override
  String get journalWriteAnother => 'Add a memory';

  @override
  String get journalNoResults => 'No matching memories.';

  @override
  String get journalPhotoHint => 'Remember it in photos';

  @override
  String get journalError => 'Couldn’t load your entries.';

  @override
  String get journalVisitedAction => 'Mark as visited';

  @override
  String get journalResetVisit => 'Unmark visit';

  @override
  String get journalAlbumCode => 'MEMORIES';

  @override
  String get sharePlaceView => 'View place';

  @override
  String get shareMapLinks => 'Map links';

  @override
  String get dayRoute => 'Route';

  @override
  String get routeTitle => 'Compare routes';

  @override
  String get routeBasis =>
      'Distances use straight lines between stops. Check the map app for roads and travel times.';

  @override
  String get routeCurrent => 'Current order';

  @override
  String get routeSuggested => 'Suggested order';

  @override
  String get routeNoChange => 'No shorter route found with these settings.';

  @override
  String get routeLockStart => 'Keep start';

  @override
  String get routeLockEnd => 'Keep end';

  @override
  String get routeLockTimes => 'Keep timed stops';

  @override
  String get routeLockHint =>
      'Tap a lock to keep a stop in its original position. Visit times stay the same.';

  @override
  String routeShorter(String distance) {
    return '$distance shorter';
  }

  @override
  String get routeUnmapped =>
      'The full distance is unavailable. Tap a missing stop to check its location.';

  @override
  String get routeCheck => 'Check location';

  @override
  String routeFrom(int n) {
    return 'Was #$n';
  }

  @override
  String get routeApply => 'Apply suggested order';

  @override
  String get routeApplied => 'Stop order updated.';

  @override
  String get routeRestore => 'Undo';

  @override
  String get routeRestored => 'Previous order restored.';

  @override
  String get routeStale =>
      'The trip has changed. Try again from the updated itinerary.';

  @override
  String get routeDirect => 'Total straight-line distance';

  @override
  String get journalVisitPrivacy =>
      'Visits and journal entries stay out of shared itineraries.';

  @override
  String shareMissingLinks(int count) {
    return 'Missing map links · $count';
  }

  @override
  String get shareMissingHint =>
      'Tap the stop on your map and link its location so others can get directions.';

  @override
  String get shareMissingShow => 'Show stops';

  @override
  String routeMissing(int count) {
    return '$count missing · Known segments only';
  }

  @override
  String get routePartial =>
      'Missing stops and their neighbors stay in place. Only connected segments are compared.';

  @override
  String routeLockOne(String name) {
    return 'Keep $name in its original position';
  }

  @override
  String routeUnlockOne(String name) {
    return 'Unlock $name';
  }

  @override
  String get routeLocksSave => 'Save fixed stops';

  @override
  String get routeLocksDone => 'Fixed stops saved.';

  @override
  String get routeLocksUndo => 'Previous settings restored.';

  @override
  String get routeBound => 'Stops next to missing locations stay in place.';

  @override
  String get exportPhotoOption => 'Include photos and cover choices (ZIP)';

  @override
  String get exportPhotoNotice =>
      'Includes app copies of photos and personal entries without encryption. Originals and drafts are excluded. Save the file somewhere private.';

  @override
  String get exportNoPhoto => 'Saves a JSON file without photos.';

  @override
  String importPhotos(int count) {
    return 'Includes $count photos and cover choices.';
  }

  @override
  String get backupBusy => 'Processing backup…';

  @override
  String get routeLoading => 'Looking up stops. Tap Route again in a moment.';

  @override
  String get photoBackupLimit =>
      'Up to 5,000 photos, 8 MB per file and 1 GB total.';

  @override
  String get photoBackupFailed =>
      'Could not back up photos. Check available storage, missing photos and size limits.';

  @override
  String get backupPhotoCheck => 'Review photos';

  @override
  String backupPhotoIssue(String travel, int day, int number) {
    return 'Photo $number on day $day of “$travel” could not be read. No incomplete backup was saved. Check that photo or export again without photos.';
  }

  @override
  String get courseImport => 'Import';

  @override
  String get courseImportTitle => 'Import a route';

  @override
  String get courseShareSource => 'Shared itinerary';

  @override
  String get courseListSource => 'Place list';

  @override
  String get coursePasteText => 'Paste and review';

  @override
  String get coursePasteGuide =>
      'Paste the itinerary you received, including its title and map links.';

  @override
  String get courseListGuide =>
      'Paste a list from chat, one place per line. Put times first and map links after the name or on the next line.';

  @override
  String get courseTextExample =>
      'Winter by the sea (Busan)\n\n[Day 2]\n1. 09:00 Haeundae Station\n2. Haeundae Beach';

  @override
  String get courseListExample =>
      '09:00 Haeundae Station\nHaeundae Beach\nMipo Station\n15:30 Café in Songjeong';

  @override
  String get courseInputError =>
      'Check the title, day headings and numbered stops. For names only, choose Place list.';

  @override
  String get courseTooLong =>
      'The text or place name is too long. Try one day at a time.';

  @override
  String get courseTooMany => 'You can add up to 200 places at a time.';

  @override
  String get courseListError =>
      'Open a numbered itinerary with day headings under Shared itinerary.';

  @override
  String get courseReview => 'Review route';

  @override
  String get courseNew => 'Create my trip';

  @override
  String get courseRevisit => 'Reuse this route';

  @override
  String get coursePrivacy =>
      'Only selected places and times are copied. Dates, private notes and photos stay out.';

  @override
  String get courseEditInput => 'Edit input';

  @override
  String get courseChooseDay => 'Days to include';

  @override
  String get courseAll => 'All days';

  @override
  String courseSaveCount(int count) {
    return 'Continue with $count stops';
  }

  @override
  String courseAddCount(String day, int count) {
    return 'Add $count stops to $day';
  }

  @override
  String courseAddedCount(String day, int count) {
    return 'Added $count stops to $day.';
  }

  @override
  String get courseAddList => 'Add multiple places';

  @override
  String get courseNamedOnly => 'Name only';

  @override
  String get courseConfirmedPin => 'Shared pin';

  @override
  String get courseGoogle => 'Google Maps';

  @override
  String get courseKakao => 'KakaoMap';

  @override
  String courseSelect(String place) {
    return 'Include $place';
  }

  @override
  String get courseEditStop => 'Check name and time';

  @override
  String get courseTimeHint => '24-hour time, e.g. 14:30';

  @override
  String get courseTimeInvalid => 'Enter a time from 00:00 to 23:59.';

  @override
  String get courseKeepTime => 'Keep visit times';

  @override
  String get courseMix =>
      'Some stops use a different map provider. Remove those links or uncheck the stops.';

  @override
  String get courseWrongCity =>
      'Choose a destination that matches the map links.';

  @override
  String get coursePickCity => 'Choose a destination for this route.';

  @override
  String get courseReviewInfo =>
      'Tap a name or time to edit. Choose a city to look up places and plan your route.';

  @override
  String courseSummary(String days, int count) {
    return '$days · $count stops · Review';
  }

  @override
  String courseRouteDiff(String before, String after) {
    return 'Straight line $before → $after';
  }

  @override
  String get courseRouteOriginal => 'Original order';

  @override
  String get courseRouteShorter => 'Suggested order';

  @override
  String get courseNoTime => 'Keep time in name';

  @override
  String get courseNameEmpty => 'Enter a place name.';

  @override
  String get routeNoSlots =>
      'All stops are fixed. Unlock at least two to compare their order.';

  @override
  String get routeOneSlot =>
      'Only one stop can move. Unlock one more to compare.';

  @override
  String get routeNotEnoughLocated =>
      'Two stops in the same mapped section must be free to move.';

  @override
  String routeAutoHint(String distance) {
    return 'Save $distance in a straight line · Compare';
  }

  @override
  String routeInsertHint(String distance) {
    return 'Move the last stop to save $distance in a straight line';
  }

  @override
  String get routeInsertTry => 'Try moving the last stop';

  @override
  String routeInsertDescription(String stop, String before) {
    return 'Place $stop after $before. The other stops keep their order and times.';
  }

  @override
  String get routeBackToCompare => 'Compare all stops';

  @override
  String get routeInsertionTitle => 'Place the last stop';

  @override
  String get routeInsertApply => 'Insert here';

  @override
  String get courseIncludeGuide => 'Include import instructions';

  @override
  String get courseIncludeDetail =>
      'Friends can open map links without installing this app.';

  @override
  String get courseGuideLine =>
      'Copy this message and tap Import on the home screen.';

  @override
  String get shareCurrentEmpty =>
      'No stops on this day. Select another day or all days.';

  @override
  String get memoryPass => 'Memory pass';

  @override
  String get memoryPassShare => 'Share pass';

  @override
  String get memoryPassShareBoth => 'Share pass and route';

  @override
  String get memoryPassGuide =>
      'Your pass includes only what you select. Your original photo and journal stay private.';

  @override
  String get memoryPassNote => 'Add a line to your pass';

  @override
  String get memoryPassNoteHint => 'The day we walked until sunset';

  @override
  String get memoryPassCity => 'A day away';

  @override
  String get memoryPassDate => 'Show the trip date';

  @override
  String get memoryPassPhoto => 'Pass photo';

  @override
  String get memoryPassNoPhoto => 'No photo';

  @override
  String get memoryPassPlaces => 'Choose places you visited';

  @override
  String get memoryPassNoStops =>
      'Mark places as visited in your journal to add them here.';

  @override
  String memoryPassMore(int count) {
    return '+$count more';
  }

  @override
  String get memoryPassCap =>
      'The pass shows four stops and the remaining count. The route text includes every selected stop.';

  @override
  String get memoryPassAttach => 'Attach route and directions';

  @override
  String get memoryPassTextInfo =>
      'Some apps accept only the image. You can also copy the route separately.';

  @override
  String get memoryPassCopy => 'Copy route';

  @override
  String get memoryPassPreview => 'Shared route preview';

  @override
  String get memoryPassPhotoFailed =>
      'This photo is unavailable. Choose another or make the pass without one.';

  @override
  String memoryPassPickPhoto(int number) {
    return 'Pass photo $number';
  }

  @override
  String get courseExampleTitle => 'Try a day in Busan';

  @override
  String get courseExampleDetail =>
      'Find a shorter route through six stops while keeping your appointments.';

  @override
  String get courseExampleNotice =>
      'These pins are approximate. Check them on a map before you save.';

  @override
  String get courseExampleBack => 'Back to input';

  @override
  String get courseInputPrivacy =>
      'The preview runs on your device. Leave personal messages out.';

  @override
  String routeLocateCount(int count) {
    return 'Check $count missing locations to compare routes';
  }

  @override
  String get routeShareNew => 'Share the updated route';

  @override
  String courseBadLine(int line) {
    return 'Check line $line. Remove any extra messages and check day and stop numbers.';
  }

  @override
  String get leaveTitle => 'When to leave';

  @override
  String get leaveRouteHint =>
      'Tap an appointment time to work out when to leave.';

  @override
  String leaveTarget(String time, String place) {
    return '$place by $time';
  }

  @override
  String get leaveGuide =>
      'Check the start point and travel mode in your maps app, then enter the travel time here.';

  @override
  String leaveVia(int count) {
    return 'Include travel and time spent at the $count stops along the way.';
  }

  @override
  String get leaveMinutes => 'Total travel time in minutes';

  @override
  String get leaveLimit =>
      'Travel and extra time must total no more than 1,440 minutes. Enter at least 1 travel minute.';

  @override
  String get leaveBuffer => 'Time to spare on arrival';

  @override
  String leaveBy(String time) {
    return 'Leave by $time';
  }

  @override
  String leavePrevDay(String time) {
    return 'Leave by $time the day before';
  }

  @override
  String leaveRemaining(String time, String duration) {
    return '$duration between your $time appointment and departure.';
  }

  @override
  String leaveTight(String time) {
    return 'You would have to leave right at your $time appointment.';
  }

  @override
  String leaveConflict(String time, String duration) {
    return 'You would need to leave $duration before your $time appointment. Adjust your schedule.';
  }

  @override
  String get leavePreview =>
      'Based on the times you enter. Your itinerary stays the same.';

  @override
  String leaveHours(int hours) {
    return '$hours hr';
  }

  @override
  String get pinSketch => 'Straight lines between pins';

  @override
  String get pinSketchOffline => 'Map unavailable · Pin route';

  @override
  String courseCopyTitle(String name) {
    return '$name (copy)';
  }

  @override
  String get coursePlanner => 'Places and route';

  @override
  String get coursePlanNow => 'Match places and plan';

  @override
  String get coursePlanAgain => 'Plan by day';

  @override
  String coursePlanOverview(int linked, int total) {
    return 'Directions for $linked of $total';
  }

  @override
  String get coursePlanPending =>
      'Review unmatched places first. Tap a stop to change the selection.';

  @override
  String get coursePlanLocal =>
      'Review past places first. Tap a new place to enter its map link or coordinates.';

  @override
  String coursePlanConsent(String provider) {
    return 'Search sends the names or IDs of places that need locations to $provider.';
  }

  @override
  String coursePlanSearch(int count) {
    return 'Search $count names';
  }

  @override
  String coursePlanBusy(int count, int total) {
    return 'Searching $count of $total';
  }

  @override
  String get coursePlanStop => 'Stop search';

  @override
  String coursePlanChoose(int count) {
    return '$count matches · Choose one';
  }

  @override
  String get coursePlanSelect => 'Choose a location';

  @override
  String get coursePlanNone => 'Try another search';

  @override
  String get coursePlanNameOnly => 'Keep name only';

  @override
  String coursePlanSaved(String trip) {
    return 'Saved in $trip';
  }

  @override
  String get coursePlanUse => 'Use selected locations';

  @override
  String coursePlanUseRoute(int days) {
    return 'Use route for $days day(s)';
  }

  @override
  String get coursePlanOriginal => 'Keep original order';

  @override
  String get coursePlanOrder => 'Group nearby stops';

  @override
  String get coursePlanTripDays => 'Split over';

  @override
  String get coursePlanLodge => 'Start and end each day at';

  @override
  String get coursePlanNoLodge => 'No hotel';

  @override
  String coursePlanDistance(String distance) {
    return 'Straight-line total $distance';
  }

  @override
  String get coursePlanTimeNote =>
      'Times you entered stay fixed. Check the day of each booking after splitting.';

  @override
  String get coursePlanDone => 'Confirm locations to group nearby places.';

  @override
  String coursePlanFix(int count) {
    return 'Match $count places';
  }

  @override
  String get coursePlanManual => 'Place a pin';

  @override
  String get coursePlanUndo => 'Undo plan';

  @override
  String get coursePlanLookUp => 'Look up location';

  @override
  String get coursePlanRetry => 'Retry unmatched places';

  @override
  String get coursePlanFindOther => 'Edit search term';

  @override
  String get coursePlanReady => 'Linked stops include a map link when shared.';

  @override
  String get coursePlanQuickAdd => 'Start with a list';

  @override
  String get coursePlanReviewPin => 'View on map';

  @override
  String get coursePlanNotFound => 'No matches · Search again';

  @override
  String get paceTitle => 'Travel and stops';

  @override
  String get pacePlan => 'Plan around travel times';

  @override
  String get paceHelp =>
      'Times you set stay fixed. Estimates can be recalculated. Check travel times and stops below.';

  @override
  String get paceOnlyTimes =>
      'Only empty and estimated times are updated. Travel and stop durations stay on this screen.';

  @override
  String get paceStart => 'First arrival';

  @override
  String get paceBuffer => 'Before appointments';

  @override
  String get paceWalk => 'Walking';

  @override
  String get paceDrive => 'Driving';

  @override
  String get paceTransit => 'Transit';

  @override
  String paceMove(int minutes) {
    return 'Travel $minutes min';
  }

  @override
  String paceVisit(int minutes) {
    return 'Stay $minutes min';
  }

  @override
  String paceMin(int n) {
    return '$n min';
  }

  @override
  String get paceEstimate => 'Estimate missing walks';

  @override
  String get paceEstimateHint =>
      'Estimates assume 4 km/h in a straight line. Check actual paths and crossings on the map.';

  @override
  String get paceSourceManual => 'Entered';

  @override
  String get paceSourceWalk => 'Straight-line estimate';

  @override
  String paceSourceLive(String provider) {
    return 'Checked now · $provider';
  }

  @override
  String paceApiHint(String provider) {
    return 'Lookups send endpoints or place IDs to $provider. Current travel times may change before your trip.';
  }

  @override
  String paceFetch(int count) {
    return 'Look up $count legs';
  }

  @override
  String get paceFetchOne => 'Refresh this leg';

  @override
  String get paceFetchFailed =>
      'Enter travel times from your map for unavailable legs.';

  @override
  String paceMissing(int count) {
    return '$count travel times needed';
  }

  @override
  String paceEnd(String time) {
    return 'Last arrival at $time';
  }

  @override
  String get paceMidnight =>
      'This plan crosses midnight. Shorten it or move a stop to the next day.';

  @override
  String get paceEnter => 'Enter travel time';

  @override
  String get paceStay => 'Time at this stop';

  @override
  String paceLate(String time, int n) {
    return 'ETA $time · $n min late';
  }

  @override
  String paceWarn(int count) {
    return 'Late for $count stops';
  }

  @override
  String paceMargin(String time, int n) {
    return 'ETA $time · $n min to spare';
  }

  @override
  String paceFix(int n) {
    return 'Cut $n min from visits';
  }

  @override
  String get paceFixed => 'Fixed time';

  @override
  String get paceReview => 'Apply to schedule';

  @override
  String get paceNothing => 'Done reviewing';

  @override
  String paceCheck(String place) {
    return 'Travel to $place';
  }

  @override
  String get paceHint => 'Minutes';

  @override
  String paceRange(int min) {
    return 'Enter $min to 1,439 minutes.';
  }

  @override
  String get paceUndo => 'Undo shorter visits';

  @override
  String get paceNoTime => 'Check earlier legs';

  @override
  String paceOvernight(String time) {
    return 'Next day $time';
  }

  @override
  String get paceMayWalk => 'Includes estimated walks.';

  @override
  String get paceReviewEdit =>
      'Adjust earlier visits or travel modes to arrive on time.';

  @override
  String get paceAllSet => 'Day plan';

  @override
  String get goMode => 'Travel mode';

  @override
  String get goNext => 'Up next';

  @override
  String goCount(int done, int total) {
    return '$done of $total visited';
  }

  @override
  String get goVisit => 'Mark visited and continue';

  @override
  String get goComplete => 'All stops visited';

  @override
  String get goReady => 'Add photos and remember this day.';

  @override
  String get goNow => 'Replan from here';

  @override
  String get goPrivacy =>
      'Your location is used once to compare straight-line distances. It is not saved or shared.';

  @override
  String get goDisabled =>
      'Location services are off. You can continue with the original route.';

  @override
  String get goDenied => 'Allow location access to replan from here.';

  @override
  String get goBlocked => 'Enable location access for this app in Settings.';

  @override
  String get goUnavailable => 'Location unavailable. Try again.';

  @override
  String get goMissing => 'Link the remaining places to replan this route.';

  @override
  String get goCurrent => 'Straight-line distance from here';

  @override
  String get goNone =>
      'Changing the remaining order would not shorten the straight-line distance.';

  @override
  String get goKeep =>
      'Visited stops, appointments and locked stops stay in place.';

  @override
  String get goStart => 'Your location';

  @override
  String goEstimate(int n) {
    return 'About $n min walking · straight-line estimate';
  }

  @override
  String get goCheckLeave => 'Plan departure';

  @override
  String goLeave(String time) {
    return 'Leave at $time · 10 min buffer';
  }

  @override
  String get goOther => 'Other stops';

  @override
  String get goShow => 'Open itinerary map';

  @override
  String get goSeen => 'Visited';

  @override
  String get goRevert => 'Restore route';

  @override
  String get goLiveId => 'Change destination';

  @override
  String goDirections(String map) {
    return 'Directions in $map';
  }

  @override
  String get goDomestic => 'KakaoMap';

  @override
  String get goAbroad => 'Google Maps';

  @override
  String get goAuto => 'Check appointments in local time.';

  @override
  String get storyTitle => 'Trip timeline';

  @override
  String get storyMap => 'Map of visited stops';

  @override
  String storyJourney(int days, int stops, int photos) {
    return '$days days · $stops places · $photos photos';
  }

  @override
  String get storyVisited => 'Visited stops in itinerary order.';

  @override
  String storyMissing(int n) {
    return 'Showing $n stops with known locations.';
  }

  @override
  String get storyReplay => 'Plan a new trip from visits';

  @override
  String get storyShare => 'Share visited stops';

  @override
  String get storyShareHint =>
      'Share visited stops and map links only. Dates, times, photos, notes and journal stay private.';

  @override
  String get storyYear => 'On this day';

  @override
  String get storyUnmapped =>
      'No locations available. The list of visits is still here.';

  @override
  String get storyDetails => 'Open this day';

  @override
  String get paceApproximate => 'Estimate · lock to keep';

  @override
  String get paceRecalculate =>
      'Reordering clears estimates for places left to visit. Times you set stay in place.';

  @override
  String coursePlanSavedReview(int n) {
    return 'Review $n matches from past trips';
  }

  @override
  String get coursePlanSavedCheck =>
      'A name can refer to another branch. Select only the places you want to revisit.';

  @override
  String coursePlanSavedAccept(int n) {
    return 'Use $n selected places';
  }

  @override
  String courseMapLine(int n) {
    return 'Check line $n. Put the place name before its Kakao Map or Google Maps link.';
  }

  @override
  String paceFromLast(String time) {
    return 'Leave the previous stop by $time';
  }

  @override
  String get courseFirstDayOnly =>
      'Stops go on day one. The other days stay empty.';

  @override
  String get courseSetAside => 'Set list aside';

  @override
  String get coursePinPaste => 'Use a map link or coordinates';

  @override
  String get coursePinHelp =>
      'Enter latitude, longitude or paste a Kakao Map or Google Maps URL containing a place ID. Short links cannot be resolved.';

  @override
  String get coursePinInvalid =>
      'Check the region and use a map URL with a place ID or valid coordinates.';

  @override
  String get coursePinPlaceholder => 'e.g. 35.1587, 129.1604';

  @override
  String get coursePinConnect => 'Use location';

  @override
  String get goToday => 'Today · Open travel mode';

  @override
  String pacePostpone(String name, String day) {
    return 'Move $name to $day';
  }

  @override
  String paceMoved(String day) {
    return 'Moved to $day.';
  }

  @override
  String paceMoveInfo(String day) {
    return 'Adds the stop to the end of $day without a time and saves today’s new estimates. Check tomorrow’s travel times separately.';
  }

  @override
  String get paceDirect => 'Travel time for the new leg';

  @override
  String get paceMoveConfirm => 'Move and save times';

  @override
  String get paceOtherLate =>
      'Another stop is late or past midnight. Check the rest of the day first.';

  @override
  String get paceBeforeMove =>
      'Save the timetable and reopen it to move a stop to the next day.';

  @override
  String get paceMoveRemaining =>
      'Enter the remaining travel times to move a stop to the next day.';

  @override
  String get paceMoveUndo => 'Undo';

  @override
  String get coursePlanNoCoords =>
      'Directions are available. Check each location before comparing routes.';

  @override
  String get coursePlanPinEdit => 'Change location';

  @override
  String get coursePlanInput => 'Restore original location';

  @override
  String get coursePlanHotel => 'Stay';

  @override
  String coursePlanWaypoints(int n, String distance) {
    return '$n stops · $distance straight-line';
  }

  @override
  String get goFind => 'Connect a destination';

  @override
  String get goHereToStop => 'Estimate walking time from here';

  @override
  String get goNeedsOthers => 'Link the remaining stops to compare routes.';

  @override
  String get pacePlaceShift =>
      'The estimated time clears when you move this stop to another day.';

  @override
  String get paceEstimateLabel => 'Estimated time';

  @override
  String get courseResumeList => 'Reopen saved list';

  @override
  String get timedWalkHint =>
      'Uses your times and straight-line walking at 4 km/h. Check the actual route in Maps.';

  @override
  String get timedBlocked =>
      'Check booking buffers, opening hours and the final arrival time.';

  @override
  String timedReady(int n) {
    return 'Estimated to fit · $n min booking buffer';
  }

  @override
  String get timedRelease => 'Keep booking times and compare a different order';

  @override
  String get timedDetour => 'This order leaves time for your plans.';

  @override
  String get unverifiedClosedDays =>
      'Set a trip date to check weekly closures.';

  @override
  String get checkOpeningHours => 'Check opening hours';

  @override
  String get timedCourse =>
      'Uses your times and straight-line walking estimates.';

  @override
  String timedCourseConflict(String days) {
    return '$days · Check booking buffers, opening hours or arrival deadlines before using this order.';
  }

  @override
  String planClear(String label) {
    return 'Clear $label';
  }

  @override
  String get planBounds => 'Day limits';

  @override
  String planBoundsHint(String place) {
    return 'Set the earliest start and a train, flight or other deadline. The last stop is $place.';
  }

  @override
  String get planEarliest => 'Earliest arrival at the first stop';

  @override
  String get planEnd => 'Departure or end of day';

  @override
  String get planReserve => 'Arrive this much earlier';

  @override
  String planReach(String place, String time) {
    return 'Reach $place by $time';
  }

  @override
  String get planBoundsInvalid =>
      'The deadline is before the start. Adjust the times or the lead time.';

  @override
  String get planHoursHelp =>
      'Enter local opening hours and weekly closures. Check the map for exceptions and overnight hours.';

  @override
  String get planViewHours => 'View place on map';

  @override
  String get planOpen => 'Opens';

  @override
  String get planClose => 'Closes';

  @override
  String get planDaysOff => 'Closed on';

  @override
  String get planHoursInvalid => 'Closing must be later than opening.';

  @override
  String get planClearHours => 'Clear hours and closures';

  @override
  String get planHours => 'Hours';

  @override
  String planOff(String days) {
    return 'Closed $days';
  }

  @override
  String get planClosed => 'Closed on this day.';

  @override
  String get planTooEarly => 'Your booking is before opening.';

  @override
  String get planTooLate => 'Your visit would run past closing.';

  @override
  String planWait(int n) {
    return 'Wait $n min until opening';
  }

  @override
  String planMissed(int n) {
    return '$n min past the arrival deadline';
  }

  @override
  String get paceSettingsPending =>
      'Travel, stay and opening times will also be saved.';

  @override
  String get paceSettingsSaved =>
      'Your planning inputs are saved on this device.';

  @override
  String get paceSaveAll => 'Save times and settings';

  @override
  String get paceRemember =>
      'Saving the schedule keeps your own inputs and travel modes. Map estimates are discarded.';

  @override
  String get paceKeep => 'Keep settings and clear old estimates';

  @override
  String get paceApplyConditions => 'Apply settings';

  @override
  String delayStart(String place, String time) {
    return 'Expected at $place · $time';
  }

  @override
  String get delayPreview => 'Preview remaining stops';

  @override
  String get delayTitle => 'Running late';

  @override
  String delayBase(String place, String time) {
    return '$place · From $time';
  }

  @override
  String get delayHelp =>
      'How late will you reach the first unvisited stop? Recalculate remaining stops using straight-line estimates for unfilled walks.';

  @override
  String get delayNoTime =>
      'No scheduled time. This is a suggested start. You can pick your arrival time.';

  @override
  String get delayChoose => 'Pick an arrival time';

  @override
  String get delayNoChange => 'No estimates to change. Bookings are unchanged.';

  @override
  String get delayKeep => 'Visited stops and times you set are preserved.';

  @override
  String get delaySave => 'Save remaining schedule';

  @override
  String get delaySaved => 'Updated remaining stops.';

  @override
  String get draftFailed => 'Could not verify the draft.';

  @override
  String draftContinue(int n) {
    return 'Resume a draft ($n)';
  }

  @override
  String get draftUntitled => 'Untitled trip';

  @override
  String draftSummary(int days, int n) {
    return '$days days · $n stops';
  }

  @override
  String get draftRemove => 'Delete draft';

  @override
  String get draftRemoveCheck => 'Delete this unfinished trip?';

  @override
  String get draftRestored => 'Draft restored.';

  @override
  String get draftSaved => 'Draft saved on device';

  @override
  String get resetBookingDays => 'A day is empty · Reset booking days';

  @override
  String get bookingAuto => 'Assign day automatically';

  @override
  String bookingFixed(String day) {
    return 'Keep booking on $day';
  }

  @override
  String get wishTitle => 'Saved ideas';

  @override
  String get wishExists => 'Already saved.';

  @override
  String get wishSaved => 'Saved for later.';

  @override
  String get wishNameRequired => 'Name this place to save it for later.';

  @override
  String get wishStore => 'Save for later';

  @override
  String wishRemoveCheck(int n) {
    return 'Remove $n saved ideas?';
  }

  @override
  String get wishRemoveHint =>
      'Stops already in your itinerary will stay there.';

  @override
  String get wishRemove => 'Remove from saved ideas';

  @override
  String wishConfirm(int n) {
    return 'Add $n places to the trip?';
  }

  @override
  String get wishKeep =>
      'Adds each group at the end of the day, before a final stop with an arrival deadline. The candidates stay saved.';

  @override
  String wishAlreadyPlanned(String places) {
    return 'Already on this day · $places';
  }

  @override
  String get wishAddPlan => 'Add to itinerary';

  @override
  String get wishReload => 'Reload saved ideas';

  @override
  String get wishHelp =>
      'Collect places before choosing a day. Select the ones you want to plan.';

  @override
  String get wishPlaceholder => 'One place per line';

  @override
  String get wishPaste => 'Import a list';

  @override
  String get wishNone => 'Deselect all';

  @override
  String get wishAll => 'Select all';

  @override
  String get wishEmpty =>
      'No ideas saved yet.\nYou can also save places from Search.';

  @override
  String wishCount(int n, int count) {
    return '$n ideas · $count selected';
  }

  @override
  String get wishLinked => 'Map linked';

  @override
  String get wishName => 'Name only';

  @override
  String wishFrom(String day) {
    return 'Add from $day';
  }

  @override
  String wishAppend(int n) {
    return 'Add $n selected places';
  }

  @override
  String get wishPlan => 'Link places and plan a route';

  @override
  String get wishAdded => 'Added saved places to your trip.';

  @override
  String get shareCompact => 'One stop';

  @override
  String get shareOnlyDirection => 'One directions link for';

  @override
  String get cardAddLink => 'Include one directions link from this page';

  @override
  String get cardLinkHint =>
      'The link travels as separate text. Some apps may omit it.';

  @override
  String get photoLinkPlace => 'Link a place';

  @override
  String get photoUnlinkPlace => 'Remove link';

  @override
  String get photoPlaceHint =>
      'Find this photo by place name in your album. This won’t mark the stop as visited.';

  @override
  String photoPlaceNamed(String name) {
    return '$name · Edit';
  }

  @override
  String get recapFinished => 'Your trip in review';

  @override
  String recapProgress(int total, int done) {
    return 'Checked in at $done of $total stops';
  }

  @override
  String recapHighlight(int day) {
    return 'Day $day has the most photos';
  }

  @override
  String recapKept(int photos, int entries) {
    return '$photos photos · $entries journal days';
  }

  @override
  String recapLeft(int n) {
    return 'Plan another trip with $n unchecked stops';
  }

  @override
  String recapPreview(int day) {
    return 'View Day $day photos';
  }

  @override
  String get timedUnknown =>
      'Some travel times are unknown. Enter them under Travel and stay times to compare routes.';

  @override
  String get timedLimitLocked =>
      'The last stop is fixed to meet your arrival deadline.';

  @override
  String timedStartBy(String time) {
    return 'Starting at $time';
  }

  @override
  String get timedKeepOrder => 'Keep times and apply order';

  @override
  String get timedEditOrder => 'Keep editing';

  @override
  String get timedCourseConfirm => 'Review timing conflicts';

  @override
  String get timedCourseHotel =>
      'The day starts at departure. Lodging hours and stay time apply only on return.';

  @override
  String delayFirstLate(int n) {
    return 'You’ll be $n min late for the first booking. The booking stays as entered and later estimates adjust.';
  }

  @override
  String get delayEstimate =>
      'Based on earlier stops and entered or straight-line walking times.';

  @override
  String get planDayCopyReset =>
      'Splitting days or adding lodging resets the original start, deadline and leg settings.';

  @override
  String photoSearchMatch(String name, int count) {
    return 'View $count photos at $name';
  }

  @override
  String photoSearchGroup(int count) {
    return 'View $count matching photos';
  }

  @override
  String get paceRestoreCheck =>
      'Restore previous times, travel and stay durations and opening hours? Messages already sent stay as they are.';

  @override
  String get paceSavedOnly => 'Planning settings saved';

  @override
  String get draftUnreadable => 'Unreadable trip draft';

  @override
  String get draftUnavailable => 'The saved content is still on this device.';

  @override
  String wishUnreadable(int n) {
    return 'Couldn’t open $n saved items. They’re preserved separately. You can still use the rest.';
  }

  @override
  String get wishClean => 'Remove unreadable items';

  @override
  String get wishCleanCheck =>
      'Removing the unreadable entries is permanent. Other saved places and trips are unchanged.';

  @override
  String wishCarry(int n) {
    return 'When you create the trip, the $n places you set aside will be saved as candidates.';
  }

  @override
  String get planOffline => 'You can plan without the map';

  @override
  String get retryPlanningMap => 'Retry map';

  @override
  String get startLocalDay => 'Pick a city or start with your places.';

  @override
  String get planOpenDays => 'Moved flexible stops to days when they’re open.';
}
