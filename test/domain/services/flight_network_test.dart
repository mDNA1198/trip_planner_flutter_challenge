import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/city.dart';
import 'package:trip_planner_flutter_challenge/domain/services/dijkstra_route_finder.dart';
import 'package:trip_planner_flutter_challenge/domain/services/flight_network.dart';

import '../../support/connections.dart';

void main() {
  // Alpha has no incoming connection and Delta has no outgoing one.
  final network = FlightNetwork([
    connection('Beta', 'Gamma', 10),
    connection('Alpha', 'Beta', 20.5),
    connection('Alpha', 'Gamma', 40),
    connection('Gamma', 'Delta', 5),
  ], createRouteFinder: DijkstraRouteFinder.new);

  group('FlightNetwork', () {
    test('lists every departure and destination once, sorted', () {
      expect(network.cities, ['Alpha', 'Beta', 'Delta', 'Gamma']);
    });

    test('sorts city names without regard to case', () {
      final network = FlightNetwork([
        connection('Zeta', 'eta', 1),
      ], createRouteFinder: DijkstraRouteFinder.new);

      expect(network.cities, ['eta', 'Zeta']);
    });

    test('has a list of cities that cannot be changed', () {
      expect(network.cities.clear, throwsUnsupportedError);
    });

    test('keeps only destinations with an incoming connection', () {
      const beta = City(name: 'Beta');
      const delta = City(name: 'Delta');

      expect(
        network.destinationsAmong(const [
          City(name: 'Alpha'),
          delta,
          City(name: 'Unknown'),
          beta,
        ]),
        [delta, beta],
      );
    });

    test('keeps a repeated destination once', () {
      const beta = City(name: 'Beta');

      expect(network.destinationsAmong(const [beta, beta]), [beta]);
    });

    test('finds the cheapest route over its connections', () {
      final route = network.findCheapest(from: 'Alpha', to: 'Gamma')!;

      expect(route.legs.map((leg) => leg.to), ['Beta', 'Gamma']);
      expect(network.findCheapest(from: 'Delta', to: 'Alpha'), isNull);
    });
  });
}
