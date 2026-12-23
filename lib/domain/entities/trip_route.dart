import 'connection.dart';
import 'price.dart';

/// An ordered journey of one or more connected legs.
///
/// "No route" is represented by the absence of a [TripRoute], never by an empty
/// one, so code that holds a route can always read its start and end.
class TripRoute {
  /// Throws an [ArgumentError] if [legs] is empty, or if a leg does not start
  /// where the previous one ended.
  TripRoute(List<Connection> legs) : legs = List.unmodifiable(legs) {
    if (legs.isEmpty) {
      throw ArgumentError.value(legs, 'legs', 'must not be empty');
    }
    for (var i = 1; i < legs.length; i++) {
      if (legs[i].from != legs[i - 1].to) {
        throw ArgumentError.value(legs, 'legs', 'must connect end to end');
      }
    }
  }

  final List<Connection> legs;

  String get from => legs.first.from;
  String get to => legs.last.to;

  /// Derived from the legs, so the total can never disagree with what is shown.
  Price get totalPrice =>
      legs.fold(Price.zero, (total, leg) => total + leg.price);

  @override
  String toString() => 'TripRoute(${legs.join(', ')})';
}
