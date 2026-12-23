import '../entities/trip_route.dart';

/// Finds the cheapest way to travel between two cities.
abstract interface class RouteFinder {
  /// Returns the route with the lowest total price, or null if [to] cannot be
  /// reached from [from]. At equal prices the route with fewer legs wins.
  ///
  /// Throws an [ArgumentError] if both cities are the same. That is a mistake
  /// in the request, and null would wrongly report it as "no route".
  TripRoute? findCheapest({required String from, required String to});
}
