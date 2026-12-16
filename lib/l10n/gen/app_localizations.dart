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

  /// No description provided for @courseImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get courseImport;

  /// No description provided for @courseImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import a route'**
  String get courseImportTitle;

  /// No description provided for @courseShareSource.
  ///
  /// In en, this message translates to:
  /// **'Shared itinerary'**
  String get courseShareSource;

  /// No description provided for @courseListSource.
  ///
  /// In en, this message translates to:
  /// **'Place list'**
  String get courseListSource;

  /// No description provided for @coursePasteText.
  ///
  /// In en, this message translates to:
  /// **'Paste and review'**
  String get coursePasteText;

  /// No description provided for @coursePasteGuide.
  ///
  /// In en, this message translates to:
  /// **'Paste the itinerary you received, including its title and map links.'**
  String get coursePasteGuide;

  /// No description provided for @courseListGuide.
  ///
  /// In en, this message translates to:
  /// **'Paste a list from chat, one place per line. Put times first and map links after the name or on the next line.'**
  String get courseListGuide;

  /// No description provided for @courseTextExample.
  ///
  /// In en, this message translates to:
  /// **'Winter by the sea (Busan)\n\n[Day 2]\n1. 09:00 Haeundae Station\n2. Haeundae Beach'**
  String get courseTextExample;

  /// No description provided for @courseListExample.
  ///
  /// In en, this message translates to:
  /// **'09:00 Haeundae Station\nHaeundae Beach\nMipo Station\n15:30 Café in Songjeong'**
  String get courseListExample;

  /// No description provided for @courseInputError.
  ///
  /// In en, this message translates to:
  /// **'Check the title, day headings and numbered stops. For names only, choose Place list.'**
  String get courseInputError;

  /// No description provided for @courseTooLong.
  ///
  /// In en, this message translates to:
  /// **'The text or place name is too long. Try one day at a time.'**
  String get courseTooLong;

  /// No description provided for @courseTooMany.
  ///
  /// In en, this message translates to:
  /// **'You can add up to 200 places at a time.'**
  String get courseTooMany;

  /// No description provided for @courseListError.
  ///
  /// In en, this message translates to:
  /// **'Open a numbered itinerary with day headings under Shared itinerary.'**
  String get courseListError;

  /// No description provided for @courseReview.
  ///
  /// In en, this message translates to:
  /// **'Review route'**
  String get courseReview;

  /// No description provided for @courseNew.
  ///
  /// In en, this message translates to:
  /// **'Create my trip'**
  String get courseNew;

  /// No description provided for @courseRevisit.
  ///
  /// In en, this message translates to:
  /// **'Reuse this route'**
  String get courseRevisit;

  /// No description provided for @coursePrivacy.
  ///
  /// In en, this message translates to:
  /// **'Only selected places and times are copied. Dates, private notes and photos stay out.'**
  String get coursePrivacy;

  /// No description provided for @courseEditInput.
  ///
  /// In en, this message translates to:
  /// **'Edit input'**
  String get courseEditInput;

  /// No description provided for @courseChooseDay.
  ///
  /// In en, this message translates to:
  /// **'Days to include'**
  String get courseChooseDay;

  /// No description provided for @courseAll.
  ///
  /// In en, this message translates to:
  /// **'All days'**
  String get courseAll;

  /// No description provided for @courseSaveCount.
  ///
  /// In en, this message translates to:
  /// **'Continue with {count} stops'**
  String courseSaveCount(int count);

  /// No description provided for @courseAddCount.
  ///
  /// In en, this message translates to:
  /// **'Add {count} stops to {day}'**
  String courseAddCount(String day, int count);

  /// No description provided for @courseAddedCount.
  ///
  /// In en, this message translates to:
  /// **'Added {count} stops to {day}.'**
  String courseAddedCount(String day, int count);

  /// No description provided for @courseAddList.
  ///
  /// In en, this message translates to:
  /// **'Add multiple places'**
  String get courseAddList;

  /// No description provided for @courseNamedOnly.
  ///
  /// In en, this message translates to:
  /// **'Name only'**
  String get courseNamedOnly;

  /// No description provided for @courseConfirmedPin.
  ///
  /// In en, this message translates to:
  /// **'Shared pin'**
  String get courseConfirmedPin;

  /// No description provided for @courseGoogle.
  ///
  /// In en, this message translates to:
  /// **'Google Maps'**
  String get courseGoogle;

  /// No description provided for @courseKakao.
  ///
  /// In en, this message translates to:
  /// **'KakaoMap'**
  String get courseKakao;

  /// No description provided for @courseSelect.
  ///
  /// In en, this message translates to:
  /// **'Include {place}'**
  String courseSelect(String place);

  /// No description provided for @courseEditStop.
  ///
  /// In en, this message translates to:
  /// **'Check name and time'**
  String get courseEditStop;

  /// No description provided for @courseTimeHint.
  ///
  /// In en, this message translates to:
  /// **'24-hour time, e.g. 14:30'**
  String get courseTimeHint;

  /// No description provided for @courseTimeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a time from 00:00 to 23:59.'**
  String get courseTimeInvalid;

  /// No description provided for @courseKeepTime.
  ///
  /// In en, this message translates to:
  /// **'Keep visit times'**
  String get courseKeepTime;

  /// No description provided for @courseMix.
  ///
  /// In en, this message translates to:
  /// **'Some stops use a different map provider. Remove those links or uncheck the stops.'**
  String get courseMix;

  /// No description provided for @courseWrongCity.
  ///
  /// In en, this message translates to:
  /// **'Choose a destination that matches the map links.'**
  String get courseWrongCity;

  /// No description provided for @coursePickCity.
  ///
  /// In en, this message translates to:
  /// **'Choose a destination for this route.'**
  String get coursePickCity;

  /// No description provided for @courseReviewInfo.
  ///
  /// In en, this message translates to:
  /// **'Tap a name or time to edit. Choose a city to look up places and plan your route.'**
  String get courseReviewInfo;

  /// No description provided for @courseSummary.
  ///
  /// In en, this message translates to:
  /// **'{days} · {count} stops · Review'**
  String courseSummary(String days, int count);

  /// No description provided for @courseRouteDiff.
  ///
  /// In en, this message translates to:
  /// **'Straight line {before} → {after}'**
  String courseRouteDiff(String before, String after);

  /// No description provided for @courseRouteOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original order'**
  String get courseRouteOriginal;

  /// No description provided for @courseRouteShorter.
  ///
  /// In en, this message translates to:
  /// **'Suggested order'**
  String get courseRouteShorter;

  /// No description provided for @courseNoTime.
  ///
  /// In en, this message translates to:
  /// **'Keep time in name'**
  String get courseNoTime;

  /// No description provided for @courseNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter a place name.'**
  String get courseNameEmpty;

  /// No description provided for @routeNoSlots.
  ///
  /// In en, this message translates to:
  /// **'All stops are fixed. Unlock at least two to compare their order.'**
  String get routeNoSlots;

  /// No description provided for @routeOneSlot.
  ///
  /// In en, this message translates to:
  /// **'Only one stop can move. Unlock one more to compare.'**
  String get routeOneSlot;

  /// No description provided for @routeNotEnoughLocated.
  ///
  /// In en, this message translates to:
  /// **'Two stops in the same mapped section must be free to move.'**
  String get routeNotEnoughLocated;

  /// No description provided for @routeAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Save {distance} in a straight line · Compare'**
  String routeAutoHint(String distance);

  /// No description provided for @routeInsertHint.
  ///
  /// In en, this message translates to:
  /// **'Move the last stop to save {distance} in a straight line'**
  String routeInsertHint(String distance);

  /// No description provided for @routeInsertTry.
  ///
  /// In en, this message translates to:
  /// **'Try moving the last stop'**
  String get routeInsertTry;

  /// No description provided for @routeInsertDescription.
  ///
  /// In en, this message translates to:
  /// **'Place {stop} after {before}. The other stops keep their order and times.'**
  String routeInsertDescription(String stop, String before);

  /// No description provided for @routeBackToCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare all stops'**
  String get routeBackToCompare;

  /// No description provided for @routeInsertionTitle.
  ///
  /// In en, this message translates to:
  /// **'Place the last stop'**
  String get routeInsertionTitle;

  /// No description provided for @routeInsertApply.
  ///
  /// In en, this message translates to:
  /// **'Insert here'**
  String get routeInsertApply;

  /// No description provided for @courseIncludeGuide.
  ///
  /// In en, this message translates to:
  /// **'Include import instructions'**
  String get courseIncludeGuide;

  /// No description provided for @courseIncludeDetail.
  ///
  /// In en, this message translates to:
  /// **'Friends can open map links without installing this app.'**
  String get courseIncludeDetail;

  /// No description provided for @courseGuideLine.
  ///
  /// In en, this message translates to:
  /// **'Copy this message and tap Import on the home screen.'**
  String get courseGuideLine;

  /// No description provided for @shareCurrentEmpty.
  ///
  /// In en, this message translates to:
  /// **'No stops on this day. Select another day or all days.'**
  String get shareCurrentEmpty;

  /// No description provided for @memoryPass.
  ///
  /// In en, this message translates to:
  /// **'Memory pass'**
  String get memoryPass;

  /// No description provided for @memoryPassShare.
  ///
  /// In en, this message translates to:
  /// **'Share pass'**
  String get memoryPassShare;

  /// No description provided for @memoryPassShareBoth.
  ///
  /// In en, this message translates to:
  /// **'Share pass and route'**
  String get memoryPassShareBoth;

  /// No description provided for @memoryPassGuide.
  ///
  /// In en, this message translates to:
  /// **'Your pass includes only what you select. Your original photo and journal stay private.'**
  String get memoryPassGuide;

  /// No description provided for @memoryPassNote.
  ///
  /// In en, this message translates to:
  /// **'Add a line to your pass'**
  String get memoryPassNote;

  /// No description provided for @memoryPassNoteHint.
  ///
  /// In en, this message translates to:
  /// **'The day we walked until sunset'**
  String get memoryPassNoteHint;

  /// No description provided for @memoryPassCity.
  ///
  /// In en, this message translates to:
  /// **'A day away'**
  String get memoryPassCity;

  /// No description provided for @memoryPassDate.
  ///
  /// In en, this message translates to:
  /// **'Show the trip date'**
  String get memoryPassDate;

  /// No description provided for @memoryPassPhoto.
  ///
  /// In en, this message translates to:
  /// **'Pass photo'**
  String get memoryPassPhoto;

  /// No description provided for @memoryPassNoPhoto.
  ///
  /// In en, this message translates to:
  /// **'No photo'**
  String get memoryPassNoPhoto;

  /// No description provided for @memoryPassPlaces.
  ///
  /// In en, this message translates to:
  /// **'Choose places you visited'**
  String get memoryPassPlaces;

  /// No description provided for @memoryPassNoStops.
  ///
  /// In en, this message translates to:
  /// **'Mark places as visited in your journal to add them here.'**
  String get memoryPassNoStops;

  /// No description provided for @memoryPassMore.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String memoryPassMore(int count);

  /// No description provided for @memoryPassCap.
  ///
  /// In en, this message translates to:
  /// **'The pass shows four stops and the remaining count. The route text includes every selected stop.'**
  String get memoryPassCap;

  /// No description provided for @memoryPassAttach.
  ///
  /// In en, this message translates to:
  /// **'Attach route and directions'**
  String get memoryPassAttach;

  /// No description provided for @memoryPassTextInfo.
  ///
  /// In en, this message translates to:
  /// **'Some apps accept only the image. You can also copy the route separately.'**
  String get memoryPassTextInfo;

  /// No description provided for @memoryPassCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy route'**
  String get memoryPassCopy;

  /// No description provided for @memoryPassPreview.
  ///
  /// In en, this message translates to:
  /// **'Shared route preview'**
  String get memoryPassPreview;

  /// No description provided for @memoryPassPhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'This photo is unavailable. Choose another or make the pass without one.'**
  String get memoryPassPhotoFailed;

  /// No description provided for @memoryPassPickPhoto.
  ///
  /// In en, this message translates to:
  /// **'Pass photo {number}'**
  String memoryPassPickPhoto(int number);

  /// No description provided for @courseExampleTitle.
  ///
  /// In en, this message translates to:
  /// **'Try a day in Busan'**
  String get courseExampleTitle;

  /// No description provided for @courseExampleDetail.
  ///
  /// In en, this message translates to:
  /// **'Find a shorter route through six stops while keeping your appointments.'**
  String get courseExampleDetail;

  /// No description provided for @courseExampleNotice.
  ///
  /// In en, this message translates to:
  /// **'These pins are approximate. Check them on a map before you save.'**
  String get courseExampleNotice;

  /// No description provided for @courseExampleBack.
  ///
  /// In en, this message translates to:
  /// **'Back to input'**
  String get courseExampleBack;

  /// No description provided for @courseInputPrivacy.
  ///
  /// In en, this message translates to:
  /// **'The preview runs on your device. Leave personal messages out.'**
  String get courseInputPrivacy;

  /// No description provided for @routeLocateCount.
  ///
  /// In en, this message translates to:
  /// **'Check {count} missing locations to compare routes'**
  String routeLocateCount(int count);

  /// No description provided for @routeShareNew.
  ///
  /// In en, this message translates to:
  /// **'Share the updated route'**
  String get routeShareNew;

  /// No description provided for @courseBadLine.
  ///
  /// In en, this message translates to:
  /// **'Check line {line}. Remove any extra messages and check day and stop numbers.'**
  String courseBadLine(int line);

  /// No description provided for @leaveTitle.
  ///
  /// In en, this message translates to:
  /// **'When to leave'**
  String get leaveTitle;

  /// No description provided for @leaveRouteHint.
  ///
  /// In en, this message translates to:
  /// **'Tap an appointment time to work out when to leave.'**
  String get leaveRouteHint;

  /// No description provided for @leaveTarget.
  ///
  /// In en, this message translates to:
  /// **'{place} by {time}'**
  String leaveTarget(String time, String place);

  /// No description provided for @leaveGuide.
  ///
  /// In en, this message translates to:
  /// **'Check the start point and travel mode in your maps app, then enter the travel time here.'**
  String get leaveGuide;

  /// No description provided for @leaveVia.
  ///
  /// In en, this message translates to:
  /// **'Include travel and time spent at the {count} stops along the way.'**
  String leaveVia(int count);

  /// No description provided for @leaveMinutes.
  ///
  /// In en, this message translates to:
  /// **'Total travel time in minutes'**
  String get leaveMinutes;

  /// No description provided for @leaveLimit.
  ///
  /// In en, this message translates to:
  /// **'Travel and extra time must total no more than 1,440 minutes. Enter at least 1 travel minute.'**
  String get leaveLimit;

  /// No description provided for @leaveBuffer.
  ///
  /// In en, this message translates to:
  /// **'Time to spare on arrival'**
  String get leaveBuffer;

  /// No description provided for @leaveBy.
  ///
  /// In en, this message translates to:
  /// **'Leave by {time}'**
  String leaveBy(String time);

  /// No description provided for @leavePrevDay.
  ///
  /// In en, this message translates to:
  /// **'Leave by {time} the day before'**
  String leavePrevDay(String time);

  /// No description provided for @leaveRemaining.
  ///
  /// In en, this message translates to:
  /// **'{duration} between your {time} appointment and departure.'**
  String leaveRemaining(String time, String duration);

  /// No description provided for @leaveTight.
  ///
  /// In en, this message translates to:
  /// **'You would have to leave right at your {time} appointment.'**
  String leaveTight(String time);

  /// No description provided for @leaveConflict.
  ///
  /// In en, this message translates to:
  /// **'You would need to leave {duration} before your {time} appointment. Adjust your schedule.'**
  String leaveConflict(String time, String duration);

  /// No description provided for @leavePreview.
  ///
  /// In en, this message translates to:
  /// **'Based on the times you enter. Your itinerary stays the same.'**
  String get leavePreview;

  /// No description provided for @leaveHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} hr'**
  String leaveHours(int hours);

  /// No description provided for @pinSketch.
  ///
  /// In en, this message translates to:
  /// **'Straight lines between pins'**
  String get pinSketch;

  /// No description provided for @pinSketchOffline.
  ///
  /// In en, this message translates to:
  /// **'Map unavailable · Pin route'**
  String get pinSketchOffline;

  /// No description provided for @courseCopyTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} (copy)'**
  String courseCopyTitle(String name);

  /// No description provided for @coursePlanner.
  ///
  /// In en, this message translates to:
  /// **'Places and route'**
  String get coursePlanner;

  /// No description provided for @coursePlanNow.
  ///
  /// In en, this message translates to:
  /// **'Match places and plan'**
  String get coursePlanNow;

  /// No description provided for @coursePlanAgain.
  ///
  /// In en, this message translates to:
  /// **'Plan by day'**
  String get coursePlanAgain;

  /// No description provided for @coursePlanOverview.
  ///
  /// In en, this message translates to:
  /// **'Directions for {linked} of {total}'**
  String coursePlanOverview(int linked, int total);

  /// No description provided for @coursePlanPending.
  ///
  /// In en, this message translates to:
  /// **'Review unmatched places first. Tap a stop to change the selection.'**
  String get coursePlanPending;

  /// No description provided for @coursePlanLocal.
  ///
  /// In en, this message translates to:
  /// **'Review past places first. Tap a new place to enter its map link or coordinates.'**
  String get coursePlanLocal;

  /// No description provided for @coursePlanConsent.
  ///
  /// In en, this message translates to:
  /// **'Search sends the names or IDs of places that need locations to {provider}.'**
  String coursePlanConsent(String provider);

  /// No description provided for @coursePlanSearch.
  ///
  /// In en, this message translates to:
  /// **'Search {count} names'**
  String coursePlanSearch(int count);

  /// No description provided for @coursePlanBusy.
  ///
  /// In en, this message translates to:
  /// **'Searching {count} of {total}'**
  String coursePlanBusy(int count, int total);

  /// No description provided for @coursePlanStop.
  ///
  /// In en, this message translates to:
  /// **'Stop search'**
  String get coursePlanStop;

  /// No description provided for @coursePlanChoose.
  ///
  /// In en, this message translates to:
  /// **'{count} matches · Choose one'**
  String coursePlanChoose(int count);

  /// No description provided for @coursePlanSelect.
  ///
  /// In en, this message translates to:
  /// **'Choose a location'**
  String get coursePlanSelect;

  /// No description provided for @coursePlanNone.
  ///
  /// In en, this message translates to:
  /// **'Try another search'**
  String get coursePlanNone;

  /// No description provided for @coursePlanNameOnly.
  ///
  /// In en, this message translates to:
  /// **'Keep name only'**
  String get coursePlanNameOnly;

  /// No description provided for @coursePlanSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved in {trip}'**
  String coursePlanSaved(String trip);

  /// No description provided for @coursePlanUse.
  ///
  /// In en, this message translates to:
  /// **'Use selected locations'**
  String get coursePlanUse;

  /// No description provided for @coursePlanUseRoute.
  ///
  /// In en, this message translates to:
  /// **'Use route for {days} day(s)'**
  String coursePlanUseRoute(int days);

  /// No description provided for @coursePlanOriginal.
  ///
  /// In en, this message translates to:
  /// **'Keep original order'**
  String get coursePlanOriginal;

  /// No description provided for @coursePlanOrder.
  ///
  /// In en, this message translates to:
  /// **'Group nearby stops'**
  String get coursePlanOrder;

  /// No description provided for @coursePlanTripDays.
  ///
  /// In en, this message translates to:
  /// **'Split over'**
  String get coursePlanTripDays;

  /// No description provided for @coursePlanLodge.
  ///
  /// In en, this message translates to:
  /// **'Start and end each day at'**
  String get coursePlanLodge;

  /// No description provided for @coursePlanNoLodge.
  ///
  /// In en, this message translates to:
  /// **'No hotel'**
  String get coursePlanNoLodge;

  /// No description provided for @coursePlanDistance.
  ///
  /// In en, this message translates to:
  /// **'Straight-line total {distance}'**
  String coursePlanDistance(String distance);

  /// No description provided for @coursePlanTimeNote.
  ///
  /// In en, this message translates to:
  /// **'Times you entered stay fixed. Check the day of each booking after splitting.'**
  String get coursePlanTimeNote;

  /// No description provided for @coursePlanDone.
  ///
  /// In en, this message translates to:
  /// **'Confirm locations to group nearby places.'**
  String get coursePlanDone;

  /// No description provided for @coursePlanFix.
  ///
  /// In en, this message translates to:
  /// **'Match {count} places'**
  String coursePlanFix(int count);

  /// No description provided for @coursePlanManual.
  ///
  /// In en, this message translates to:
  /// **'Place a pin'**
  String get coursePlanManual;

  /// No description provided for @coursePlanUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo plan'**
  String get coursePlanUndo;

  /// No description provided for @coursePlanLookUp.
  ///
  /// In en, this message translates to:
  /// **'Look up location'**
  String get coursePlanLookUp;

  /// No description provided for @coursePlanRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry unmatched places'**
  String get coursePlanRetry;

  /// No description provided for @coursePlanFindOther.
  ///
  /// In en, this message translates to:
  /// **'Edit search term'**
  String get coursePlanFindOther;

  /// No description provided for @coursePlanReady.
  ///
  /// In en, this message translates to:
  /// **'Linked stops include a map link when shared.'**
  String get coursePlanReady;

  /// No description provided for @coursePlanQuickAdd.
  ///
  /// In en, this message translates to:
  /// **'Start with a list'**
  String get coursePlanQuickAdd;

  /// No description provided for @coursePlanReviewPin.
  ///
  /// In en, this message translates to:
  /// **'View on map'**
  String get coursePlanReviewPin;

  /// No description provided for @coursePlanNotFound.
  ///
  /// In en, this message translates to:
  /// **'No matches · Search again'**
  String get coursePlanNotFound;

  /// No description provided for @paceTitle.
  ///
  /// In en, this message translates to:
  /// **'Travel and stops'**
  String get paceTitle;

  /// No description provided for @pacePlan.
  ///
  /// In en, this message translates to:
  /// **'Plan around travel times'**
  String get pacePlan;

  /// No description provided for @paceHelp.
  ///
  /// In en, this message translates to:
  /// **'Times you set stay fixed. Estimates can be recalculated. Check travel times and stops below.'**
  String get paceHelp;

  /// No description provided for @paceOnlyTimes.
  ///
  /// In en, this message translates to:
  /// **'Only empty and estimated times are updated. Travel and stop durations stay on this screen.'**
  String get paceOnlyTimes;

  /// No description provided for @paceStart.
  ///
  /// In en, this message translates to:
  /// **'First arrival'**
  String get paceStart;

  /// No description provided for @paceBuffer.
  ///
  /// In en, this message translates to:
  /// **'Before appointments'**
  String get paceBuffer;

  /// No description provided for @paceWalk.
  ///
  /// In en, this message translates to:
  /// **'Walking'**
  String get paceWalk;

  /// No description provided for @paceDrive.
  ///
  /// In en, this message translates to:
  /// **'Driving'**
  String get paceDrive;

  /// No description provided for @paceTransit.
  ///
  /// In en, this message translates to:
  /// **'Transit'**
  String get paceTransit;

  /// No description provided for @paceMove.
  ///
  /// In en, this message translates to:
  /// **'Travel {minutes} min'**
  String paceMove(int minutes);

  /// No description provided for @paceVisit.
  ///
  /// In en, this message translates to:
  /// **'Stay {minutes} min'**
  String paceVisit(int minutes);

  /// No description provided for @paceMin.
  ///
  /// In en, this message translates to:
  /// **'{n} min'**
  String paceMin(int n);

  /// No description provided for @paceEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimate missing walks'**
  String get paceEstimate;

  /// No description provided for @paceEstimateHint.
  ///
  /// In en, this message translates to:
  /// **'Estimates assume 4 km/h in a straight line. Check actual paths and crossings on the map.'**
  String get paceEstimateHint;

  /// No description provided for @paceSourceManual.
  ///
  /// In en, this message translates to:
  /// **'Entered'**
  String get paceSourceManual;

  /// No description provided for @paceSourceWalk.
  ///
  /// In en, this message translates to:
  /// **'Straight-line estimate'**
  String get paceSourceWalk;

  /// No description provided for @paceSourceLive.
  ///
  /// In en, this message translates to:
  /// **'Checked now · {provider}'**
  String paceSourceLive(String provider);

  /// No description provided for @paceApiHint.
  ///
  /// In en, this message translates to:
  /// **'Lookups send endpoints or place IDs to {provider}. Current travel times may change before your trip.'**
  String paceApiHint(String provider);

  /// No description provided for @paceFetch.
  ///
  /// In en, this message translates to:
  /// **'Look up {count} legs'**
  String paceFetch(int count);

  /// No description provided for @paceFetchOne.
  ///
  /// In en, this message translates to:
  /// **'Refresh this leg'**
  String get paceFetchOne;

  /// No description provided for @paceFetchFailed.
  ///
  /// In en, this message translates to:
  /// **'Enter travel times from your map for unavailable legs.'**
  String get paceFetchFailed;

  /// No description provided for @paceMissing.
  ///
  /// In en, this message translates to:
  /// **'{count} travel times needed'**
  String paceMissing(int count);

  /// No description provided for @paceEnd.
  ///
  /// In en, this message translates to:
  /// **'Last arrival at {time}'**
  String paceEnd(String time);

  /// No description provided for @paceMidnight.
  ///
  /// In en, this message translates to:
  /// **'This plan crosses midnight. Shorten it or move a stop to the next day.'**
  String get paceMidnight;

  /// No description provided for @paceEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter travel time'**
  String get paceEnter;

  /// No description provided for @paceStay.
  ///
  /// In en, this message translates to:
  /// **'Time at this stop'**
  String get paceStay;

  /// No description provided for @paceLate.
  ///
  /// In en, this message translates to:
  /// **'ETA {time} · {n} min late'**
  String paceLate(String time, int n);

  /// No description provided for @paceWarn.
  ///
  /// In en, this message translates to:
  /// **'Late for {count} stops'**
  String paceWarn(int count);

  /// No description provided for @paceMargin.
  ///
  /// In en, this message translates to:
  /// **'ETA {time} · {n} min to spare'**
  String paceMargin(String time, int n);

  /// No description provided for @paceFix.
  ///
  /// In en, this message translates to:
  /// **'Cut {n} min from visits'**
  String paceFix(int n);

  /// No description provided for @paceFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed time'**
  String get paceFixed;

  /// No description provided for @paceReview.
  ///
  /// In en, this message translates to:
  /// **'Apply to schedule'**
  String get paceReview;

  /// No description provided for @paceNothing.
  ///
  /// In en, this message translates to:
  /// **'Done reviewing'**
  String get paceNothing;

  /// No description provided for @paceCheck.
  ///
  /// In en, this message translates to:
  /// **'Travel to {place}'**
  String paceCheck(String place);

  /// No description provided for @paceHint.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get paceHint;

  /// No description provided for @paceRange.
  ///
  /// In en, this message translates to:
  /// **'Enter {min} to 1,439 minutes.'**
  String paceRange(int min);

  /// No description provided for @paceUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo shorter visits'**
  String get paceUndo;

  /// No description provided for @paceNoTime.
  ///
  /// In en, this message translates to:
  /// **'Check earlier legs'**
  String get paceNoTime;

  /// No description provided for @paceOvernight.
  ///
  /// In en, this message translates to:
  /// **'Next day {time}'**
  String paceOvernight(String time);

  /// No description provided for @paceMayWalk.
  ///
  /// In en, this message translates to:
  /// **'Includes estimated walks.'**
  String get paceMayWalk;

  /// No description provided for @paceReviewEdit.
  ///
  /// In en, this message translates to:
  /// **'Adjust earlier visits or travel modes to arrive on time.'**
  String get paceReviewEdit;

  /// No description provided for @paceAllSet.
  ///
  /// In en, this message translates to:
  /// **'Day plan'**
  String get paceAllSet;

  /// No description provided for @goMode.
  ///
  /// In en, this message translates to:
  /// **'Travel mode'**
  String get goMode;

  /// No description provided for @goNext.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get goNext;

  /// No description provided for @goCount.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} visited'**
  String goCount(int done, int total);

  /// No description provided for @goVisit.
  ///
  /// In en, this message translates to:
  /// **'Mark visited and continue'**
  String get goVisit;

  /// No description provided for @goComplete.
  ///
  /// In en, this message translates to:
  /// **'All stops visited'**
  String get goComplete;

  /// No description provided for @goReady.
  ///
  /// In en, this message translates to:
  /// **'Add photos and remember this day.'**
  String get goReady;

  /// No description provided for @goNow.
  ///
  /// In en, this message translates to:
  /// **'Replan from here'**
  String get goNow;

  /// No description provided for @goPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your location is used once to compare straight-line distances. It is not saved or shared.'**
  String get goPrivacy;

  /// No description provided for @goDisabled.
  ///
  /// In en, this message translates to:
  /// **'Location services are off. You can continue with the original route.'**
  String get goDisabled;

  /// No description provided for @goDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow location access to replan from here.'**
  String get goDenied;

  /// No description provided for @goBlocked.
  ///
  /// In en, this message translates to:
  /// **'Enable location access for this app in Settings.'**
  String get goBlocked;

  /// No description provided for @goUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Location unavailable. Try again.'**
  String get goUnavailable;

  /// No description provided for @goMissing.
  ///
  /// In en, this message translates to:
  /// **'Link the remaining places to replan this route.'**
  String get goMissing;

  /// No description provided for @goCurrent.
  ///
  /// In en, this message translates to:
  /// **'Straight-line distance from here'**
  String get goCurrent;

  /// No description provided for @goNone.
  ///
  /// In en, this message translates to:
  /// **'Changing the remaining order would not shorten the straight-line distance.'**
  String get goNone;

  /// No description provided for @goKeep.
  ///
  /// In en, this message translates to:
  /// **'Visited stops, appointments and locked stops stay in place.'**
  String get goKeep;

  /// No description provided for @goStart.
  ///
  /// In en, this message translates to:
  /// **'Your location'**
  String get goStart;

  /// No description provided for @goEstimate.
  ///
  /// In en, this message translates to:
  /// **'About {n} min walking · straight-line estimate'**
  String goEstimate(int n);

  /// No description provided for @goCheckLeave.
  ///
  /// In en, this message translates to:
  /// **'Plan departure'**
  String get goCheckLeave;

  /// No description provided for @goLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave at {time} · 10 min buffer'**
  String goLeave(String time);

  /// No description provided for @goOther.
  ///
  /// In en, this message translates to:
  /// **'Other stops'**
  String get goOther;

  /// No description provided for @goShow.
  ///
  /// In en, this message translates to:
  /// **'Open itinerary map'**
  String get goShow;

  /// No description provided for @goSeen.
  ///
  /// In en, this message translates to:
  /// **'Visited'**
  String get goSeen;

  /// No description provided for @goRevert.
  ///
  /// In en, this message translates to:
  /// **'Restore route'**
  String get goRevert;

  /// No description provided for @goLiveId.
  ///
  /// In en, this message translates to:
  /// **'Change destination'**
  String get goLiveId;

  /// No description provided for @goDirections.
  ///
  /// In en, this message translates to:
  /// **'Directions in {map}'**
  String goDirections(String map);

  /// No description provided for @goDomestic.
  ///
  /// In en, this message translates to:
  /// **'KakaoMap'**
  String get goDomestic;

  /// No description provided for @goAbroad.
  ///
  /// In en, this message translates to:
  /// **'Google Maps'**
  String get goAbroad;

  /// No description provided for @goAuto.
  ///
  /// In en, this message translates to:
  /// **'Check appointments in local time.'**
  String get goAuto;

  /// No description provided for @storyTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip timeline'**
  String get storyTitle;

  /// No description provided for @storyMap.
  ///
  /// In en, this message translates to:
  /// **'Map of visited stops'**
  String get storyMap;

  /// No description provided for @storyJourney.
  ///
  /// In en, this message translates to:
  /// **'{days} days · {stops} places · {photos} photos'**
  String storyJourney(int days, int stops, int photos);

  /// No description provided for @storyVisited.
  ///
  /// In en, this message translates to:
  /// **'Visited stops in itinerary order.'**
  String get storyVisited;

  /// No description provided for @storyMissing.
  ///
  /// In en, this message translates to:
  /// **'Showing {n} stops with known locations.'**
  String storyMissing(int n);

  /// No description provided for @storyReplay.
  ///
  /// In en, this message translates to:
  /// **'Plan a new trip from visits'**
  String get storyReplay;

  /// No description provided for @storyShare.
  ///
  /// In en, this message translates to:
  /// **'Share visited stops'**
  String get storyShare;

  /// No description provided for @storyShareHint.
  ///
  /// In en, this message translates to:
  /// **'Share visited stops and map links only. Dates, times, photos, notes and journal stay private.'**
  String get storyShareHint;

  /// No description provided for @storyYear.
  ///
  /// In en, this message translates to:
  /// **'On this day'**
  String get storyYear;

  /// No description provided for @storyUnmapped.
  ///
  /// In en, this message translates to:
  /// **'No locations available. The list of visits is still here.'**
  String get storyUnmapped;

  /// No description provided for @storyDetails.
  ///
  /// In en, this message translates to:
  /// **'Open this day'**
  String get storyDetails;

  /// No description provided for @paceApproximate.
  ///
  /// In en, this message translates to:
  /// **'Estimate · lock to keep'**
  String get paceApproximate;

  /// No description provided for @paceRecalculate.
  ///
  /// In en, this message translates to:
  /// **'Reordering clears estimates for places left to visit. Times you set stay in place.'**
  String get paceRecalculate;

  /// No description provided for @coursePlanSavedReview.
  ///
  /// In en, this message translates to:
  /// **'Review {n} matches from past trips'**
  String coursePlanSavedReview(int n);

  /// No description provided for @coursePlanSavedCheck.
  ///
  /// In en, this message translates to:
  /// **'A name can refer to another branch. Select only the places you want to revisit.'**
  String get coursePlanSavedCheck;

  /// No description provided for @coursePlanSavedAccept.
  ///
  /// In en, this message translates to:
  /// **'Use {n} selected places'**
  String coursePlanSavedAccept(int n);

  /// No description provided for @courseMapLine.
  ///
  /// In en, this message translates to:
  /// **'Check line {n}. Put the place name before its Kakao Map or Google Maps link.'**
  String courseMapLine(int n);

  /// No description provided for @paceFromLast.
  ///
  /// In en, this message translates to:
  /// **'Leave the previous stop by {time}'**
  String paceFromLast(String time);

  /// No description provided for @courseFirstDayOnly.
  ///
  /// In en, this message translates to:
  /// **'Stops go on day one. The other days stay empty.'**
  String get courseFirstDayOnly;

  /// No description provided for @courseSetAside.
  ///
  /// In en, this message translates to:
  /// **'Set list aside'**
  String get courseSetAside;

  /// No description provided for @coursePinPaste.
  ///
  /// In en, this message translates to:
  /// **'Use a map link or coordinates'**
  String get coursePinPaste;

  /// No description provided for @coursePinHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter latitude, longitude or paste a Kakao Map or Google Maps URL containing a place ID. Short links cannot be resolved.'**
  String get coursePinHelp;

  /// No description provided for @coursePinInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the region and use a map URL with a place ID or valid coordinates.'**
  String get coursePinInvalid;

  /// No description provided for @coursePinPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'e.g. 35.1587, 129.1604'**
  String get coursePinPlaceholder;

  /// No description provided for @coursePinConnect.
  ///
  /// In en, this message translates to:
  /// **'Use location'**
  String get coursePinConnect;

  /// No description provided for @goToday.
  ///
  /// In en, this message translates to:
  /// **'Today · Open travel mode'**
  String get goToday;

  /// No description provided for @pacePostpone.
  ///
  /// In en, this message translates to:
  /// **'Move {name} to {day}'**
  String pacePostpone(String name, String day);

  /// No description provided for @paceMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved to {day}.'**
  String paceMoved(String day);

  /// No description provided for @paceMoveInfo.
  ///
  /// In en, this message translates to:
  /// **'Adds the stop to the end of {day} without a time and saves today’s new estimates. Check tomorrow’s travel times separately.'**
  String paceMoveInfo(String day);

  /// No description provided for @paceDirect.
  ///
  /// In en, this message translates to:
  /// **'Travel time for the new leg'**
  String get paceDirect;

  /// No description provided for @paceMoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Move and save times'**
  String get paceMoveConfirm;

  /// No description provided for @paceOtherLate.
  ///
  /// In en, this message translates to:
  /// **'Another stop is late or past midnight. Check the rest of the day first.'**
  String get paceOtherLate;

  /// No description provided for @paceBeforeMove.
  ///
  /// In en, this message translates to:
  /// **'Save the timetable and reopen it to move a stop to the next day.'**
  String get paceBeforeMove;

  /// No description provided for @paceMoveRemaining.
  ///
  /// In en, this message translates to:
  /// **'Enter the remaining travel times to move a stop to the next day.'**
  String get paceMoveRemaining;

  /// No description provided for @paceMoveUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get paceMoveUndo;

  /// No description provided for @coursePlanNoCoords.
  ///
  /// In en, this message translates to:
  /// **'Directions are available. Check each location before comparing routes.'**
  String get coursePlanNoCoords;

  /// No description provided for @coursePlanPinEdit.
  ///
  /// In en, this message translates to:
  /// **'Change location'**
  String get coursePlanPinEdit;

  /// No description provided for @coursePlanInput.
  ///
  /// In en, this message translates to:
  /// **'Restore original location'**
  String get coursePlanInput;

  /// No description provided for @coursePlanHotel.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get coursePlanHotel;

  /// No description provided for @coursePlanWaypoints.
  ///
  /// In en, this message translates to:
  /// **'{n} stops · {distance} straight-line'**
  String coursePlanWaypoints(int n, String distance);

  /// No description provided for @goFind.
  ///
  /// In en, this message translates to:
  /// **'Connect a destination'**
  String get goFind;

  /// No description provided for @goHereToStop.
  ///
  /// In en, this message translates to:
  /// **'Estimate walking time from here'**
  String get goHereToStop;

  /// No description provided for @goNeedsOthers.
  ///
  /// In en, this message translates to:
  /// **'Link the remaining stops to compare routes.'**
  String get goNeedsOthers;

  /// No description provided for @pacePlaceShift.
  ///
  /// In en, this message translates to:
  /// **'The estimated time clears when you move this stop to another day.'**
  String get pacePlaceShift;

  /// No description provided for @paceEstimateLabel.
  ///
  /// In en, this message translates to:
  /// **'Estimated time'**
  String get paceEstimateLabel;

  /// No description provided for @courseResumeList.
  ///
  /// In en, this message translates to:
  /// **'Reopen saved list'**
  String get courseResumeList;

  /// No description provided for @timedWalkHint.
  ///
  /// In en, this message translates to:
  /// **'Uses your times and straight-line walking at 4 km/h. Check the actual route in Maps.'**
  String get timedWalkHint;

  /// No description provided for @timedBlocked.
  ///
  /// In en, this message translates to:
  /// **'Check booking buffers, opening hours and the final arrival time.'**
  String get timedBlocked;

  /// No description provided for @timedReady.
  ///
  /// In en, this message translates to:
  /// **'Estimated to fit · {n} min booking buffer'**
  String timedReady(int n);

  /// No description provided for @timedRelease.
  ///
  /// In en, this message translates to:
  /// **'Keep booking times and compare a different order'**
  String get timedRelease;

  /// No description provided for @timedDetour.
  ///
  /// In en, this message translates to:
  /// **'This order leaves time for your plans.'**
  String get timedDetour;

  /// No description provided for @unverifiedClosedDays.
  ///
  /// In en, this message translates to:
  /// **'Set a trip date to check weekly closures.'**
  String get unverifiedClosedDays;

  /// No description provided for @checkOpeningHours.
  ///
  /// In en, this message translates to:
  /// **'Check opening hours'**
  String get checkOpeningHours;

  /// No description provided for @timedCourse.
  ///
  /// In en, this message translates to:
  /// **'Uses your times and straight-line walking estimates.'**
  String get timedCourse;

  /// No description provided for @timedCourseConflict.
  ///
  /// In en, this message translates to:
  /// **'{days} · Check booking buffers, opening hours or arrival deadlines before using this order.'**
  String timedCourseConflict(String days);

  /// No description provided for @planClear.
  ///
  /// In en, this message translates to:
  /// **'Clear {label}'**
  String planClear(String label);

  /// No description provided for @planBounds.
  ///
  /// In en, this message translates to:
  /// **'Day limits'**
  String get planBounds;

  /// No description provided for @planBoundsHint.
  ///
  /// In en, this message translates to:
  /// **'Set the earliest start and a train, flight or other deadline. The last stop is {place}.'**
  String planBoundsHint(String place);

  /// No description provided for @planEarliest.
  ///
  /// In en, this message translates to:
  /// **'Earliest arrival at the first stop'**
  String get planEarliest;

  /// No description provided for @planEnd.
  ///
  /// In en, this message translates to:
  /// **'Departure or end of day'**
  String get planEnd;

  /// No description provided for @planReserve.
  ///
  /// In en, this message translates to:
  /// **'Arrive this much earlier'**
  String get planReserve;

  /// No description provided for @planReach.
  ///
  /// In en, this message translates to:
  /// **'Reach {place} by {time}'**
  String planReach(String place, String time);

  /// No description provided for @planBoundsInvalid.
  ///
  /// In en, this message translates to:
  /// **'The deadline is before the start. Adjust the times or the lead time.'**
  String get planBoundsInvalid;

  /// No description provided for @planHoursHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter local opening hours and weekly closures. Check the map for exceptions and overnight hours.'**
  String get planHoursHelp;

  /// No description provided for @planViewHours.
  ///
  /// In en, this message translates to:
  /// **'View place on map'**
  String get planViewHours;

  /// No description provided for @planOpen.
  ///
  /// In en, this message translates to:
  /// **'Opens'**
  String get planOpen;

  /// No description provided for @planClose.
  ///
  /// In en, this message translates to:
  /// **'Closes'**
  String get planClose;

  /// No description provided for @planDaysOff.
  ///
  /// In en, this message translates to:
  /// **'Closed on'**
  String get planDaysOff;

  /// No description provided for @planHoursInvalid.
  ///
  /// In en, this message translates to:
  /// **'Closing must be later than opening.'**
  String get planHoursInvalid;

  /// No description provided for @planClearHours.
  ///
  /// In en, this message translates to:
  /// **'Clear hours and closures'**
  String get planClearHours;

  /// No description provided for @planHours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get planHours;

  /// No description provided for @planOff.
  ///
  /// In en, this message translates to:
  /// **'Closed {days}'**
  String planOff(String days);

  /// No description provided for @planClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed on this day.'**
  String get planClosed;

  /// No description provided for @planTooEarly.
  ///
  /// In en, this message translates to:
  /// **'Your booking is before opening.'**
  String get planTooEarly;

  /// No description provided for @planTooLate.
  ///
  /// In en, this message translates to:
  /// **'Your visit would run past closing.'**
  String get planTooLate;

  /// No description provided for @planWait.
  ///
  /// In en, this message translates to:
  /// **'Wait {n} min until opening'**
  String planWait(int n);

  /// No description provided for @planMissed.
  ///
  /// In en, this message translates to:
  /// **'{n} min past the arrival deadline'**
  String planMissed(int n);

  /// No description provided for @paceSettingsPending.
  ///
  /// In en, this message translates to:
  /// **'Travel, stay and opening times will also be saved.'**
  String get paceSettingsPending;

  /// No description provided for @paceSettingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Your planning inputs are saved on this device.'**
  String get paceSettingsSaved;

  /// No description provided for @paceSaveAll.
  ///
  /// In en, this message translates to:
  /// **'Save times and settings'**
  String get paceSaveAll;

  /// No description provided for @paceRemember.
  ///
  /// In en, this message translates to:
  /// **'Saving the schedule keeps your own inputs and travel modes. Map estimates are discarded.'**
  String get paceRemember;

  /// No description provided for @paceKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep settings and clear old estimates'**
  String get paceKeep;

  /// No description provided for @paceApplyConditions.
  ///
  /// In en, this message translates to:
  /// **'Apply settings'**
  String get paceApplyConditions;

  /// No description provided for @delayStart.
  ///
  /// In en, this message translates to:
  /// **'Expected at {place} · {time}'**
  String delayStart(String place, String time);

  /// No description provided for @delayPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview remaining stops'**
  String get delayPreview;

  /// No description provided for @delayTitle.
  ///
  /// In en, this message translates to:
  /// **'Running late'**
  String get delayTitle;

  /// No description provided for @delayBase.
  ///
  /// In en, this message translates to:
  /// **'{place} · From {time}'**
  String delayBase(String place, String time);

  /// No description provided for @delayHelp.
  ///
  /// In en, this message translates to:
  /// **'How late will you reach the first unvisited stop? Recalculate remaining stops using straight-line estimates for unfilled walks.'**
  String get delayHelp;

  /// No description provided for @delayNoTime.
  ///
  /// In en, this message translates to:
  /// **'No scheduled time. This is a suggested start. You can pick your arrival time.'**
  String get delayNoTime;

  /// No description provided for @delayChoose.
  ///
  /// In en, this message translates to:
  /// **'Pick an arrival time'**
  String get delayChoose;

  /// No description provided for @delayNoChange.
  ///
  /// In en, this message translates to:
  /// **'No estimates to change. Bookings are unchanged.'**
  String get delayNoChange;

  /// No description provided for @delayKeep.
  ///
  /// In en, this message translates to:
  /// **'Visited stops and times you set are preserved.'**
  String get delayKeep;

  /// No description provided for @delaySave.
  ///
  /// In en, this message translates to:
  /// **'Save remaining schedule'**
  String get delaySave;

  /// No description provided for @delaySaved.
  ///
  /// In en, this message translates to:
  /// **'Updated remaining stops.'**
  String get delaySaved;

  /// No description provided for @draftFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not verify the draft.'**
  String get draftFailed;

  /// No description provided for @draftContinue.
  ///
  /// In en, this message translates to:
  /// **'Resume a draft ({n})'**
  String draftContinue(int n);

  /// No description provided for @draftUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled trip'**
  String get draftUntitled;

  /// No description provided for @draftSummary.
  ///
  /// In en, this message translates to:
  /// **'{days} days · {n} stops'**
  String draftSummary(int days, int n);

  /// No description provided for @draftRemove.
  ///
  /// In en, this message translates to:
  /// **'Delete draft'**
  String get draftRemove;

  /// No description provided for @draftRemoveCheck.
  ///
  /// In en, this message translates to:
  /// **'Delete this unfinished trip?'**
  String get draftRemoveCheck;

  /// No description provided for @draftRestored.
  ///
  /// In en, this message translates to:
  /// **'Draft restored.'**
  String get draftRestored;

  /// No description provided for @draftSaved.
  ///
  /// In en, this message translates to:
  /// **'Draft saved on device'**
  String get draftSaved;

  /// No description provided for @resetBookingDays.
  ///
  /// In en, this message translates to:
  /// **'A day is empty · Reset booking days'**
  String get resetBookingDays;

  /// No description provided for @bookingAuto.
  ///
  /// In en, this message translates to:
  /// **'Assign day automatically'**
  String get bookingAuto;

  /// No description provided for @bookingFixed.
  ///
  /// In en, this message translates to:
  /// **'Keep booking on {day}'**
  String bookingFixed(String day);

  /// No description provided for @wishTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved ideas'**
  String get wishTitle;

  /// No description provided for @wishExists.
  ///
  /// In en, this message translates to:
  /// **'Already saved.'**
  String get wishExists;

  /// No description provided for @wishSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved for later.'**
  String get wishSaved;

  /// No description provided for @wishNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name this place to save it for later.'**
  String get wishNameRequired;

  /// No description provided for @wishStore.
  ///
  /// In en, this message translates to:
  /// **'Save for later'**
  String get wishStore;

  /// No description provided for @wishRemoveCheck.
  ///
  /// In en, this message translates to:
  /// **'Remove {n} saved ideas?'**
  String wishRemoveCheck(int n);

  /// No description provided for @wishRemoveHint.
  ///
  /// In en, this message translates to:
  /// **'Stops already in your itinerary will stay there.'**
  String get wishRemoveHint;

  /// No description provided for @wishRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from saved ideas'**
  String get wishRemove;

  /// No description provided for @wishConfirm.
  ///
  /// In en, this message translates to:
  /// **'Add {n} places to the trip?'**
  String wishConfirm(int n);

  /// No description provided for @wishKeep.
  ///
  /// In en, this message translates to:
  /// **'Adds each group at the end of the day, before a final stop with an arrival deadline. The candidates stay saved.'**
  String get wishKeep;

  /// No description provided for @wishAlreadyPlanned.
  ///
  /// In en, this message translates to:
  /// **'Already on this day · {places}'**
  String wishAlreadyPlanned(String places);

  /// No description provided for @wishAddPlan.
  ///
  /// In en, this message translates to:
  /// **'Add to itinerary'**
  String get wishAddPlan;

  /// No description provided for @wishReload.
  ///
  /// In en, this message translates to:
  /// **'Reload saved ideas'**
  String get wishReload;

  /// No description provided for @wishHelp.
  ///
  /// In en, this message translates to:
  /// **'Collect places before choosing a day. Select the ones you want to plan.'**
  String get wishHelp;

  /// No description provided for @wishPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'One place per line'**
  String get wishPlaceholder;

  /// No description provided for @wishPaste.
  ///
  /// In en, this message translates to:
  /// **'Import a list'**
  String get wishPaste;

  /// No description provided for @wishNone.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get wishNone;

  /// No description provided for @wishAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get wishAll;

  /// No description provided for @wishEmpty.
  ///
  /// In en, this message translates to:
  /// **'No ideas saved yet.\nYou can also save places from Search.'**
  String get wishEmpty;

  /// No description provided for @wishCount.
  ///
  /// In en, this message translates to:
  /// **'{n} ideas · {count} selected'**
  String wishCount(int n, int count);

  /// No description provided for @wishLinked.
  ///
  /// In en, this message translates to:
  /// **'Map linked'**
  String get wishLinked;

  /// No description provided for @wishName.
  ///
  /// In en, this message translates to:
  /// **'Name only'**
  String get wishName;

  /// No description provided for @wishFrom.
  ///
  /// In en, this message translates to:
  /// **'Add from {day}'**
  String wishFrom(String day);

  /// No description provided for @wishAppend.
  ///
  /// In en, this message translates to:
  /// **'Add {n} selected places'**
  String wishAppend(int n);

  /// No description provided for @wishPlan.
  ///
  /// In en, this message translates to:
  /// **'Link places and plan a route'**
  String get wishPlan;

  /// No description provided for @wishAdded.
  ///
  /// In en, this message translates to:
  /// **'Added saved places to your trip.'**
  String get wishAdded;

  /// No description provided for @shareCompact.
  ///
  /// In en, this message translates to:
  /// **'One stop'**
  String get shareCompact;

  /// No description provided for @shareOnlyDirection.
  ///
  /// In en, this message translates to:
  /// **'One directions link for'**
  String get shareOnlyDirection;

  /// No description provided for @cardAddLink.
  ///
  /// In en, this message translates to:
  /// **'Include one directions link from this page'**
  String get cardAddLink;

  /// No description provided for @cardLinkHint.
  ///
  /// In en, this message translates to:
  /// **'The link travels as separate text. Some apps may omit it.'**
  String get cardLinkHint;

  /// No description provided for @photoLinkPlace.
  ///
  /// In en, this message translates to:
  /// **'Link a place'**
  String get photoLinkPlace;

  /// No description provided for @photoUnlinkPlace.
  ///
  /// In en, this message translates to:
  /// **'Remove link'**
  String get photoUnlinkPlace;

  /// No description provided for @photoPlaceHint.
  ///
  /// In en, this message translates to:
  /// **'Find this photo by place name in your album. This won’t mark the stop as visited.'**
  String get photoPlaceHint;

  /// No description provided for @photoPlaceNamed.
  ///
  /// In en, this message translates to:
  /// **'{name} · Edit'**
  String photoPlaceNamed(String name);

  /// No description provided for @recapFinished.
  ///
  /// In en, this message translates to:
  /// **'Your trip in review'**
  String get recapFinished;

  /// No description provided for @recapProgress.
  ///
  /// In en, this message translates to:
  /// **'Checked in at {done} of {total} stops'**
  String recapProgress(int total, int done);

  /// No description provided for @recapHighlight.
  ///
  /// In en, this message translates to:
  /// **'Day {day} has the most photos'**
  String recapHighlight(int day);

  /// No description provided for @recapKept.
  ///
  /// In en, this message translates to:
  /// **'{photos} photos · {entries} journal days'**
  String recapKept(int photos, int entries);

  /// No description provided for @recapLeft.
  ///
  /// In en, this message translates to:
  /// **'Plan another trip with {n} unchecked stops'**
  String recapLeft(int n);

  /// No description provided for @recapPreview.
  ///
  /// In en, this message translates to:
  /// **'View Day {day} photos'**
  String recapPreview(int day);

  /// No description provided for @timedUnknown.
  ///
  /// In en, this message translates to:
  /// **'Some travel times are unknown. Enter them under Travel and stay times to compare routes.'**
  String get timedUnknown;

  /// No description provided for @timedLimitLocked.
  ///
  /// In en, this message translates to:
  /// **'The last stop is fixed to meet your arrival deadline.'**
  String get timedLimitLocked;

  /// No description provided for @timedStartBy.
  ///
  /// In en, this message translates to:
  /// **'Starting at {time}'**
  String timedStartBy(String time);

  /// No description provided for @timedKeepOrder.
  ///
  /// In en, this message translates to:
  /// **'Keep times and apply order'**
  String get timedKeepOrder;

  /// No description provided for @timedEditOrder.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get timedEditOrder;

  /// No description provided for @timedCourseConfirm.
  ///
  /// In en, this message translates to:
  /// **'Review timing conflicts'**
  String get timedCourseConfirm;

  /// No description provided for @timedCourseHotel.
  ///
  /// In en, this message translates to:
  /// **'The day starts at departure. Lodging hours and stay time apply only on return.'**
  String get timedCourseHotel;

  /// No description provided for @delayFirstLate.
  ///
  /// In en, this message translates to:
  /// **'You’ll be {n} min late for the first booking. The booking stays as entered and later estimates adjust.'**
  String delayFirstLate(int n);

  /// No description provided for @delayEstimate.
  ///
  /// In en, this message translates to:
  /// **'Based on earlier stops and entered or straight-line walking times.'**
  String get delayEstimate;

  /// No description provided for @planDayCopyReset.
  ///
  /// In en, this message translates to:
  /// **'Splitting days or adding lodging resets the original start, deadline and leg settings.'**
  String get planDayCopyReset;

  /// No description provided for @photoSearchMatch.
  ///
  /// In en, this message translates to:
  /// **'View {count} photos at {name}'**
  String photoSearchMatch(String name, int count);

  /// No description provided for @photoSearchGroup.
  ///
  /// In en, this message translates to:
  /// **'View {count} matching photos'**
  String photoSearchGroup(int count);

  /// No description provided for @paceRestoreCheck.
  ///
  /// In en, this message translates to:
  /// **'Restore previous times, travel and stay durations and opening hours? Messages already sent stay as they are.'**
  String get paceRestoreCheck;

  /// No description provided for @paceSavedOnly.
  ///
  /// In en, this message translates to:
  /// **'Planning settings saved'**
  String get paceSavedOnly;

  /// No description provided for @draftUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Unreadable trip draft'**
  String get draftUnreadable;

  /// No description provided for @draftUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The saved content is still on this device.'**
  String get draftUnavailable;

  /// No description provided for @wishUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open {n} saved items. They’re preserved separately. You can still use the rest.'**
  String wishUnreadable(int n);

  /// No description provided for @wishClean.
  ///
  /// In en, this message translates to:
  /// **'Remove unreadable items'**
  String get wishClean;

  /// No description provided for @wishCleanCheck.
  ///
  /// In en, this message translates to:
  /// **'Removing the unreadable entries is permanent. Other saved places and trips are unchanged.'**
  String get wishCleanCheck;

  /// No description provided for @wishCarry.
  ///
  /// In en, this message translates to:
  /// **'When you create the trip, the {n} places you set aside will be saved as candidates.'**
  String wishCarry(int n);

  /// No description provided for @planOffline.
  ///
  /// In en, this message translates to:
  /// **'You can plan without the map'**
  String get planOffline;

  /// No description provided for @retryPlanningMap.
  ///
  /// In en, this message translates to:
  /// **'Retry map'**
  String get retryPlanningMap;

  /// No description provided for @startLocalDay.
  ///
  /// In en, this message translates to:
  /// **'Pick a city or start with your places.'**
  String get startLocalDay;

  /// No description provided for @planOpenDays.
  ///
  /// In en, this message translates to:
  /// **'Moved flexible stops to days when they’re open.'**
  String get planOpenDays;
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
