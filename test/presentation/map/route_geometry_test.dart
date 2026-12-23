import 'dart:math';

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

  group('arrows', () {
    ({LatLng position, double angle})? arrowOf(
      (double, double) from,
      (double, double) to,
    ) => RouteGeometry.of(
      TripRoute([connection('Alpha', 'Beta', 1, fromAt: from, toAt: to)]),
    ).arrows.single;

    test('point the way a leg is flown, clockwise from north', () {
      expect(arrowOf((0, 0), (20, 0))!.angle, closeTo(0, 1e-9));
      expect(arrowOf((0, 0), (0, 20))!.angle, closeTo(pi / 2, 1e-9));
      expect(arrowOf((0, 0), (-20, 0))!.angle.abs(), closeTo(pi, 1e-9));
      expect(arrowOf((0, 0), (0, -20))!.angle, closeTo(-pi / 2, 1e-9));
    });

    test('are in the middle of the line as it is drawn', () {
      expect(arrowOf((0, 10), (0, 30))!.position.longitude, closeTo(20, 1e-9));

      // The map stretches high latitudes, so the middle of the drawn line is
      // further north than the average latitude.
      final position = arrowOf((0, 0), (80, 0))!.position;
      expect(position.latitude, closeTo(57.05, 0.01));
    });

    test('take the short way across the 180° meridian', () {
      final arrow = arrowOf((0, -118), (0, 140))!;
      expect(arrow.angle, closeTo(-pi / 2, 1e-9));
      expect(arrow.position.longitude, closeTo(-169, 1e-9));
    });

    test('are left out where a leg goes nowhere', () {
      expect(arrowOf((5, 5), (5, 5)), isNull);
    });
  });

  group('unwrapLongitudes', () {
    test('keeps longitudes that do not cross the 180° meridian', () {
      expect(unwrapLongitudes([0, 140, 151]), [0, 140, 151]);
      expect(unwrapLongitudes([]), isEmpty);
    });

    test('continues past 180° in either direction', () {
      expect(unwrapLongitudes([-120, 140]), [-120, -220]);
      expect(unwrapLongitudes([140, -120]), [140, 240]);
    });

    test('keeps later stops on the same side of the crossing', () {
      expect(unwrapLongitudes([-74, -118, 140, 151, 18]), [
        -74,
        -118,
        -220,
        -209,
        -342,
      ]);
    });

    test('returns when the meridian is crossed back', () {
      expect(unwrapLongitudes([170, -170, 170]), [170, 190, 170]);
    });

    test('can go around the world more than once', () {
      expect(unwrapLongitudes([0, 120, -120, 0, 120, -120]), [
        0,
        120,
        240,
        360,
        480,
        600,
      ]);
    });

    test('never takes the long way, and never moves a place', () {
      final random = Random(5);
      for (var run = 0; run < 200; run++) {
        final given = List.generate(8, (_) => random.nextDouble() * 360 - 180);
        final unwrapped = unwrapLongitudes(given);
        for (var i = 0; i < given.length; i++) {
          final turns = (unwrapped[i] - given[i]) / 360;
          expect(turns, closeTo(turns.round(), 1e-9));
          if (i > 0) {
            final step = (unwrapped[i] - unwrapped[i - 1]).abs();
            expect(step, lessThanOrEqualTo(180 + 1e-9));
          }
        }
      }
    });
  });

  test('longitudeBounds gives the westernmost and easternmost', () {
    expect(longitudeBounds([-74, -118, -220, -209]), (west: -220, east: -74));
    expect(longitudeBounds([5]), (west: 5, east: 5));
  });

  group('a route across the 180° meridian', () {
    test('has lines that take the short way and meet at the stops', () {
      final geometry = RouteGeometry.of(
        TripRoute([
          connection('Alpha', 'Beta', 1, fromAt: (40, -74), toAt: (34, -118)),
          connection('Beta', 'Gamma', 1, fromAt: (34, -118), toAt: (35, 140)),
        ]),
      );

      expect(geometry.lines, const [
        [LatLng(40, -74), LatLng(34, -118)],
        [LatLng(34, -118), LatLng(35, -220)],
      ]);
      expect(geometry.stops.last.position, const LatLng(35, -220));
    });

    test('is centred within the world the camera can show', () {
      final geometry = RouteGeometry.of(
        TripRoute([
          for (var i = 0; i < 9; i++)
            connection(
              'City $i',
              'City ${i + 1}',
              1,
              fromAt: (0, _wrap(i * 120)),
              toAt: (0, _wrap((i + 1) * 120)),
            ),
        ]),
      );

      final (:west, :east) = longitudeBounds([
        for (final point in geometry.points) point.longitude,
      ]);
      expect(east - west, 9 * 120);
      expect((west + east) / 2, inInclusiveRange(-180, 180));
    });
  });
}

double _wrap(int longitude) => (longitude + 180) % 360 - 180;
