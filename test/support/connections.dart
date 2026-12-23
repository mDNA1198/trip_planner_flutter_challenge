import 'package:trip_planner_flutter_challenge/domain/entities/connection.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/coordinates.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/price.dart';

/// Builds a connection for tests where only the cities and price matter.
Connection connection(String from, String to, num price) {
  return Connection(
    from: from,
    to: to,
    fromCoordinates: Coordinates(latitude: 0, longitude: 0),
    toCoordinates: Coordinates(latitude: 0, longitude: 0),
    price: Price.fromAmount(price),
  );
}
