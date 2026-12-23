import 'coordinates.dart';
import 'price.dart';

/// A direct flight in one direction. A connection from A to B says nothing
/// about flying from B to A.
class Connection {
  const Connection({
    required this.from,
    required this.to,
    required this.fromCoordinates,
    required this.toCoordinates,
    required this.price,
  });

  /// City names identify cities, because the API provides no IDs.
  final String from;
  final String to;

  /// Kept per connection, as the API sends them, so each leg can be drawn on
  /// the map without looking its cities up elsewhere.
  final Coordinates fromCoordinates;
  final Coordinates toCoordinates;

  final Price price;

  @override
  String toString() => 'Connection($from -> $to, $price)';
}
