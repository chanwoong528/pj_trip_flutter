class GeoBounds {
  const GeoBounds({
    required this.lowLatitude,
    required this.lowLongitude,
    required this.highLatitude,
    required this.highLongitude,
  });

  final double lowLatitude;
  final double lowLongitude;
  final double highLatitude;
  final double highLongitude;

  Map<String, dynamic> toJson() => {
    'lowLatitude': lowLatitude,
    'lowLongitude': lowLongitude,
    'highLatitude': highLatitude,
    'highLongitude': highLongitude,
  };

  static GeoBounds? fromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    return GeoBounds(
      lowLatitude: (json['lowLatitude'] as num).toDouble(),
      lowLongitude: (json['lowLongitude'] as num).toDouble(),
      highLatitude: (json['highLatitude'] as num).toDouble(),
      highLongitude: (json['highLongitude'] as num).toDouble(),
    );
  }
}
