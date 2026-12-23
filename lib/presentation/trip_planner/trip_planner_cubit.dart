import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/connection.dart';
import '../../domain/repositories/loaded_records.dart';
import '../../domain/repositories/trip_data_failure.dart';
import '../../domain/repositories/trip_repository.dart';
import '../../domain/services/route_finder.dart';
import 'trip_planner_state.dart';

/// How a refresh ended, so the screen can say what is still out of date.
enum RefreshOutcome { updated, destinationsFailed, failed }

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

    final result = await _fetchDestinations();
    if (isClosed || load != _destinationsLoad) return;
    _showDestinations(result);
  }

  /// Loads everything again while the current data stays in use. The chosen
  /// cities are kept, and a search that was done is repeated with the new data.
  Future<RefreshOutcome> refresh() async {
    final (connectionsUpdated, destinationsUpdated) = await (
      _refreshConnections(),
      _refreshDestinations(),
    ).wait;
    if (!connectionsUpdated) return RefreshOutcome.failed;
    return destinationsUpdated
        ? RefreshOutcome.updated
        : RefreshOutcome.destinationsFailed;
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
      emit(_searched(data));
    }
  }

  TripPlannerLoaded _searched(TripData data) {
    final from = data.departure!;
    final to = data.destination!;
    final route = _routeFinder.findCheapest(from: from, to: to);
    return route == null
        ? TripPlannerNoRoute(data, from: from, to: to)
        : TripPlannerResult(data, route);
  }

  Future<void> _loadConnections() async {
    final load = ++_connectionsLoad;

    TripPlannerState result;
    try {
      final loaded = await _fetchConnections();
      if (isClosed || load != _connectionsLoad) return;
      result = _stateFor(loaded);
    } on TripDataFailure catch (failure) {
      if (isClosed || load != _connectionsLoad) return;
      result = TripPlannerError(failure);
    }
    emit(result);
  }

  /// Returns false if it failed. An outdated answer is not a failure: a newer
  /// load has taken over.
  Future<bool> _refreshConnections() async {
    final load = ++_connectionsLoad;
    try {
      final loaded = await _fetchConnections();
      if (isClosed || load != _connectionsLoad) return true;
      // Read before the state changes, but after the wait: the user can choose
      // other cities in the meantime.
      final previous = state;
      final next = _stateFor(loaded);
      emit(
        previous is TripPlannerLoaded && next is TripPlannerReady
            ? _withSearchOf(previous, next.data)
            : next,
      );
      return true;
    } on TripDataFailure {
      return isClosed || load != _connectionsLoad;
    }
  }

  /// Returns false if it failed, see [_refreshConnections].
  Future<bool> _refreshDestinations() async {
    final load = ++_destinationsLoad;
    final result = await _fetchDestinations();
    if (isClosed || load != _destinationsLoad) return true;

    final failed = result is DestinationsError;
    // Pictures from before are better than none.
    if (!failed || _allDestinations is! DestinationsLoaded) {
      _showDestinations(result);
    }
    return !failed;
  }

  Future<LoadedRecords<Connection>> _fetchConnections() async {
    final loaded = await _repository.fetchConnections();
    if (loaded.records.isEmpty && loaded.skippedCount > 0) {
      // "No flights" would hide that the API did send some, all unusable.
      throw InvalidDataFailure(
        'All ${loaded.skippedCount} connections were invalid',
      );
    }
    return loaded;
  }

  Future<DestinationsState> _fetchDestinations() async {
    try {
      final cities = await _repository.fetchCities();
      final onlyInvalid = cities.records.isEmpty && cities.skippedCount > 0;
      return onlyInvalid
          ? const DestinationsError()
          : DestinationsLoaded(cities.records);
    } on TripDataFailure {
      return const DestinationsError();
    }
  }

  TripPlannerState _stateFor(LoadedRecords<Connection> loaded) {
    final connections = loaded.records;
    if (connections.isEmpty) return const TripPlannerEmpty();

    _routeFinder = _createRouteFinder(connections);
    _reachable = {for (final connection in connections) connection.to};
    return TripPlannerReady(
      TripData(
        cities: _cityNames(connections),
        skippedCount: loaded.skippedCount,
        destinations: _reachableOnly(_allDestinations),
      ),
    );
  }

  /// Carries the search of [previous] over to newly loaded [data].
  TripPlannerLoaded _withSearchOf(TripPlannerLoaded previous, TripData data) {
    String? ifKnown(String? city) => data.cities.contains(city) ? city : null;
    final kept = data
        .withDeparture(ifKnown(previous.data.departure))
        .withDestination(ifKnown(previous.data.destination));
    final wasSearched = previous is! TripPlannerReady;
    return wasSearched && kept.canSearch
        ? _searched(kept)
        : TripPlannerReady(kept);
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
