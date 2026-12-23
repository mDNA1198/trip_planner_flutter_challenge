import 'package:trip_planner_flutter_challenge/domain/entities/connection.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/trip_route.dart';

/// Finds the best route by trying every one that visits no city twice.
///
/// Far too slow for the app, but simple enough to trust as a reference. Routes
/// that revisit a city can be ignored: prices are never negative, so cutting
/// out the loop gives a route with fewer legs that costs no more.
TripRoute? exhaustiveSearch(
  List<Connection> connections, {
  required String from,
  required String to,
}) {
  TripRoute? best;

  void explore(String city, List<Connection> legs, Set<String> visited) {
    if (city == to) {
      final route = TripRoute(legs);
      if (best == null || _isBetter(route, best!)) best = route;
      return;
    }
    for (final connection in connections) {
      if (connection.from != city || visited.contains(connection.to)) continue;
      explore(
        connection.to,
        [...legs, connection],
        {...visited, connection.to},
      );
    }
  }

  explore(from, [], {from});
  return best;
}

bool _isBetter(TripRoute a, TripRoute b) {
  final byPrice = a.totalPrice.compareTo(b.totalPrice);
  return byPrice < 0 || (byPrice == 0 && a.legs.length < b.legs.length);
}
