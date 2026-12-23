import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trip_planner_flutter_challenge/data/api/api_client.dart';
import 'package:trip_planner_flutter_challenge/data/repositories/api_trip_repository.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/connection.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/trip_route.dart';
import 'package:trip_planner_flutter_challenge/domain/repositories/loaded_records.dart';
import 'package:trip_planner_flutter_challenge/domain/services/dijkstra_route_finder.dart';

/// From the API's response to a route, with cities and cases that the supplied
/// dataset does not have.
void main() {
  late LoadedRecords<Connection> loaded;

  setUpAll(() async {
    final bytes = File('test/fixtures/second_dataset.json').readAsBytesSync();
    final repository = ApiTripRepository(
      ApiClient(
        httpClient: MockClient((_) async => http.Response.bytes(bytes, 200)),
        baseUrl: Uri.parse('http://api.test'),
      ),
    );
    loaded = await repository.fetchConnections();
  });

  TripRoute? route(String from, String to) =>
      DijkstraRouteFinder(loaded.records).findCheapest(from: from, to: to);

  Iterable<String> stops(TripRoute route) => [
    route.from,
    for (final leg in route.legs) leg.to,
  ];

  test('leaves out the connection with a negative price', () {
    expect(loaded.records, hasLength(10));
    expect(loaded.skippedCount, 1);
  });

  test('prefers a cheaper detour with decimal prices', () {
    final cheapest = route('Berlin', 'Athens')!;
    expect(stops(cheapest), ['Berlin', 'Vienna', 'Athens']);
    expect(cheapest.totalPrice.cents, 11049);
  });

  test('prefers the direct flight when a detour costs the same', () {
    final cheapest = route('Vienna', 'Nairobi')!;
    expect(cheapest.legs, hasLength(1));
    expect(cheapest.totalPrice.cents, 30000);
  });

  test('continues across the 180° meridian', () {
    final cheapest = route('Berlin', 'Honolulu')!;
    expect(stops(cheapest), [
      'Berlin',
      'Vienna',
      'Nairobi',
      'Auckland',
      'Honolulu',
    ]);
    expect(cheapest.totalPrice.cents, 128024);
  });

  test('finds no route to a city without arrivals', () {
    expect(route('Berlin', 'Reykjavík'), isNull);
    expect(route('Reykjavík', 'Berlin'), isNotNull);
  });
}
