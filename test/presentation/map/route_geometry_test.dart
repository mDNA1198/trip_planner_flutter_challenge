import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/trip_route.dart';
import 'package:trip_planner_flutter_challenge/presentation/map/route_geometry.dart';

import '../../support/connections.dart';

void main() {
  test('gives every leg a line between its own coordinates', () {
    final route = TripRoute([
      connection('Alpha', 'Beta', 1, fromAt: (10, 20), toAt: (30, 40)),
      // The API could place the same city slightly differently in each leg.
      connection('Beta', 'Gamma', 1, fromAt: (31, 41), toAt: (-50, -60)),
    ]);

    expect(RouteGeometry.of(route).lines, const [
      [LatLng(10, 20), LatLng(30, 40)],
      [LatLng(31, 41), LatLng(-50, -60)],
    ]);
  });

  test('gives every city one stop, in travel order', () {
    final route = TripRoute([
      connection('Alpha', 'Beta', 1, fromAt: (10, 20), toAt: (30, 40)),
      connection('Beta', 'Gamma', 1, fromAt: (30, 40), toAt: (-50, -60)),
    ]);

    expect(RouteGeometry.of(route).stops, const [
      (city: 'Alpha', position: LatLng(10, 20)),
      (city: 'Beta', position: LatLng(30, 40)),
      (city: 'Gamma', position: LatLng(-50, -60)),
    ]);
  });

  test('a direct flight has two stops and one line', () {
    final geometry = RouteGeometry.of(
      TripRoute([connection('Alpha', 'Beta', 1, fromAt: (1, 2), toAt: (3, 4))]),
    );

    expect(geometry.stops, hasLength(2));
    expect(geometry.lines, hasLength(1));
  });
}
