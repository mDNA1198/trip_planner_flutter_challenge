import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/connection.dart';
import '../../domain/repositories/trip_data_failure.dart';
import '../../domain/repositories/trip_repository.dart';
import '../../domain/services/route_finder.dart';
import 'trip_planner_state.dart';

/// Loads the travel data, holds the chosen cities and runs the search.
class TripPlannerCubit extends Cubit<TripPlannerState> {
  /// [createRouteFinder] is a function because a route finder is built for one
  /// dataset, which is only known once the connections have been loaded.
  TripPlannerCubit({
    required this._repository,
    required this._createRouteFinder,
  }) : super(const TripPlannerLoading());

  final TripRepository _repository;
  final RouteFinder Function(List<Connection> connections) _createRouteFinder;

  late RouteFinder _routeFinder;

  /// Names of the cities that at least one connection flies to.
  Set<String> _reachable = const {};

  /// The carousel as answered by the API, before unreachable cities are left
  /// out. It is kept because it can arrive before the connections do.
  DestinationsState _allDestinations = const DestinationsLoading();

  // Each load gets a number, so an answer to an older one can be recognised
  // and ignored.
  int _connectionsLoad = 0;
  int _destinationsLoad = 0;

  /// Loads everything from the start. Also used to retry.
  Future<void> load() async {
    emit(const TripPlannerLoading());
    await Future.wait([_loadConnections(), loadDestinations()]);
  }

  /// Loads only the carousel, so retrying it does not disturb the search.
  Future<void> loadDestinations() async {
    final load = ++_destinationsLoad;
    _showDestinations(const DestinationsLoading());

    DestinationsState result;
    try {
      final cities = await _repository.fetchCities();
      final onlyInvalid = cities.records.isEmpty && cities.skippedCount > 0;
      result = onlyInvalid
          ? const DestinationsError()
          : DestinationsLoaded(cities.records);
    } on TripDataFailure {
      result = const DestinationsError();
    }
    if (isClosed || load != _destinationsLoad) return;
    _showDestinations(result);
  }

  /// Chooses the departure, or clears it if [city] is null.
  void selectDeparture(String? city) {
    if (state case TripPlannerLoaded(:final data) when data.departure != city) {
      emit(TripPlannerReady(data.withDeparture(city)));
    }
  }

  /// Chooses the destination, or clears it if [city] is null.
  void selectDestination(String? city) {
    if (state case TripPlannerLoaded(:final data)
        when data.destination != city) {
      emit(TripPlannerReady(data.withDestination(city)));
    }
  }

  /// Finds the cheapest route between the chosen cities.
  void search() {
    if (state case TripPlannerLoaded(:final data) when data.canSearch) {
      final from = data.departure!;
      final to = data.destination!;
      final route = _routeFinder.findCheapest(from: from, to: to);
      emit(
        route == null
            ? TripPlannerNoRoute(data, from: from, to: to)
            : TripPlannerResult(data, route),
      );
    }
  }

  Future<void> _loadConnections() async {
    final load = ++_connectionsLoad;

    TripPlannerState result;
    try {
      final loaded = await _repository.fetchConnections();
      if (isClosed || load != _connectionsLoad) return;
      result = _stateFor(loaded.records, loaded.skippedCount);
    } on TripDataFailure catch (failure) {
      if (isClosed || load != _connectionsLoad) return;
      result = TripPlannerError(failure);
    }
    emit(result);
  }

  TripPlannerState _stateFor(List<Connection> connections, int skippedCount) {
    if (connections.isEmpty) {
      // "No flights" would hide that the API did send some, all unusable.
      return skippedCount == 0
          ? const TripPlannerEmpty()
          : TripPlannerError(
              InvalidDataFailure('All $skippedCount connections were invalid'),
            );
    }

    _routeFinder = _createRouteFinder(connections);
    _reachable = {for (final connection in connections) connection.to};
    return TripPlannerReady(
      TripData(
        cities: _cityNames(connections),
        skippedCount: skippedCount,
        destinations: _reachableOnly(_allDestinations),
      ),
    );
  }

  List<String> _cityNames(List<Connection> connections) {
    final names = {
      for (final connection in connections) ...[connection.from, connection.to],
    };
    return names.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  void _showDestinations(DestinationsState destinations) {
    _allDestinations = destinations;
    final current = state;
    if (current is! TripPlannerLoaded) return;

    final data = current.data.withDestinations(_reachableOnly(destinations));
    emit(switch (current) {
      TripPlannerReady() => TripPlannerReady(data),
      TripPlannerResult(:final route) => TripPlannerResult(data, route),
      TripPlannerNoRoute(:final from, :final to) => TripPlannerNoRoute(
        data,
        from: from,
        to: to,
      ),
    });
  }

  DestinationsState _reachableOnly(DestinationsState destinations) {
    if (destinations is! DestinationsLoaded) return destinations;
    // Names identify cities, so a repeated name would be the same card twice.
    final seen = <String>{};
    return DestinationsLoaded([
      for (final city in destinations.cities)
        if (_reachable.contains(city.name) && seen.add(city.name)) city,
    ]);
  }
}
