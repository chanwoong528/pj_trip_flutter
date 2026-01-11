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
  String get planYourTrip => 'Plan your trip with us';

  @override
  String get createTrip => 'Create Trip';

  @override
  String get noTrips => 'No trips planned yet';

  @override
  String get searchLocation => 'Search Location';

  @override
  String get tripName => 'Trip Name';

  @override
  String get duration => 'Duration (days)';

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
  String get enterInfo => 'Please enter travel name and duration.';

  @override
  String get successCreate => 'Travel plan created successfully!';
}
