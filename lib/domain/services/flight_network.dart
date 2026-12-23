import '../entities/city.dart';
import '../entities/connection.dart';
import '../entities/trip_route.dart';
import 'route_finder.dart';

/// Everything one set of connections can answer: which cities there are, which
/// of them can be flown to, and the cheapest route between two of them.
///
/// The answers are kept together so that they always describe the same data,
/// also after new connections have been loaded.
class FlightNetwork {
  /// [createRouteFinder] is a function because a route finder is built for one
  /// set of connections.
  FlightNetwork(
    List<Connection> connections, {
    required RouteFinder Function(List<Connection> connections)
    createRouteFinder,
  }) : cities = List.unmodifiable(_sortedNames(connections)),
       _reachable = {for (final connection in connections) connection.to},
       _routeFinder = createRouteFinder(connections);

  /// Names of all cities, sorted without regard to case.
  final List<String> cities;

  /// Names of the cities that at least one connection flies to.
  final Set<String> _reachable;

  final RouteFinder _routeFinder;

  /// The [candidates] that can be flown to, each once and in the same order.
  List<City> destinationsAmong(Iterable<City> candidates) {
    // Names identify cities, so a repeated name would be the same city twice.
    final seen = <String>{};
    return [
      for (final city in candidates)
        if (_reachable.contains(city.name) && seen.add(city.name)) city,
    ];
  }

  /// See [RouteFinder.findCheapest].
  TripRoute? findCheapest({required String from, required String to}) =>
      _routeFinder.findCheapest(from: from, to: to);

  static List<String> _sortedNames(List<Connection> connections) {
    final names = {
      for (final connection in connections) ...[connection.from, connection.to],
    };
    return names.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }
}
