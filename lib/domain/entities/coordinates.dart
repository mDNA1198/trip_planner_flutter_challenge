/// A point on the globe, in degrees.
///
/// This is separate from the map package's own type, so the domain does not
/// depend on how, or whether, a map is drawn.
class Coordinates {
  /// Throws an [ArgumentError] if the point is not on the globe, so any
  /// instance is safe to draw.
  Coordinates({required this.latitude, required this.longitude}) {
    // Written as "is within", because NaN would pass an "is outside" check.
    if (!(latitude.abs() <= 90)) {
      throw ArgumentError.value(latitude, 'latitude', 'must be -90 to 90');
    }
    if (!(longitude.abs() <= 180)) {
      throw ArgumentError.value(longitude, 'longitude', 'must be -180 to 180');
    }
  }

  final double latitude;
  final double longitude;

  @override
  bool operator ==(Object other) =>
      other is Coordinates &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() => 'Coordinates($latitude, $longitude)';
}
