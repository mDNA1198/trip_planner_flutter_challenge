import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/connection.dart';
import 'package:trip_planner_flutter_challenge/domain/services/dijkstra_route_finder.dart';

import '../../support/connections.dart';
import '../../support/exhaustive_search.dart';

const _graphCount = 1500;

void main() {
  test('matches an exhaustive search on random graphs', () {
    var noRoute = 0;
    var beatsDirect = 0;
    var tiedOnPrice = 0;

    for (var seed = 0; seed < _graphCount; seed++) {
      final (cities, connections) = _randomGraph(Random(seed));
      final finder = DijkstraRouteFinder(connections);

      for (final from in cities) {
        for (final to in cities.where((city) => city != from)) {
          final expected = exhaustiveSearch(connections, from: from, to: to);
          final actual = finder.findCheapest(from: from, to: to);
          // Enough to reproduce a failure on its own.
          final reason = 'seed $seed, $from to $to, $connections';

          // Several routes can tie on both price and legs, and any of them is
          // correct, so the legs themselves are not compared.
          expect(actual?.totalPrice, expected?.totalPrice, reason: reason);
          expect(actual?.legs.length, expected?.legs.length, reason: reason);

          if (actual == null) {
            noRoute++;
            continue;
          }
          expect((actual.from, actual.to), (from, to), reason: reason);
          expect(connections, containsAll(actual.legs), reason: reason);

          final direct = connections.where((c) => c.from == from && c.to == to);
          if (direct.isNotEmpty && actual.legs.length > 1) beatsDirect++;
          if (actual.legs.length == 1 &&
              _hasTiedDetour(connections, from, to, actual.legs.single)) {
            tiedOnPrice++;
          }
        }
      }
    }

    // Guards against graphs that are too simple to reveal a wrong algorithm.
    expect(noRoute, greaterThan(100));
    expect(beatsDirect, greaterThan(100));
    expect(tiedOnPrice, greaterThan(100));
  });
}

/// Whether a longer route costs exactly as much as the [direct] flight.
bool _hasTiedDetour(
  List<Connection> connections,
  String from,
  String to,
  Connection direct,
) {
  final detours = connections
      .where((c) => !(c.from == from && c.to == to))
      .toList();
  final detour = exhaustiveSearch(detours, from: from, to: to);
  return detour?.totalPrice == direct.price;
}

/// Two to six cities with anything from no connections to a dense network.
///
/// Connections are drawn independently, so repeated pairs, cycles, one-way
/// pairs, disconnected cities and flights to the same city all occur.
(List<String>, List<Connection>) _randomGraph(Random random) {
  final cities = List.generate(2 + random.nextInt(5), (i) => 'City $i');
  String anyCity() => cities[random.nextInt(cities.length)];

  // Small ranges make ties common, large ones make them rare. Prices are
  // quarters, which covers free flights and decimals.
  final priceRange = random.nextBool() ? 8 : 2000;

  final connections = [
    for (var i = random.nextInt(cities.length * cities.length); i > 0; i--)
      connection(anyCity(), anyCity(), random.nextInt(priceRange) / 4),
  ];
  return (cities, connections);
}
