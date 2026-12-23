import '../../domain/entities/city.dart';
import '../../domain/entities/trip_route.dart';
import '../../domain/repositories/trip_data_failure.dart';
import '../../domain/services/flight_network.dart';

/// Everything the trip planner screen can show.
///
/// The classes are sealed, so the compiler checks that the screen handles
/// every case.
sealed class TripPlannerState {
  const TripPlannerState();
}

/// Connections are being loaded.
final class TripPlannerLoading extends TripPlannerState {
  const TripPlannerLoading();
}

/// The API answered correctly, but has no connections.
final class TripPlannerEmpty extends TripPlannerState {
  const TripPlannerEmpty();
}

/// Connections could not be loaded, so there is nothing to search.
final class TripPlannerError extends TripPlannerState {
  const TripPlannerError(this.failure);

  final TripDataFailure failure;
}

/// Connections are available, so the user can search.
sealed class TripPlannerLoaded extends TripPlannerState {
  const TripPlannerLoaded(this.data);

  final TripData data;
}

/// Waiting for the user to choose cities and search.
final class TripPlannerReady extends TripPlannerLoaded {
  const TripPlannerReady(super.data);
}

/// The search found a route.
final class TripPlannerResult extends TripPlannerLoaded {
  const TripPlannerResult(super.data, this.route);

  final TripRoute route;
}

/// The search worked, but no series of connections leads to the destination.
final class TripPlannerNoRoute extends TripPlannerLoaded {
  const TripPlannerNoRoute(super.data, {required this.from, required this.to});

  final String from;
  final String to;
}

/// What the search form and the carousel show, whatever the search outcome.
class TripData {
  const TripData({
    required this.network,
    required this.skippedCount,
    required this.destinations,
    this.departure,
    this.destination,
  });

  /// The loaded connections, which the search runs on.
  final FlightNetwork network;

  /// Number of connections left out because they were invalid.
  final int skippedCount;

  final DestinationsState destinations;

  /// The chosen cities, or null while nothing valid is chosen.
  final String? departure;
  final String? destination;

  /// Names of all searchable cities, sorted.
  List<String> get cities => network.cities;

  /// The [destinations] to offer: a trip cannot end where it starts, so the
  /// departure is left out.
  DestinationsState get offeredDestinations => switch (destinations) {
    DestinationsLoaded(:final cities) => DestinationsLoaded([
      for (final city in cities)
        if (city.name != departure) city,
    ]),
    final other => other,
  };

  bool get hasSameCity => departure != null && departure == destination;

  bool get canSearch =>
      departure != null && destination != null && !hasSameCity;

  /// Only for two complete choices: half-typed text is not part of this data, so
  /// it could not move to the other field.
  bool get canSwap => canSearch;

  TripData withDeparture(String? city) => _copy(departure: () => city);

  TripData withDestination(String? city) => _copy(destination: () => city);

  TripData withDestinations(DestinationsState destinations) =>
      _copy(destinations: destinations);

  // The cities are passed as functions, so that "set to null" and "leave as it
  // is" can be told apart.
  TripData _copy({
    DestinationsState? destinations,
    String? Function()? departure,
    String? Function()? destination,
  }) {
    return TripData(
      network: network,
      skippedCount: skippedCount,
      destinations: destinations ?? this.destinations,
      departure: departure == null ? this.departure : departure(),
      destination: destination == null ? this.destination : destination(),
    );
  }
}

/// State of the carousel. It is separate from [TripPlannerState] because a
/// failure here must not get in the way of searching.
sealed class DestinationsState {
  const DestinationsState();
}

final class DestinationsLoading extends DestinationsState {
  const DestinationsLoading();
}

final class DestinationsError extends DestinationsState {
  const DestinationsError();
}

/// Can be empty, if the API's cities do not match its connections.
final class DestinationsLoaded extends DestinationsState {
  const DestinationsLoaded(this.cities);

  final List<City> cities;
}
