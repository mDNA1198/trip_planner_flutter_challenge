import 'package:trip_planner_flutter_challenge/domain/entities/connection.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/coordinates.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/price.dart';

/// Builds a connection. Tests that draw nothing can leave out the positions,
/// given as (latitude, longitude).
Connection connection(
  String from,
  String to,
  num price, {
  (double, double) fromAt = (0, 0),
  (double, double) toAt = (0, 0),
}) {
  return Connection(
    from: from,
    to: to,
    fromCoordinates: Coordinates(latitude: fromAt.$1, longitude: fromAt.$2),
    toCoordinates: Coordinates(latitude: toAt.$1, longitude: toAt.$2),
    price: Price.fromAmount(price),
  );
}
