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
  String get heroSubtitle => 'Plan each day of your trip on the map.';

  @override
  String get createTrip => 'Create Trip';

  @override
  String get noTrips => 'No trips planned yet';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get share => 'Share';

  @override
  String get days => 'days';

  @override
  String get whereTo => 'Where do you want to go?';

  @override
  String get howManyDays => 'How many days?';

  @override
  String get tripNameLabel => 'Trip name';

  @override
  String get startDateLabel => 'Start date (optional)';

  @override
  String get startDateNotSet => 'No start date';

  @override
  String get clearDate => 'Clear date';

  @override
  String get enterInfo => 'Please enter a trip name and duration.';

  @override
  String invalidDays(int min, int max) {
    return 'Duration must be between $min and $max days.';
  }

  @override
  String get successCreate => 'Travel plan created!';

  @override
  String get noTravelInfo => 'No travel information';

  @override
  String get searchPlaceHint => 'Search for a place';

  @override
  String get searchResultHere => 'Search results will appear here';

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
    return 'Delete \"$name\" and all of its places?';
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
    return 'Delete Day $day and all of its places?';
  }

  @override
  String maxDaysReached(int max) {
    return 'A trip can have up to $max days.';
  }

  @override
  String get exportBackup => 'Export backup';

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
  String placeLabel(int order) {
    return 'Place $order';
  }

  @override
  String get relinkNeeded => 'Please reconnect the location';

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
      'Place lookups hit today\'s limit. Please try again later.';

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
      'A name you write yourself is shown even offline.';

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
}
