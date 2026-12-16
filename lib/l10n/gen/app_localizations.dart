import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ko.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ko'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip Scheduler'**
  String get appTitle;

  /// No description provided for @myTrips.
  ///
  /// In en, this message translates to:
  /// **'My Trips'**
  String get myTrips;

  /// No description provided for @heroTitle.
  ///
  /// In en, this message translates to:
  /// **'Where to next?'**
  String get heroTitle;

  /// No description provided for @heroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add places and times, then share your plan with friends.'**
  String get heroSubtitle;

  /// No description provided for @findTrips.
  ///
  /// In en, this message translates to:
  /// **'Find a trip'**
  String get findTrips;

  /// No description provided for @findTripsHint.
  ///
  /// In en, this message translates to:
  /// **'Trip, place or year'**
  String get findTripsHint;

  /// No description provided for @noMatchingTrips.
  ///
  /// In en, this message translates to:
  /// **'No matching trips.'**
  String get noMatchingTrips;

  /// No description provided for @createTrip.
  ///
  /// In en, this message translates to:
  /// **'Create Trip'**
  String get createTrip;

  /// No description provided for @noTrips.
  ///
  /// In en, this message translates to:
  /// **'No trips planned yet'**
  String get noTrips;

  /// No description provided for @departuresCode.
  ///
  /// In en, this message translates to:
  /// **'DEPARTURES'**
  String get departuresCode;

  /// No description provided for @departuresTitle.
  ///
  /// In en, this message translates to:
  /// **'Where to next?'**
  String get departuresTitle;

  /// Semantics label of a departures board row. needsEuro is 'true' when the Korean city name needs the particle 으로 (final consonant other than ㄹ).
  ///
  /// In en, this message translates to:
  /// **'Plan a trip to {city}'**
  String planTripTo(String city, String needsEuro);

  /// No description provided for @tripDayCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String tripDayCount(int count);

  /// No description provided for @tripPlaceCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No places} =1{1 place} other{{count} places}}'**
  String tripPlaceCount(int count);

  /// No description provided for @openTravel.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openTravel;

  /// No description provided for @decreaseDay.
  ///
  /// In en, this message translates to:
  /// **'Remove a day'**
  String get decreaseDay;

  /// No description provided for @increaseDay.
  ///
  /// In en, this message translates to:
  /// **'Add a day'**
  String get increaseDay;

  /// No description provided for @setStartDate.
  ///
  /// In en, this message translates to:
  /// **'Set start date (optional)'**
  String get setStartDate;

  /// No description provided for @enterTripName.
  ///
  /// In en, this message translates to:
  /// **'Please enter a trip name.'**
  String get enterTripName;

  /// No description provided for @backupAllTrips.
  ///
  /// In en, this message translates to:
  /// **'Back up all trips'**
  String get backupAllTrips;

  /// No description provided for @importAction.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importAction;

  /// No description provided for @importConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This will add {count, plural, =1{1 trip} other{{count} trips}}.'**
  String importConfirmBody(int count);

  /// No description provided for @importLegacyNotice.
  ///
  /// In en, this message translates to:
  /// **'({count, plural, =1{1 place} other{{count} places}} from an older backup will need to be relinked.)'**
  String importLegacyNotice(int count);

  /// No description provided for @importDuplicateNotice.
  ///
  /// In en, this message translates to:
  /// **'Your existing trips stay as they are. Importing the same backup again will add duplicate trips.'**
  String get importDuplicateNotice;

  /// No description provided for @restoreEmpty.
  ///
  /// In en, this message translates to:
  /// **'This backup has no trips.'**
  String get restoreEmpty;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @whereTo.
  ///
  /// In en, this message translates to:
  /// **'Where do you want to go?'**
  String get whereTo;

  /// No description provided for @quickDestinations.
  ///
  /// In en, this message translates to:
  /// **'Quick picks'**
  String get quickDestinations;

  /// No description provided for @howManyDays.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get howManyDays;

  /// No description provided for @tripNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Trip name'**
  String get tripNameLabel;

  /// No description provided for @startDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Start date (optional)'**
  String get startDateLabel;

  /// No description provided for @startDateNotSet.
  ///
  /// In en, this message translates to:
  /// **'No start date'**
  String get startDateNotSet;

  /// No description provided for @clearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get clearDate;

  /// No description provided for @noTravelInfo.
  ///
  /// In en, this message translates to:
  /// **'No travel information'**
  String get noTravelInfo;

  /// No description provided for @searchPlaceHint.
  ///
  /// In en, this message translates to:
  /// **'Place name'**
  String get searchPlaceHint;

  /// No description provided for @searchResultHere.
  ///
  /// In en, this message translates to:
  /// **'Check the place name, then search.'**
  String get searchResultHere;

  /// No description provided for @pastePlaceGuide.
  ///
  /// In en, this message translates to:
  /// **'Paste a place from a maps app to fill in just the name.'**
  String get pastePlaceGuide;

  /// No description provided for @pastePlace.
  ///
  /// In en, this message translates to:
  /// **'Paste a place'**
  String get pastePlace;

  /// No description provided for @pastePlaceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No text to paste. Copy a place name or type it here.'**
  String get pastePlaceUnavailable;

  /// No description provided for @searchResults.
  ///
  /// In en, this message translates to:
  /// **'Search results'**
  String get searchResults;

  /// No description provided for @noSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get noSearchResults;

  /// No description provided for @searchFailed.
  ///
  /// In en, this message translates to:
  /// **'Search failed. Check your connection and try again.'**
  String get searchFailed;

  /// No description provided for @errorOccurred.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorOccurred;

  /// No description provided for @dayLabel.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String dayLabel(int day);

  /// No description provided for @deleteTravelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\" and all its places, journal entries and in-app photos?'**
  String deleteTravelConfirm(String name);

  /// No description provided for @travelDeleted.
  ///
  /// In en, this message translates to:
  /// **'{name} deleted.'**
  String travelDeleted(String name);

  /// No description provided for @noPlacesYet.
  ///
  /// In en, this message translates to:
  /// **'No places added yet'**
  String get noPlacesYet;

  /// No description provided for @directions.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get directions;

  /// No description provided for @directionsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open a maps app.'**
  String get directionsFailed;

  /// No description provided for @mapUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Map unavailable'**
  String get mapUnavailable;

  /// No description provided for @memo.
  ///
  /// In en, this message translates to:
  /// **'Memo'**
  String get memo;

  /// No description provided for @memoHint.
  ///
  /// In en, this message translates to:
  /// **'Reservation, things to bring, etc.'**
  String get memoHint;

  /// No description provided for @visitTime.
  ///
  /// In en, this message translates to:
  /// **'Visit time'**
  String get visitTime;

  /// No description provided for @visitTimeNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get visitTimeNotSet;

  /// No description provided for @clearTime.
  ///
  /// In en, this message translates to:
  /// **'Clear time'**
  String get clearTime;

  /// No description provided for @moveToDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get moveToDay;

  /// No description provided for @editTravel.
  ///
  /// In en, this message translates to:
  /// **'Edit trip info'**
  String get editTravel;

  /// No description provided for @addDay.
  ///
  /// In en, this message translates to:
  /// **'Add a day'**
  String get addDay;

  /// No description provided for @deleteDay.
  ///
  /// In en, this message translates to:
  /// **'Delete this day'**
  String get deleteDay;

  /// No description provided for @deleteDayConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete Day {day} and all its places, journal entries and in-app photos?'**
  String deleteDayConfirm(int day);

  /// No description provided for @maxDaysReached.
  ///
  /// In en, this message translates to:
  /// **'A trip can have up to {max} days.'**
  String maxDaysReached(int max);

  /// No description provided for @exportBackup.
  ///
  /// In en, this message translates to:
  /// **'Export backup'**
  String get exportBackup;

  /// No description provided for @exportAction.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportAction;

  /// No description provided for @exportBackupNotice.
  ///
  /// In en, this message translates to:
  /// **'Includes all trips, private memos, journal entries, moods and visits. To send an itinerary to friends, use Share on the trip card.'**
  String get exportBackupNotice;

  /// No description provided for @importBackup.
  ///
  /// In en, this message translates to:
  /// **'Import backup'**
  String get importBackup;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the backup.'**
  String get backupFailed;

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'{count} trip(s) imported.'**
  String restoreDone(int count);

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'This is not a valid backup file.'**
  String get restoreFailed;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @homeMenu.
  ///
  /// In en, this message translates to:
  /// **'Backups and data sources'**
  String get homeMenu;

  /// No description provided for @placeLabel.
  ///
  /// In en, this message translates to:
  /// **'Place {order}'**
  String placeLabel(int order);

  /// No description provided for @relinkNeeded.
  ///
  /// In en, this message translates to:
  /// **'Please reconnect the location'**
  String get relinkNeeded;

  /// No description provided for @statusNameOnly.
  ///
  /// In en, this message translates to:
  /// **'Name only'**
  String get statusNameOnly;

  /// No description provided for @statusNameOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Link a location to see it on the map and get directions.'**
  String get statusNameOnlyHint;

  /// No description provided for @connectPlace.
  ///
  /// In en, this message translates to:
  /// **'Link to a location'**
  String get connectPlace;

  /// No description provided for @addNameOnly.
  ///
  /// In en, this message translates to:
  /// **'Add name only to Day {day}'**
  String addNameOnly(int day);

  /// No description provided for @relinkPlace.
  ///
  /// In en, this message translates to:
  /// **'Search again to reconnect'**
  String get relinkPlace;

  /// No description provided for @statusOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get statusOffline;

  /// No description provided for @statusOfflineHint.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Names and addresses appear when you\'re connected.'**
  String get statusOfflineHint;

  /// No description provided for @statusNotFound.
  ///
  /// In en, this message translates to:
  /// **'Not found'**
  String get statusNotFound;

  /// No description provided for @statusNotFoundHint.
  ///
  /// In en, this message translates to:
  /// **'This place couldn\'t be found. It may have closed or changed.'**
  String get statusNotFoundHint;

  /// No description provided for @statusQuotaExceeded.
  ///
  /// In en, this message translates to:
  /// **'Lookup limit reached'**
  String get statusQuotaExceeded;

  /// No description provided for @statusQuotaExceededHint.
  ///
  /// In en, this message translates to:
  /// **'The place lookup limit was reached. Your saved names, order and memos are still here.'**
  String get statusQuotaExceededHint;

  /// No description provided for @statusUnlinked.
  ///
  /// In en, this message translates to:
  /// **'Not linked'**
  String get statusUnlinked;

  /// No description provided for @statusFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load'**
  String get statusFailed;

  /// No description provided for @statusFailedHint.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the place details.'**
  String get statusFailedHint;

  /// No description provided for @myLabel.
  ///
  /// In en, this message translates to:
  /// **'Your name for this place'**
  String get myLabel;

  /// No description provided for @myLabelHelper.
  ///
  /// In en, this message translates to:
  /// **'This name appears in your list and shared itinerary.'**
  String get myLabelHelper;

  /// No description provided for @saveOnlineNotice.
  ///
  /// In en, this message translates to:
  /// **'The place name, address and map position are shown when you\'re online.'**
  String get saveOnlineNotice;

  /// No description provided for @longPressKoreaNotice.
  ///
  /// In en, this message translates to:
  /// **'Points picked on the search map can\'t be saved. Use Drop a pin instead.'**
  String get longPressKoreaNotice;

  /// No description provided for @manualPin.
  ///
  /// In en, this message translates to:
  /// **'Drop a pin'**
  String get manualPin;

  /// No description provided for @manualPinGuide.
  ///
  /// In en, this message translates to:
  /// **'Tap the map to choose a spot.'**
  String get manualPinGuide;

  /// No description provided for @manualPinOfflineGuide.
  ///
  /// In en, this message translates to:
  /// **'Save the name now and link a location later.'**
  String get manualPinOfflineGuide;

  /// No description provided for @saveNameOnly.
  ///
  /// In en, this message translates to:
  /// **'Add name only'**
  String get saveNameOnly;

  /// No description provided for @manualPinNameHint.
  ///
  /// In en, this message translates to:
  /// **'Name for this spot (e.g. cafe near the hotel)'**
  String get manualPinNameHint;

  /// No description provided for @manualPinNeedPoint.
  ///
  /// In en, this message translates to:
  /// **'Tap a spot on the map first.'**
  String get manualPinNeedPoint;

  /// No description provided for @openInKakaoMap.
  ///
  /// In en, this message translates to:
  /// **'Open in KakaoMap'**
  String get openInKakaoMap;

  /// No description provided for @openInGoogleMaps.
  ///
  /// In en, this message translates to:
  /// **'Open in Google Maps'**
  String get openInGoogleMaps;

  /// No description provided for @openInMap.
  ///
  /// In en, this message translates to:
  /// **'Open in map'**
  String get openInMap;

  /// No description provided for @dataSources.
  ///
  /// In en, this message translates to:
  /// **'Data sources'**
  String get dataSources;

  /// No description provided for @dataSourcesIntro.
  ///
  /// In en, this message translates to:
  /// **'This app uses maps and place data from the services below.'**
  String get dataSourcesIntro;

  /// No description provided for @dataSourceOsmTitle.
  ///
  /// In en, this message translates to:
  /// **'OpenStreetMap'**
  String get dataSourceOsmTitle;

  /// No description provided for @dataSourceOsmBody.
  ///
  /// In en, this message translates to:
  /// **'Destination (city) search: © OpenStreetMap contributors. Data is available under the Open Database License (ODbL).'**
  String get dataSourceOsmBody;

  /// No description provided for @dataSourceGoogleTitle.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get dataSourceGoogleTitle;

  /// No description provided for @dataSourceGoogleBody.
  ///
  /// In en, this message translates to:
  /// **'Maps and place data outside Korea: Google Maps Platform. Map data © Google.'**
  String get dataSourceGoogleBody;

  /// No description provided for @dataSourceKakaoTitle.
  ///
  /// In en, this message translates to:
  /// **'Kakao'**
  String get dataSourceKakaoTitle;

  /// No description provided for @dataSourceKakaoBody.
  ///
  /// In en, this message translates to:
  /// **'Place search: KakaoMap Open API. Maps in Korea: KakaoMap.'**
  String get dataSourceKakaoBody;

  /// No description provided for @openLicensePage.
  ///
  /// In en, this message translates to:
  /// **'View license'**
  String get openLicensePage;

  /// No description provided for @poweredByGoogle.
  ///
  /// In en, this message translates to:
  /// **'Powered by Google'**
  String get poweredByGoogle;

  /// No description provided for @mapPinsReady.
  ///
  /// In en, this message translates to:
  /// **'Showing {ready} of {total} places on the map'**
  String mapPinsReady(int ready, int total);

  /// No description provided for @placeFallback.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get placeFallback;

  /// No description provided for @searchPlace.
  ///
  /// In en, this message translates to:
  /// **'Search places'**
  String get searchPlace;

  /// No description provided for @addToDay.
  ///
  /// In en, this message translates to:
  /// **'Add to Day {day}'**
  String addToDay(int day);

  /// No description provided for @addToDayShort.
  ///
  /// In en, this message translates to:
  /// **'Add to Day {day}'**
  String addToDayShort(int day);

  /// No description provided for @addedMark.
  ///
  /// In en, this message translates to:
  /// **'Added ✓'**
  String get addedMark;

  /// No description provided for @addedToDay.
  ///
  /// In en, this message translates to:
  /// **'Added to Day {day}'**
  String addedToDay(int day);

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @targetDay.
  ///
  /// In en, this message translates to:
  /// **'Add to'**
  String get targetDay;

  /// No description provided for @manualPinFromSearch.
  ///
  /// In en, this message translates to:
  /// **'Can\'t find it? Drop a pin on the map'**
  String get manualPinFromSearch;

  /// No description provided for @emptyDayTitle.
  ///
  /// In en, this message translates to:
  /// **'No places in this day yet'**
  String get emptyDayTitle;

  /// One-line hint in the collapsed map panel when the selected day has no places.
  ///
  /// In en, this message translates to:
  /// **'Add your first place'**
  String get firstPlaceHint;

  /// Shown when a new trip was saved but could not be opened.
  ///
  /// In en, this message translates to:
  /// **'Your trip was saved. Try opening it again.'**
  String get travelSavedOpenFailed;

  /// No description provided for @reopenTrip.
  ///
  /// In en, this message translates to:
  /// **'Open trip again'**
  String get reopenTrip;

  /// No description provided for @pickOnMap.
  ///
  /// In en, this message translates to:
  /// **'Drop a pin on the map'**
  String get pickOnMap;

  /// No description provided for @deletePlaceConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete ‘{name}’ from Day {day}?'**
  String deletePlaceConfirm(String name, int day);

  /// No description provided for @discardChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes'**
  String get discardChangesTitle;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @discardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get discardChanges;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @searchFailedFor.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t search for ‘{query}’. Check your connection and try again.'**
  String searchFailedFor(String query);

  /// No description provided for @reorderHandle.
  ///
  /// In en, this message translates to:
  /// **'Reorder {name}'**
  String reorderHandle(String name);

  /// No description provided for @addDayShort.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get addDayShort;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get homeTitle;

  /// No description provided for @createNewTrip.
  ///
  /// In en, this message translates to:
  /// **'New Trip'**
  String get createNewTrip;

  /// Boarding-pass day chip label. day is zero-padded (01).
  ///
  /// In en, this message translates to:
  /// **'DAY {day}'**
  String dayChip(String day);

  /// No description provided for @myTripsCode.
  ///
  /// In en, this message translates to:
  /// **'BOARDING PASSES · {count}'**
  String myTripsCode(int count);

  /// No description provided for @ticketDate.
  ///
  /// In en, this message translates to:
  /// **'DATE'**
  String get ticketDate;

  /// No description provided for @ticketDays.
  ///
  /// In en, this message translates to:
  /// **'DAYS'**
  String get ticketDays;

  /// No description provided for @ticketStops.
  ///
  /// In en, this message translates to:
  /// **'STOPS'**
  String get ticketStops;

  /// No description provided for @ticketStopCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 stop} other{{count} stops}}'**
  String ticketStopCount(int count);

  /// No description provided for @ticketDone.
  ///
  /// In en, this message translates to:
  /// **'DONE'**
  String get ticketDone;

  /// No description provided for @ticketDDay.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{D-DAY} other{D-{days}}}'**
  String ticketDDay(int days);

  /// No description provided for @ticketDDaySemantics.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Departs today} =1{Departs in 1 day} other{Departs in {days} days}}'**
  String ticketDDaySemantics(int days);

  /// No description provided for @ticketDoneSemantics.
  ///
  /// In en, this message translates to:
  /// **'Past trip'**
  String get ticketDoneSemantics;

  /// No description provided for @panelCode.
  ///
  /// In en, this message translates to:
  /// **'{code} · {count, plural, =1{1 DAY} other{{count} DAYS}}'**
  String panelCode(String code, int count);

  /// No description provided for @stopCode.
  ///
  /// In en, this message translates to:
  /// **'STOP {stop} · DAY {day}'**
  String stopCode(String stop, String day);

  /// No description provided for @departureCity.
  ///
  /// In en, this message translates to:
  /// **'Seoul'**
  String get departureCity;

  /// No description provided for @sharePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Preview before sending'**
  String get sharePreviewTitle;

  /// When the itinerary was last edited. Omitted if unknown.
  ///
  /// In en, this message translates to:
  /// **'Last edited {dateTime}'**
  String shareModifiedAt(String dateTime);

  /// No description provided for @shareAllDays.
  ///
  /// In en, this message translates to:
  /// **'All days'**
  String get shareAllDays;

  /// No description provided for @viewItinerary.
  ///
  /// In en, this message translates to:
  /// **'View itinerary'**
  String get viewItinerary;

  /// No description provided for @shareCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get shareCopy;

  /// No description provided for @shareCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get shareCopied;

  /// No description provided for @shareCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t copy the itinerary. Try again or press and hold the preview to copy it.'**
  String get shareCopyFailed;

  /// No description provided for @shareIncludeMemo.
  ///
  /// In en, this message translates to:
  /// **'Include memos'**
  String get shareIncludeMemo;

  /// No description provided for @shareIncludeAppLink.
  ///
  /// In en, this message translates to:
  /// **'Include a link to the app'**
  String get shareIncludeAppLink;

  /// No description provided for @shareIncludeMemoHelper.
  ///
  /// In en, this message translates to:
  /// **'Memos may be private notes. They are left out unless you turn this on.'**
  String get shareIncludeMemoHelper;

  /// No description provided for @shareSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get shareSend;

  /// No description provided for @searchQuotaExceeded.
  ///
  /// In en, this message translates to:
  /// **'Place search is unavailable right now (usage limit reached). Your saved itinerary is still here.'**
  String get searchQuotaExceeded;

  /// No description provided for @pastedLinkOnly.
  ///
  /// In en, this message translates to:
  /// **'A link alone can\'t be searched. Please type the place name.'**
  String get pastedLinkOnly;

  /// No description provided for @photoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add photos'**
  String get photoAdd;

  /// No description provided for @photoCamera.
  ///
  /// In en, this message translates to:
  /// **'Take photos'**
  String get photoCamera;

  /// No description provided for @photoPick.
  ///
  /// In en, this message translates to:
  /// **'Import photos'**
  String get photoPick;

  /// No description provided for @photoDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get photoDone;

  /// No description provided for @photoHint.
  ///
  /// In en, this message translates to:
  /// **'Every photo you take is saved to your library. Choose which ones to add to your itinerary on the next screen.'**
  String get photoHint;

  /// No description provided for @photoDenied.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable. You can import photos from your library.'**
  String get photoDenied;

  /// No description provided for @photoMore.
  ///
  /// In en, this message translates to:
  /// **'Import more'**
  String get photoMore;

  /// No description provided for @photoConfirm.
  ///
  /// In en, this message translates to:
  /// **'Add {count} to day {day}'**
  String photoConfirm(int day, int count);

  /// No description provided for @photoSuccess.
  ///
  /// In en, this message translates to:
  /// **'Added {count} to day {day}'**
  String photoSuccess(int count, int day);

  /// No description provided for @photoPartial.
  ///
  /// In en, this message translates to:
  /// **'Added {count} of {total}'**
  String photoPartial(int total, int count);

  /// No description provided for @photoLabel.
  ///
  /// In en, this message translates to:
  /// **'Day {day} photo {index} of {total}'**
  String photoLabel(int day, int index, int total);

  /// No description provided for @photoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from day'**
  String get photoRemove;

  /// No description provided for @photoRemovePrompt.
  ///
  /// In en, this message translates to:
  /// **'Remove from this day? The original stays in your library.'**
  String get photoRemovePrompt;

  /// No description provided for @photoResume.
  ///
  /// In en, this message translates to:
  /// **'Continue choosing photos ({count})'**
  String photoResume(int count);

  /// No description provided for @photoRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry saving {count} to your library'**
  String photoRetry(int count);

  /// No description provided for @photoDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard drafts'**
  String get photoDiscard;

  /// No description provided for @photoUsage.
  ///
  /// In en, this message translates to:
  /// **'Photos stored in app: {count} · {mb} MB'**
  String photoUsage(int count, int mb);

  /// No description provided for @photoCount.
  ///
  /// In en, this message translates to:
  /// **'{count} photos'**
  String photoCount(int count);

  /// No description provided for @photoError.
  ///
  /// In en, this message translates to:
  /// **'Could not process the photo. Please try again.'**
  String get photoError;

  /// No description provided for @photoStripLabel.
  ///
  /// In en, this message translates to:
  /// **'PHOTOS · {count}'**
  String photoStripLabel(int count);

  /// No description provided for @photoDiscardUnsavedPrompt.
  ///
  /// In en, this message translates to:
  /// **'{count} originals that are not in your library will be permanently deleted.'**
  String photoDiscardUnsavedPrompt(int count);

  /// No description provided for @photoDeleteUnsavedWarning.
  ///
  /// In en, this message translates to:
  /// **'{count} photos not saved to your library will also be deleted.'**
  String photoDeleteUnsavedWarning(int count);

  /// No description provided for @shareItinerary.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareItinerary;

  /// No description provided for @photoSectionLabel.
  ///
  /// In en, this message translates to:
  /// **'PHOTOS'**
  String get photoSectionLabel;

  /// No description provided for @photoDraftPending.
  ///
  /// In en, this message translates to:
  /// **'{count} photo(s) not chosen yet'**
  String photoDraftPending(int count);

  /// No description provided for @photoUnsavedPending.
  ///
  /// In en, this message translates to:
  /// **'{count} photo(s) not saved to your library'**
  String photoUnsavedPending(int count);

  /// No description provided for @photoResumeShort.
  ///
  /// In en, this message translates to:
  /// **'Continue choosing'**
  String get photoResumeShort;

  /// No description provided for @photoDiscardShort.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get photoDiscardShort;

  /// No description provided for @photoJump.
  ///
  /// In en, this message translates to:
  /// **'Photos {count} ›'**
  String photoJump(int count);

  /// No description provided for @photoJumpSemantics.
  ///
  /// In en, this message translates to:
  /// **'Go to {count} photo(s) of this day'**
  String photoJumpSemantics(int count);

  /// No description provided for @photoDoneCount.
  ///
  /// In en, this message translates to:
  /// **'Done ({count})'**
  String photoDoneCount(int count);

  /// No description provided for @photoViewerTitle.
  ///
  /// In en, this message translates to:
  /// **'Day {day} · {index}/{total}'**
  String photoViewerTitle(int day, int index, int total);

  /// No description provided for @photoShare.
  ///
  /// In en, this message translates to:
  /// **'Share photo'**
  String get photoShare;

  /// No description provided for @photoShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Share photos'**
  String get photoShareTitle;

  /// No description provided for @photoSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get photoSelectAll;

  /// No description provided for @photoDeselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get photoDeselectAll;

  /// No description provided for @photoShareCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Share 1 photo} other{Share {count} photos}}'**
  String photoShareCount(int count);

  /// No description provided for @photoShareMissing.
  ///
  /// In en, this message translates to:
  /// **'Can’t open photo {index}. Deselect it and try again.'**
  String photoShareMissing(int index);

  /// No description provided for @photoShareError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the share sheet. Please try again.'**
  String get photoShareError;

  /// No description provided for @placeCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get placeCategory;

  /// No description provided for @placeCategoryFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get placeCategoryFood;

  /// No description provided for @placeCategoryDrink.
  ///
  /// In en, this message translates to:
  /// **'Cafe'**
  String get placeCategoryDrink;

  /// No description provided for @placeCategorySight.
  ///
  /// In en, this message translates to:
  /// **'Sights'**
  String get placeCategorySight;

  /// No description provided for @placeCategoryStay.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get placeCategoryStay;

  /// No description provided for @placeCategoryShop.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get placeCategoryShop;

  /// No description provided for @placeCategoryMove.
  ///
  /// In en, this message translates to:
  /// **'Transit'**
  String get placeCategoryMove;

  /// No description provided for @placeCategoryEtc.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get placeCategoryEtc;

  /// No description provided for @placeCategoryAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto · {category}'**
  String placeCategoryAuto(String category);

  /// No description provided for @placeCategoryKeepAuto.
  ///
  /// In en, this message translates to:
  /// **'Keep automatic'**
  String get placeCategoryKeepAuto;

  /// No description provided for @placeCategoryPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get placeCategoryPickerTitle;

  /// No description provided for @placeCategoryEditSemantics.
  ///
  /// In en, this message translates to:
  /// **'Category: {category}. Double tap to change'**
  String placeCategoryEditSemantics(String category);

  /// No description provided for @visitTimeSpoken.
  ///
  /// In en, this message translates to:
  /// **'{hour}:{minute}'**
  String visitTimeSpoken(String hour, String minute);

  /// No description provided for @visitTimeSpokenHour.
  ///
  /// In en, this message translates to:
  /// **'{hour} o\'clock'**
  String visitTimeSpokenHour(String hour);

  /// No description provided for @showPlaceDetail.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get showPlaceDetail;

  /// No description provided for @previousDayLastPlace.
  ///
  /// In en, this message translates to:
  /// **'Yesterday · last stop of Day {day}'**
  String previousDayLastPlace(int day);

  /// Badge on the faded map marker of the previous day's last place. Keep it very short.
  ///
  /// In en, this message translates to:
  /// **'Yday'**
  String get previousDayBadge;

  /// Departure-board style status code shown above the startup failure message. Keep it one short uppercase word.
  ///
  /// In en, this message translates to:
  /// **'DELAYED'**
  String get startupFailedCode;

  /// Title of the screen shown when the app fails to open its local database at startup.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t get the app ready'**
  String get startupFailedTitle;

  /// Explanation under the startup failure title.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while opening your saved trips. Please try again in a moment.'**
  String get startupFailedBody;

  /// Button that re-runs app startup after a failure.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get startupRetry;

  /// No description provided for @shareNothingToSend.
  ///
  /// In en, this message translates to:
  /// **'There are no places to send yet. Add places to a day first.'**
  String get shareNothingToSend;

  /// No description provided for @shareUnnamedPlaces.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 place has no name} other{{count} places have no name}}'**
  String shareUnnamedPlaces(int count);

  /// No description provided for @shareUnnamedPlacesHelper.
  ///
  /// In en, this message translates to:
  /// **'The names you enter go into the message and are saved to these places.'**
  String get shareUnnamedPlacesHelper;

  /// No description provided for @shareUnnamedPlaceField.
  ///
  /// In en, this message translates to:
  /// **'{day} · {place}'**
  String shareUnnamedPlaceField(String day, String place);

  /// No description provided for @searchScopeNearby.
  ///
  /// In en, this message translates to:
  /// **'Results near {area}'**
  String searchScopeNearby(String area);

  /// No description provided for @searchScopeWidened.
  ///
  /// In en, this message translates to:
  /// **'Few results near {area}, so results from all of Korea follow'**
  String searchScopeWidened(String area);

  /// No description provided for @searchScopeNationwide.
  ///
  /// In en, this message translates to:
  /// **'Results from all of Korea'**
  String get searchScopeNationwide;

  /// No description provided for @searchNationwide.
  ///
  /// In en, this message translates to:
  /// **'Search all of Korea'**
  String get searchNationwide;

  /// No description provided for @searchNearbyOnly.
  ///
  /// In en, this message translates to:
  /// **'Near {area} only'**
  String searchNearbyOnly(String area);

  /// No description provided for @meetingAction.
  ///
  /// In en, this message translates to:
  /// **'Meet up'**
  String get meetingAction;

  /// No description provided for @meetingSaveFirst.
  ///
  /// In en, this message translates to:
  /// **'Save changes first to include them in the meetup.'**
  String get meetingSaveFirst;

  /// No description provided for @meetingChoose.
  ///
  /// In en, this message translates to:
  /// **'Where will you meet?'**
  String get meetingChoose;

  /// No description provided for @meetingOnly.
  ///
  /// In en, this message translates to:
  /// **'Edits here apply only to this message.'**
  String get meetingOnly;

  /// No description provided for @meetingPlace.
  ///
  /// In en, this message translates to:
  /// **'Meeting point'**
  String get meetingPlace;

  /// No description provided for @meetingNameHint.
  ///
  /// In en, this message translates to:
  /// **'A name your group will recognize'**
  String get meetingNameHint;

  /// No description provided for @meetingTime.
  ///
  /// In en, this message translates to:
  /// **'Meeting time'**
  String get meetingTime;

  /// No description provided for @meetingSetTime.
  ///
  /// In en, this message translates to:
  /// **'Set time'**
  String get meetingSetTime;

  /// No description provided for @meetingLinkUnchanged.
  ///
  /// In en, this message translates to:
  /// **'Changing the name keeps directions to the original place.'**
  String get meetingLinkUnchanged;

  /// No description provided for @meetingAdjust.
  ///
  /// In en, this message translates to:
  /// **'+{minutes} min'**
  String meetingAdjust(int minutes);

  /// No description provided for @meetingReset.
  ///
  /// In en, this message translates to:
  /// **'Reset time'**
  String get meetingReset;

  /// No description provided for @meetingNextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get meetingNextDay;

  /// No description provided for @meetingChanged.
  ///
  /// In en, this message translates to:
  /// **'New meetup time'**
  String get meetingChanged;

  /// No description provided for @meetingNote.
  ///
  /// In en, this message translates to:
  /// **'Message for the group (optional)'**
  String get meetingNote;

  /// No description provided for @meetingNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Meet outside Exit 2.'**
  String get meetingNoteHint;

  /// No description provided for @meetingNoLink.
  ///
  /// In en, this message translates to:
  /// **'No map link is available. Add a landmark to help your group find you.'**
  String get meetingNoLink;

  /// No description provided for @meetingShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open sharing. Try copying the message.'**
  String get meetingShareFailed;

  /// No description provided for @scheduleSameTime.
  ///
  /// In en, this message translates to:
  /// **'Same time'**
  String get scheduleSameTime;

  /// No description provided for @scheduleCheckOrder.
  ///
  /// In en, this message translates to:
  /// **'Check order'**
  String get scheduleCheckOrder;

  /// No description provided for @scheduleConflictPair.
  ///
  /// In en, this message translates to:
  /// **'Stop {firstOrder} at {firstTime} → Stop {secondOrder} at {secondTime}'**
  String scheduleConflictPair(
    int firstOrder,
    String firstTime,
    int secondOrder,
    String secondTime,
  );

  /// No description provided for @scheduleMore.
  ///
  /// In en, this message translates to:
  /// **'Show {count} more'**
  String scheduleMore(int count);

  /// No description provided for @scheduleLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get scheduleLess;

  /// No description provided for @itineraryCards.
  ///
  /// In en, this message translates to:
  /// **'Itinerary cards'**
  String get itineraryCards;

  /// No description provided for @cardSharePage.
  ///
  /// In en, this message translates to:
  /// **'Share this page'**
  String get cardSharePage;

  /// No description provided for @cardPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Notes, photos and map links are left out.'**
  String get cardPrivacy;

  /// No description provided for @cardRenderFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the image. Try again.'**
  String get cardRenderFailed;

  /// No description provided for @cardShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not share this image. Try again.'**
  String get cardShareFailed;

  /// No description provided for @dayTiming.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get dayTiming;

  /// No description provided for @timingTitle.
  ///
  /// In en, this message translates to:
  /// **'Adjust times'**
  String get timingTitle;

  /// No description provided for @timingPickDay.
  ///
  /// In en, this message translates to:
  /// **'Choose a day to adjust'**
  String get timingPickDay;

  /// No description provided for @timingHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a stop to start there. Save a time lock to keep that time in future adjustments.'**
  String get timingHint;

  /// No description provided for @timingUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo last edit'**
  String get timingUndo;

  /// No description provided for @timingReset.
  ///
  /// In en, this message translates to:
  /// **'Reset edits'**
  String get timingReset;

  /// No description provided for @timingLock.
  ///
  /// In en, this message translates to:
  /// **'Lock time'**
  String get timingLock;

  /// No description provided for @timingSkipEmpty.
  ///
  /// In en, this message translates to:
  /// **'Skip when filling times'**
  String get timingSkipEmpty;

  /// No description provided for @timingIncludeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Include when filling times'**
  String get timingIncludeEmpty;

  /// No description provided for @timingSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skip fill'**
  String get timingSkipped;

  /// No description provided for @timingLockSaved.
  ///
  /// In en, this message translates to:
  /// **'Time locks saved'**
  String get timingLockSaved;

  /// No description provided for @timingLocksSave.
  ///
  /// In en, this message translates to:
  /// **'Save time locks'**
  String get timingLocksSave;

  /// No description provided for @timingSaveAll.
  ///
  /// In en, this message translates to:
  /// **'Save times and locks'**
  String get timingSaveAll;

  /// No description provided for @timingDetailLock.
  ///
  /// In en, this message translates to:
  /// **'This time stays fixed when adjusting the schedule. Clearing it also removes the lock.'**
  String get timingDetailLock;

  /// No description provided for @timingRestoreAll.
  ///
  /// In en, this message translates to:
  /// **'Restore previous settings'**
  String get timingRestoreAll;

  /// No description provided for @timingRestoreAllCheck.
  ///
  /// In en, this message translates to:
  /// **'Restore the previous times and locks? Messages already sent will stay the same.'**
  String get timingRestoreAllCheck;

  /// No description provided for @timingRestoredAll.
  ///
  /// In en, this message translates to:
  /// **'Previous times and locks restored.'**
  String get timingRestoredAll;

  /// No description provided for @timingLockProposal.
  ///
  /// In en, this message translates to:
  /// **'Lock at meetup time · {time}'**
  String timingLockProposal(String time);

  /// No description provided for @mapPickStop.
  ///
  /// In en, this message translates to:
  /// **'Choose a stop'**
  String get mapPickStop;

  /// No description provided for @mapNextStop.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get mapNextStop;

  /// No description provided for @mapUntimedBetween.
  ///
  /// In en, this message translates to:
  /// **'{count} untimed in between'**
  String mapUntimedBetween(int count);

  /// No description provided for @mapConnect.
  ///
  /// In en, this message translates to:
  /// **'Link place'**
  String get mapConnect;

  /// No description provided for @mapTimeLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked time'**
  String get mapTimeLocked;

  /// No description provided for @mapChangeStop.
  ///
  /// In en, this message translates to:
  /// **'Change stop'**
  String get mapChangeStop;

  /// No description provided for @timingUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock time'**
  String get timingUnlock;

  /// No description provided for @timingSelect.
  ///
  /// In en, this message translates to:
  /// **'Adjust from here'**
  String get timingSelect;

  /// No description provided for @timingFrom.
  ///
  /// In en, this message translates to:
  /// **'Adjust from stop {number}'**
  String timingFrom(int number);

  /// No description provided for @timingShift.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String timingShift(int minutes);

  /// No description provided for @timingAuto.
  ///
  /// In en, this message translates to:
  /// **'Fill missing times'**
  String get timingAuto;

  /// No description provided for @timingStart.
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get timingStart;

  /// No description provided for @timingGap.
  ///
  /// In en, this message translates to:
  /// **'Time between stops'**
  String get timingGap;

  /// No description provided for @timingApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get timingApply;

  /// No description provided for @timingAutoHelp.
  ///
  /// In en, this message translates to:
  /// **'Fill untimed stops from here. Each existing time sets the starting point for the next interval.'**
  String get timingAutoHelp;

  /// No description provided for @timingMidnight.
  ///
  /// In en, this message translates to:
  /// **'This would cross midnight. Use a shorter interval or move the stop to another day.'**
  String get timingMidnight;

  /// No description provided for @timingConflict.
  ///
  /// In en, this message translates to:
  /// **'Some times overlap or are out of order. Save anyway?'**
  String get timingConflict;

  /// No description provided for @timingSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes ({count})'**
  String timingSave(int count);

  /// No description provided for @timingSaved.
  ///
  /// In en, this message translates to:
  /// **'Schedule saved'**
  String get timingSaved;

  /// No description provided for @timingChanges.
  ///
  /// In en, this message translates to:
  /// **'Schedule update'**
  String get timingChanges;

  /// No description provided for @timingRevert.
  ///
  /// In en, this message translates to:
  /// **'Restore previous times'**
  String get timingRevert;

  /// No description provided for @timingRevertCheck.
  ///
  /// In en, this message translates to:
  /// **'Restore all the times you just changed? Messages already sent will stay the same.'**
  String get timingRevertCheck;

  /// No description provided for @timingRestored.
  ///
  /// In en, this message translates to:
  /// **'Previous times restored.'**
  String get timingRestored;

  /// No description provided for @timingStale.
  ///
  /// In en, this message translates to:
  /// **'The schedule has changed elsewhere. Close and reopen it to edit the latest version.'**
  String get timingStale;

  /// No description provided for @timingDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get timingDone;

  /// No description provided for @timingSend.
  ///
  /// In en, this message translates to:
  /// **'Share changes'**
  String get timingSend;

  /// No description provided for @timingFixed.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get timingFixed;

  /// No description provided for @timingClear.
  ///
  /// In en, this message translates to:
  /// **'Remove time'**
  String get timingClear;

  /// No description provided for @timingSet.
  ///
  /// In en, this message translates to:
  /// **'Set time'**
  String get timingSet;

  /// No description provided for @timingSavedTime.
  ///
  /// In en, this message translates to:
  /// **'Saved in schedule'**
  String get timingSavedTime;

  /// No description provided for @timingOpen.
  ///
  /// In en, this message translates to:
  /// **'Update schedule'**
  String get timingOpen;

  /// No description provided for @timingDraft.
  ///
  /// In en, this message translates to:
  /// **'Edits apply to this message. Choose Update schedule to save the new time.'**
  String get timingDraft;

  /// No description provided for @timingNextDay.
  ///
  /// In en, this message translates to:
  /// **'Next-day times are for this notice only. To move the stop, change its day in place details.'**
  String get timingNextDay;

  /// No description provided for @timingDraftHint.
  ///
  /// In en, this message translates to:
  /// **'The name and message are for this notice only.'**
  String get timingDraftHint;

  /// No description provided for @cardSendAll.
  ///
  /// In en, this message translates to:
  /// **'Share all {count}'**
  String cardSendAll(int count);

  /// No description provided for @timingContinue.
  ///
  /// In en, this message translates to:
  /// **'Shift later stops {delta}'**
  String timingContinue(String delta);

  /// No description provided for @journalEditorTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily journal'**
  String get journalEditorTitle;

  /// No description provided for @journalMoodPrompt.
  ///
  /// In en, this message translates to:
  /// **'How did you feel that day?'**
  String get journalMoodPrompt;

  /// No description provided for @journalHint.
  ///
  /// In en, this message translates to:
  /// **'Write about a moment you want to remember.'**
  String get journalHint;

  /// No description provided for @journalPrivate.
  ///
  /// In en, this message translates to:
  /// **'Your journal and mood stay out of shared itineraries.'**
  String get journalPrivate;

  /// No description provided for @journalMoodHappy.
  ///
  /// In en, this message translates to:
  /// **'Happy'**
  String get journalMoodHappy;

  /// No description provided for @journalMoodCalm.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get journalMoodCalm;

  /// No description provided for @journalMoodExcited.
  ///
  /// In en, this message translates to:
  /// **'Excited'**
  String get journalMoodExcited;

  /// No description provided for @journalMoodTired.
  ///
  /// In en, this message translates to:
  /// **'Tired'**
  String get journalMoodTired;

  /// No description provided for @journalMoodWistful.
  ///
  /// In en, this message translates to:
  /// **'Wistful'**
  String get journalMoodWistful;

  /// No description provided for @journalSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save. Your draft is still here.'**
  String get journalSaveFailed;

  /// No description provided for @journalClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear this day’s entry?'**
  String get journalClearTitle;

  /// No description provided for @journalClearBody.
  ///
  /// In en, this message translates to:
  /// **'Your journal and mood will be cleared. Photos and visits will stay.'**
  String get journalClearBody;

  /// No description provided for @journalName.
  ///
  /// In en, this message translates to:
  /// **'Travel journal'**
  String get journalName;

  /// No description provided for @journalShort.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get journalShort;

  /// No description provided for @journalWrite.
  ///
  /// In en, this message translates to:
  /// **'Write an entry'**
  String get journalWrite;

  /// No description provided for @journalEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get journalEdit;

  /// No description provided for @journalCover.
  ///
  /// In en, this message translates to:
  /// **'Choose cover photo'**
  String get journalCover;

  /// No description provided for @journalSelectCover.
  ///
  /// In en, this message translates to:
  /// **'A photo to remember the day'**
  String get journalSelectCover;

  /// No description provided for @journalCoverDone.
  ///
  /// In en, this message translates to:
  /// **'Cover photo saved.'**
  String get journalCoverDone;

  /// No description provided for @journalWhere.
  ///
  /// In en, this message translates to:
  /// **'Places I visited'**
  String get journalWhere;

  /// No description provided for @journalWhereHint.
  ///
  /// In en, this message translates to:
  /// **'Mark the places you actually visited.'**
  String get journalWhereHint;

  /// No description provided for @journalVisited.
  ///
  /// In en, this message translates to:
  /// **'{count} visited'**
  String journalVisited(int count);

  /// No description provided for @journalWritePrompt.
  ///
  /// In en, this message translates to:
  /// **'What comes to mind first?'**
  String get journalWritePrompt;

  /// No description provided for @journalAddPrompt.
  ///
  /// In en, this message translates to:
  /// **'Keep the day in a photo or a few words.'**
  String get journalAddPrompt;

  /// No description provided for @journalOpenAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get journalOpenAll;

  /// No description provided for @journalAlbum.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get journalAlbum;

  /// No description provided for @journalFind.
  ///
  /// In en, this message translates to:
  /// **'Search trips, places and entries'**
  String get journalFind;

  /// No description provided for @journalNone.
  ///
  /// In en, this message translates to:
  /// **'No memories yet.'**
  String get journalNone;

  /// No description provided for @journalRecall.
  ///
  /// In en, this message translates to:
  /// **'Revisit a trip'**
  String get journalRecall;

  /// No description provided for @journalPickTrip.
  ///
  /// In en, this message translates to:
  /// **'Choose a trip to write about'**
  String get journalPickTrip;

  /// No description provided for @journalOnThisDay.
  ///
  /// In en, this message translates to:
  /// **'{years, plural, =1{A year ago today} other{{years} years ago today}}'**
  String journalOnThisDay(int years);

  /// No description provided for @journalWriteAnother.
  ///
  /// In en, this message translates to:
  /// **'Add a memory'**
  String get journalWriteAnother;

  /// No description provided for @journalNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching memories.'**
  String get journalNoResults;

  /// No description provided for @journalPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'Remember it in photos'**
  String get journalPhotoHint;

  /// No description provided for @journalError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your entries.'**
  String get journalError;

  /// No description provided for @journalVisitedAction.
  ///
  /// In en, this message translates to:
  /// **'Mark as visited'**
  String get journalVisitedAction;

  /// No description provided for @journalResetVisit.
  ///
  /// In en, this message translates to:
  /// **'Unmark visit'**
  String get journalResetVisit;

  /// No description provided for @journalAlbumCode.
  ///
  /// In en, this message translates to:
  /// **'MEMORIES'**
  String get journalAlbumCode;

  /// No description provided for @sharePlaceView.
  ///
  /// In en, this message translates to:
  /// **'View place'**
  String get sharePlaceView;

  /// No description provided for @shareMapLinks.
  ///
  /// In en, this message translates to:
  /// **'Map links'**
  String get shareMapLinks;

  /// No description provided for @dayRoute.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get dayRoute;

  /// No description provided for @routeTitle.
  ///
  /// In en, this message translates to:
  /// **'Compare routes'**
  String get routeTitle;

  /// No description provided for @routeBasis.
  ///
  /// In en, this message translates to:
  /// **'Distances use straight lines between stops. Check the map app for roads and travel times.'**
  String get routeBasis;

  /// No description provided for @routeCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current order'**
  String get routeCurrent;

  /// No description provided for @routeSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested order'**
  String get routeSuggested;

  /// No description provided for @routeNoChange.
  ///
  /// In en, this message translates to:
  /// **'No shorter route found with these settings.'**
  String get routeNoChange;

  /// No description provided for @routeLockStart.
  ///
  /// In en, this message translates to:
  /// **'Keep start'**
  String get routeLockStart;

  /// No description provided for @routeLockEnd.
  ///
  /// In en, this message translates to:
  /// **'Keep end'**
  String get routeLockEnd;

  /// No description provided for @routeLockTimes.
  ///
  /// In en, this message translates to:
  /// **'Keep timed stops'**
  String get routeLockTimes;

  /// No description provided for @routeLockHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a lock to keep a stop in its original position. Visit times stay the same.'**
  String get routeLockHint;

  /// No description provided for @routeShorter.
  ///
  /// In en, this message translates to:
  /// **'{distance} shorter'**
  String routeShorter(String distance);

  /// No description provided for @routeUnmapped.
  ///
  /// In en, this message translates to:
  /// **'The full distance is unavailable. Tap a missing stop to check its location.'**
  String get routeUnmapped;

  /// No description provided for @routeCheck.
  ///
  /// In en, this message translates to:
  /// **'Check location'**
  String get routeCheck;

  /// No description provided for @routeFrom.
  ///
  /// In en, this message translates to:
  /// **'Was #{n}'**
  String routeFrom(int n);

  /// No description provided for @routeApply.
  ///
  /// In en, this message translates to:
  /// **'Apply suggested order'**
  String get routeApply;

  /// No description provided for @routeApplied.
  ///
  /// In en, this message translates to:
  /// **'Stop order updated.'**
  String get routeApplied;

  /// No description provided for @routeRestore.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get routeRestore;

  /// No description provided for @routeRestored.
  ///
  /// In en, this message translates to:
  /// **'Previous order restored.'**
  String get routeRestored;

  /// No description provided for @routeStale.
  ///
  /// In en, this message translates to:
  /// **'The trip has changed. Try again from the updated itinerary.'**
  String get routeStale;

  /// No description provided for @routeDirect.
  ///
  /// In en, this message translates to:
  /// **'Total straight-line distance'**
  String get routeDirect;

  /// No description provided for @journalVisitPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Visits and journal entries stay out of shared itineraries.'**
  String get journalVisitPrivacy;

  /// No description provided for @shareMissingLinks.
  ///
  /// In en, this message translates to:
  /// **'Missing map links · {count}'**
  String shareMissingLinks(int count);

  /// No description provided for @shareMissingHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the stop on your map and link its location so others can get directions.'**
  String get shareMissingHint;

  /// No description provided for @shareMissingShow.
  ///
  /// In en, this message translates to:
  /// **'Show stops'**
  String get shareMissingShow;

  /// No description provided for @routeMissing.
  ///
  /// In en, this message translates to:
  /// **'{count} missing · Known segments only'**
  String routeMissing(int count);

  /// No description provided for @routePartial.
  ///
  /// In en, this message translates to:
  /// **'Missing stops and their neighbors stay in place. Only connected segments are compared.'**
  String get routePartial;

  /// No description provided for @routeLockOne.
  ///
  /// In en, this message translates to:
  /// **'Keep {name} in its original position'**
  String routeLockOne(String name);

  /// No description provided for @routeUnlockOne.
  ///
  /// In en, this message translates to:
  /// **'Unlock {name}'**
  String routeUnlockOne(String name);

  /// No description provided for @routeLocksSave.
  ///
  /// In en, this message translates to:
  /// **'Save fixed stops'**
  String get routeLocksSave;

  /// No description provided for @routeLocksDone.
  ///
  /// In en, this message translates to:
  /// **'Fixed stops saved.'**
  String get routeLocksDone;

  /// No description provided for @routeLocksUndo.
  ///
  /// In en, this message translates to:
  /// **'Previous settings restored.'**
  String get routeLocksUndo;

  /// No description provided for @routeBound.
  ///
  /// In en, this message translates to:
  /// **'Stops next to missing locations stay in place.'**
  String get routeBound;

  /// No description provided for @exportPhotoOption.
  ///
  /// In en, this message translates to:
  /// **'Include photos and cover choices (ZIP)'**
  String get exportPhotoOption;

  /// No description provided for @exportPhotoNotice.
  ///
  /// In en, this message translates to:
  /// **'Includes app copies of photos and personal entries without encryption. Originals and drafts are excluded. Save the file somewhere private.'**
  String get exportPhotoNotice;

  /// No description provided for @exportNoPhoto.
  ///
  /// In en, this message translates to:
  /// **'Saves a JSON file without photos.'**
  String get exportNoPhoto;

  /// No description provided for @importPhotos.
  ///
  /// In en, this message translates to:
  /// **'Includes {count} photos and cover choices.'**
  String importPhotos(int count);

  /// No description provided for @backupBusy.
  ///
  /// In en, this message translates to:
  /// **'Processing backup…'**
  String get backupBusy;

  /// No description provided for @routeLoading.
  ///
  /// In en, this message translates to:
  /// **'Looking up stops. Tap Route again in a moment.'**
  String get routeLoading;

  /// No description provided for @photoBackupLimit.
  ///
  /// In en, this message translates to:
  /// **'Up to 5,000 photos, 8 MB per file and 1 GB total.'**
  String get photoBackupLimit;

  /// No description provided for @photoBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not back up photos. Check available storage, missing photos and size limits.'**
  String get photoBackupFailed;

  /// No description provided for @backupPhotoCheck.
  ///
  /// In en, this message translates to:
  /// **'Review photos'**
  String get backupPhotoCheck;

  /// No description provided for @backupPhotoIssue.
  ///
  /// In en, this message translates to:
  /// **'Photo {number} on day {day} of “{travel}” could not be read. No incomplete backup was saved. Check that photo or export again without photos.'**
  String backupPhotoIssue(String travel, int day, int number);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ko'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ko':
      return AppLocalizationsKo();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
