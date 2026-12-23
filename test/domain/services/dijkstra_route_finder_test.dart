import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/connection.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/price.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/trip_route.dart';
import 'package:trip_planner_flutter_challenge/domain/services/dijkstra_route_finder.dart';

import '../../support/connections.dart';

void main() {
  TripRoute? find(List<Connection> connections, String from, String to) =>
      DijkstraRouteFinder(connections).findCheapest(from: from, to: to);

  group('DijkstraRouteFinder finds', () {
    test('a direct flight', () {
      final direct = connection('A', 'B', 100);

      expect(find([direct], 'A', 'B')?.legs, [direct]);
    });

    test('a multi-leg route, with its legs in travel order', () {
      final ab = connection('A', 'B', 10);
      final bc = connection('B', 'C', 20.5);
      final cd = connection('C', 'D', 30);

      final route = find([cd, ab, bc], 'A', 'D');

      expect(route?.legs, [ab, bc, cd]);
      expect(route?.totalPrice, Price.fromAmount(60.5));
    });

    test('a multi-leg route that is cheaper than the direct flight', () {
      final ab = connection('A', 'B', 40);
      final bc = connection('B', 'C', 50);

      final route = find([connection('A', 'C', 100), ab, bc], 'A', 'C');

      expect(route?.legs, [ab, bc]);
    });

    test('a direct flight that is cheaper than a multi-leg route', () {
      final direct = connection('A', 'C', 80);

      final route = find(
        [connection('A', 'B', 40), connection('B', 'C', 50), direct],
        'A',
        'C',
      );

      expect(route?.legs, [direct]);
    });

    test('a cheaper way to a city it has already seen', () {
      // B is first seen at 50, then improved to 20 through C.
      final ac = connection('A', 'C', 10);
      final cb = connection('C', 'B', 10);
      final bd = connection('B', 'D', 100);

      final route = find([connection('A', 'B', 50), ac, cb, bd], 'A', 'D');

      expect(route?.legs, [ac, cb, bd]);
    });

    test('the cheapest of several connections for the same pair', () {
      final cheapest = connection('A', 'B', 50);

      final route = find(
        [connection('A', 'B', 70), cheapest, connection('A', 'B', 60)],
        'A',
        'B',
      );

      expect(route?.legs, [cheapest]);
    });

    test('a route through free flights', () {
      final ab = connection('A', 'B', 0);
      final bc = connection('B', 'C', 0);

      final route = find([ab, bc], 'A', 'C');

      expect(route?.legs, [ab, bc]);
      expect(route?.totalPrice, Price.zero);
    });
  });

  group('DijkstraRouteFinder prefers fewer legs at the same price', () {
    // Both orders are tried, so the result cannot depend on input order.
    final direct = connection('A', 'C', 100);
    final twoLegs = [connection('A', 'B', 50), connection('B', 'C', 50)];

    test('when the direct flight is listed first', () {
      expect(find([direct, ...twoLegs], 'A', 'C')?.legs, [direct]);
    });

    test('when the direct flight is listed last', () {
      expect(find([...twoLegs, direct], 'A', 'C')?.legs, [direct]);
    });

    test('when the tie is on the way to the destination', () {
      final onward = connection('C', 'D', 10);

      expect(find([...twoLegs, direct, onward], 'A', 'D')?.legs, [
        direct,
        onward,
      ]);
    });

    test('when the longer route is found first', () {
      // B and C are cheap to reach, so the search gets to E through them
      // before it looks at D.
      final ad = connection('A', 'D', 5);
      final de = connection('D', 'E', 5);

      final route = find(
        [
          connection('A', 'B', 1),
          connection('B', 'C', 1),
          connection('C', 'E', 8),
          ad,
          de,
        ],
        'A',
        'E',
      );

      expect(route?.legs, [ad, de]);
    });

    test('when the extra leg is free', () {
      final flight = connection('A', 'C', 10);

      final route = find(
        [connection('A', 'B', 0), connection('B', 'C', 10), flight],
        'A',
        'C',
      );

      expect(route?.legs, [flight]);
    });
  });

  group('DijkstraRouteFinder is not trapped by', () {
    test('cycles, including free ones', () {
      final ab = connection('A', 'B', 0);
      final bc = connection('B', 'C', 5);

      final route = find(
        [connection('B', 'A', 0), connection('B', 'B', 0), ab, bc],
        'A',
        'C',
      );

      expect(route?.legs, [ab, bc]);
    });

    test('cycles that never reach the destination', () {
      final route = find(
        [
          connection('A', 'B', 1),
          connection('B', 'A', 1),
          connection('C', 'D', 1),
        ],
        'A',
        'D',
      );

      expect(route, isNull);
    });
  });

  group('DijkstraRouteFinder returns no route', () {
    test('against the direction of a connection', () {
      expect(find([connection('A', 'B', 1)], 'B', 'A'), isNull);
    });

    test('between disconnected cities', () {
      final connections = [connection('A', 'B', 1), connection('C', 'D', 1)];

      expect(find(connections, 'A', 'D'), isNull);
    });

    test('without connections', () {
      expect(find([], 'A', 'B'), isNull);
    });
  });

  test('DijkstraRouteFinder rejects a trip that ends where it starts', () {
    // Not null: that would be reported to the user as "no route".
    expect(
      () => find([connection('A', 'B', 1)], 'A', 'A'),
      throwsArgumentError,
    );
  });

  test('DijkstraRouteFinder answers repeated searches independently', () {
    final ab = connection('A', 'B', 1);
    final bc = connection('B', 'C', 1);
    final finder = DijkstraRouteFinder([ab, bc]);

    expect(finder.findCheapest(from: 'A', to: 'C')?.legs, [ab, bc]);
    expect(finder.findCheapest(from: 'B', to: 'C')?.legs, [bc]);
    expect(finder.findCheapest(from: 'A', to: 'C')?.legs, [ab, bc]);
  });
}
