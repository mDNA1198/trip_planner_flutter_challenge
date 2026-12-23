import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trip_planner_flutter_challenge/data/api/api_client.dart';
import 'package:trip_planner_flutter_challenge/data/repositories/api_trip_repository.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/connection.dart';
import 'package:trip_planner_flutter_challenge/domain/repositories/loaded_records.dart';
import 'package:trip_planner_flutter_challenge/domain/services/dijkstra_route_finder.dart';

/// Thousands of connections, written by `tool/generate_large_dataset.dart`.
void main() {
  late LoadedRecords<Connection> loaded;
  late Set<String> cities;

  setUpAll(() async {
    final bytes = File('test/fixtures/large_dataset.json').readAsBytesSync();
    final repository = ApiTripRepository(
      ApiClient(
        httpClient: MockClient((_) async => http.Response.bytes(bytes, 200)),
        baseUrl: Uri.parse('http://api.test'),
      ),
    );
    loaded = await repository.fetchConnections();
    cities = {
      for (final connection in loaded.records) ...[
        connection.from,
        connection.to,
      ],
    };
  });

  test('is read completely', () {
    expect(loaded.records, hasLength(2500));
    expect(loaded.skippedCount, 0);
    expect(cities, hasLength(179));
  });

  test('gives the same prices and leg counts as a simpler search', () {
    final finder = DijkstraRouteFinder(loaded.records);
    var noRoute = 0;
    var changes = 0;

    // Every tenth departure, to every destination.
    final departures = [
      for (final (index, city) in cities.indexed)
        if (index % 10 == 0) city,
      'Ushuaia',
    ];
    for (final from in departures) {
      final expected = _cheapestFrom(from, loaded.records);
      for (final to in cities.where((city) => city != from)) {
        final route = finder.findCheapest(from: from, to: to);
        final actual = route == null
            ? null
            : (route.totalPrice.cents, route.legs.length);
        expect(actual, expected[to], reason: '$from to $to');
        if (route == null) noRoute++;
        if (route != null && route.legs.length > 1) changes++;
      }
    }

    // Otherwise the comparison would not have covered these cases.
    expect(noRoute, greaterThan(100));
    expect(changes, greaterThan(1000));
  });
}

/// Price in cents and number of legs of the best route to every city that can
/// be reached. Repeats all connections until nothing improves (Bellman-Ford),
/// which is slower than the app's search but needs no queue.
Map<String, (int, int)> _cheapestFrom(
  String start,
  List<Connection> connections,
) {
  final best = {start: (0, 0)};
  var improved = true;
  while (improved) {
    improved = false;
    for (final Connection(:from, :to, :price) in connections) {
      final (cents, legs) = best[from] ?? (-1, -1);
      if (legs < 0) continue;
      final next = (cents + price.cents, legs + 1);
      final known = best[to];
      if (known == null ||
          next.$1 < known.$1 ||
          (next.$1 == known.$1 && next.$2 < known.$2)) {
        best[to] = next;
        improved = true;
      }
    }
  }
  return best;
}
