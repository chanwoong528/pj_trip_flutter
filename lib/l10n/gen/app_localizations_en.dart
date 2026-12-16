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
}
