import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/price.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/trip_route.dart';

import '../../support/connections.dart';

void main() {
  group('TripRoute', () {
    test('starts at the first leg, ends at the last and totals every leg', () {
      final route = TripRoute([
        connection('A', 'B', 10.5),
        connection('B', 'C', 20),
        connection('C', 'D', 0.25),
      ]);

      expect(route.from, 'A');
      expect(route.to, 'D');
      expect(route.totalPrice, Price.fromAmount(30.75));
    });

    test('is described leg by leg, in travel order', () {
      final route = TripRoute([
        connection('A', 'B', 10),
        connection('B', 'C', 0.5),
      ]);

      expect(
        '$route',
        'TripRoute(Connection(A -> B, Price(1000 cents)), '
            'Connection(B -> C, Price(50 cents)))',
      );
    });

    test('cannot be empty', () {
      expect(() => TripRoute([]), throwsArgumentError);
    });

    test('cannot have a gap between legs', () {
      expect(
        () => TripRoute([connection('A', 'B', 1), connection('C', 'D', 1)]),
        throwsArgumentError,
      );
    });

    test('is not affected by later changes to the source list', () {
      final legs = [connection('A', 'B', 1)];
      final route = TripRoute(legs);

      legs.clear();

      expect(route.legs, hasLength(1));
      expect(() => route.legs.clear(), throwsUnsupportedError);
    });
  });
}
