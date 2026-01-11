import 'package:pj_trip/db/model/model_place.dart';
import 'package:pj_trip/db/model/model_trip.dart';

class ModelTravel {
  final int id;
  final String travelName;
  final String placeName;
  final num lat;
  final num lng;
  final bool isSponsored;
  final String? sponsorName;
  final String? description;
  final Bounds? bounds;
  List<ModelTrip> trips;

  ModelTravel({
    required this.id,
    required this.travelName,
    required this.placeName,
    required this.lat,
    required this.lng,
    this.isSponsored = false,
    this.sponsorName,
    this.description,
    this.bounds,
    this.trips = const [],
  });
  void setTrips(List<ModelTrip> trips) {
    this.trips = trips;
  }

  bool isLocationKorea() {
    return lat > 33 && lat < 38.5 && lng > 124 && lng < 132;
  }
}
