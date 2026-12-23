import 'package:collection/collection.dart';

import '../entities/connection.dart';
import '../entities/price.dart';
import '../entities/trip_route.dart';
import 'route_finder.dart';

/// Finds routes with Dijkstra's algorithm, where cities are nodes and
/// connections are directed edges weighted by price.
///
/// The algorithm is only correct without negative weights, which [Price]
/// guarantees. A search takes O(E log E) time for E connections.
class DijkstraRouteFinder implements RouteFinder {
  /// Indexes [connections] once, so repeated searches can share the work.
  DijkstraRouteFinder(Iterable<Connection> connections)
    : _departures = groupBy(connections, (connection) => connection.from);

  final Map<String, List<Connection>> _departures;

  @override
  TripRoute? findCheapest({required String from, required String to}) {
    if (from == to) {
      throw ArgumentError.value(to, 'to', 'must differ from the departure');
    }

    final start = _Arrival.start(from);
    final best = {from: start};
    final queue = HeapPriorityQueue<_Arrival>()..add(start);

    while (queue.isNotEmpty) {
      final current = queue.removeFirst();

      // The queue cannot update an entry in place, so an improved city is
      // queued again and its older entry is ignored here.
      if (!identical(current, best[current.city])) continue;

      // Everything still queued costs at least as much, so this is final.
      if (current.city == to) return _routeTo(to, best);

      for (final connection in _departures[current.city] ?? <Connection>[]) {
        final next = _Arrival.after(current, connection);
        final known = best[next.city];
        if (known == null || next.compareTo(known) < 0) {
          best[next.city] = next;
          queue.add(next);
        }
      }
    }
    return null;
  }

  /// Follows the connections backwards from [destination] to the start.
  TripRoute _routeTo(String destination, Map<String, _Arrival> best) {
    final legs = <Connection>[];
    var connection = best[destination]!.connection;
    while (connection != null) {
      legs.add(connection);
      connection = best[connection.from]!.connection;
    }
    return TripRoute(legs.reversed.toList());
  }
}

/// One way of reaching a city, ordered by price and then by number of legs.
class _Arrival implements Comparable<_Arrival> {
  _Arrival.start(this.city)
    : connection = null,
      totalPrice = Price.zero,
      legCount = 0;

  _Arrival.after(_Arrival previous, Connection this.connection)
    : city = connection.to,
      totalPrice = previous.totalPrice + connection.price,
      legCount = previous.legCount + 1;

  final String city;

  /// The connection that led here, or null at the start of the trip.
  final Connection? connection;

  final Price totalPrice;
  final int legCount;

  @override
  int compareTo(_Arrival other) {
    final byPrice = totalPrice.compareTo(other.totalPrice);
    return byPrice != 0 ? byPrice : legCount.compareTo(other.legCount);
  }
}
