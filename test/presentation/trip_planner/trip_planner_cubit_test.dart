import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/domain/repositories/trip_data_failure.dart';
import 'package:trip_planner_flutter_challenge/domain/services/dijkstra_route_finder.dart';
import 'package:trip_planner_flutter_challenge/presentation/trip_planner/trip_planner_cubit.dart';
import 'package:trip_planner_flutter_challenge/presentation/trip_planner/trip_planner_state.dart';

import '../../support/connections.dart';
import '../../support/fake_trip_repository.dart';

void main() {
  late FakeTripRepository repository;
  late TripPlannerCubit cubit;

  setUp(() {
    repository = FakeTripRepository();
    cubit = TripPlannerCubit(
      repository: repository,
      createRouteFinder: DijkstraRouteFinder.new,
    );
  });
  tearDown(() => cubit.close());

  // Alpha has no incoming connection and Delta has no outgoing one.
  final connections = [
    connection('Beta', 'Gamma', 10),
    connection('Alpha', 'Beta', 20.5),
    connection('Alpha', 'Gamma', 40),
    connection('Gamma', 'Delta', 5),
    connection('Gamma', 'Beta', 1),
  ];

  TripData data() => (cubit.state as TripPlannerLoaded).data;

  Future<void> loadConnections({int skippedCount = 0}) async {
    cubit.load();
    repository.answerConnections(connections, skippedCount: skippedCount);
    await pumpEventQueue();
  }

  group('loading connections', () {
    test('starts with loading and requests both lists', () {
      expect(cubit.state, isA<TripPlannerLoading>());

      cubit.load();

      expect(cubit.state, isA<TripPlannerLoading>());
      expect(repository.connectionRequests, hasLength(1));
      expect(repository.cityRequests, hasLength(1));
    });

    test('is ready before the cities request is answered', () async {
      await loadConnections();

      expect(cubit.state, isA<TripPlannerReady>());
      expect(data().destinations, isA<DestinationsLoading>());
    });

    test('offers every departure and destination once, sorted', () async {
      await loadConnections();

      expect(data().cities, ['Alpha', 'Beta', 'Delta', 'Gamma']);
    });

    test('keeps the number of skipped connections', () async {
      await loadConnections(skippedCount: 3);

      expect(data().skippedCount, 3);
    });

    test('is empty when there are no connections at all', () async {
      cubit.load();
      repository.answerConnections([]);
      await pumpEventQueue();

      expect(cubit.state, isA<TripPlannerEmpty>());
    });

    test('reports the failure, even if the cities did load', () async {
      const failure = TimeoutFailure('slow');
      cubit.load();
      repository.answerCities(['Beta']);
      repository.connectionRequests.last.completeError(failure);
      await pumpEventQueue();

      expect(
        cubit.state,
        isA<TripPlannerError>().having((s) => s.failure, 'failure', failure),
      );
    });

    test('loads again after a failure', () async {
      cubit.load();
      repository.connectionRequests.last.completeError(
        const UnreachableFailure('down'),
      );
      await pumpEventQueue();

      cubit.load();
      expect(cubit.state, isA<TripPlannerLoading>());

      repository.answerConnections(connections);
      await pumpEventQueue();
      expect(cubit.state, isA<TripPlannerReady>());
    });

    test('ignores the answers of a load that was started over', () async {
      cubit.load();
      final oldConnections = repository.connectionRequests.last;
      final oldCities = repository.cityRequests.last;
      await loadConnections();
      repository.answerCities(['Beta']);

      oldConnections.completeError(const UnreachableFailure('late'));
      oldCities.completeError(const UnreachableFailure('late'));
      await pumpEventQueue();

      expect(cubit.state, isA<TripPlannerReady>());
      expect(data().destinations, isA<DestinationsLoaded>());
    });

    test('ignores answers that arrive after the screen is closed', () async {
      cubit.load();
      await cubit.close();

      repository.answerConnections(connections);
      repository.answerCities(['Beta']);
      await pumpEventQueue();

      expect(cubit.state, isA<TripPlannerLoading>());
    });
  });

  group('destinations', () {
    List<String> names() => [
      for (final city in (data().destinations as DestinationsLoaded).cities)
        city.name,
    ];

    test('are the cities with an incoming connection', () async {
      await loadConnections();
      repository.answerCities(['Alpha', 'Beta', 'Delta', 'Unknown']);
      await pumpEventQueue();

      expect(names(), ['Beta', 'Delta']);
    });

    test('are shown when the cities arrive first', () async {
      cubit.load();
      repository.answerCities(['Beta']);
      await pumpEventQueue();
      expect(cubit.state, isA<TripPlannerLoading>());

      repository.answerConnections(connections);
      await pumpEventQueue();

      expect(names(), ['Beta']);
    });

    test('fail without affecting the search', () async {
      await loadConnections();
      repository.cityRequests.last.completeError(const ServerFailure('broken'));
      await pumpEventQueue();

      expect(data().destinations, isA<DestinationsError>());
      cubit
        ..selectDeparture('Alpha')
        ..selectDestination('Beta')
        ..search();
      expect(cubit.state, isA<TripPlannerResult>());
    });

    test('can be retried without loading connections again', () async {
      await loadConnections();
      repository.cityRequests.last.completeError(const TimeoutFailure('slow'));
      await pumpEventQueue();

      cubit.loadDestinations();
      expect(data().destinations, isA<DestinationsLoading>());
      repository.answerCities(['Beta']);
      await pumpEventQueue();

      expect(names(), ['Beta']);
      expect(repository.connectionRequests, hasLength(1));
    });

    test('keep the result when they arrive after a search', () async {
      await loadConnections();
      cubit
        ..selectDeparture('Alpha')
        ..selectDestination('Beta')
        ..search();
      repository.answerCities(['Beta']);
      await pumpEventQueue();

      expect(cubit.state, isA<TripPlannerResult>());
      expect(names(), ['Beta']);
    });

    test('keep "no route" when they arrive after a search', () async {
      await loadConnections();
      cubit
        ..selectDeparture('Delta')
        ..selectDestination('Alpha')
        ..search();
      repository.answerCities(['Beta']);
      await pumpEventQueue();

      expect(
        cubit.state,
        isA<TripPlannerNoRoute>()
            .having((s) => s.from, 'from', 'Delta')
            .having((s) => s.to, 'to', 'Alpha'),
      );
      expect(names(), ['Beta']);
    });
  });

  group('selection and search', () {
    setUp(loadConnections);

    test('needs two cities', () {
      expect(data().canSearch, isFalse);
      cubit.selectDeparture('Alpha');
      expect(data().canSearch, isFalse);
      cubit.selectDestination('Gamma');
      expect(data().canSearch, isTrue);

      expect(cubit.state, isA<TripPlannerReady>());
    });

    test('blocks a search between the same city', () {
      cubit
        ..selectDeparture('Alpha')
        ..selectDestination('Alpha');

      expect(data().hasSameCity, isTrue);
      expect(data().canSearch, isFalse);
      cubit.search();
      expect(cubit.state, isA<TripPlannerReady>());
    });

    test('does not call two missing cities the same', () {
      expect(data().hasSameCity, isFalse);
    });

    test('finds the cheapest route when asked', () {
      cubit
        ..selectDeparture('Alpha')
        ..selectDestination('Gamma')
        ..search();

      final route = (cubit.state as TripPlannerResult).route;
      expect(route.legs.map((leg) => leg.to), ['Beta', 'Gamma']);
      expect(route.totalPrice.cents, 3050);
    });

    test('names both cities when there is no route', () {
      cubit
        ..selectDeparture('Delta')
        ..selectDestination('Alpha')
        ..search();

      final state = cubit.state as TripPlannerNoRoute;
      expect((state.from, state.to), ('Delta', 'Alpha'));
    });

    test('removes an outdated result when the selection changes', () {
      cubit
        ..selectDeparture('Alpha')
        ..selectDestination('Gamma')
        ..search()
        ..selectDestination('Beta');

      expect(cubit.state, isA<TripPlannerReady>());
      expect(data().departure, 'Alpha');
      expect(data().destination, 'Beta');
    });

    test('keeps the result when the same city is chosen again', () {
      cubit
        ..selectDeparture('Alpha')
        ..selectDestination('Gamma')
        ..search()
        ..selectDestination('Gamma');

      expect(cubit.state, isA<TripPlannerResult>());
    });

    test('can clear a city', () {
      cubit
        ..selectDeparture('Alpha')
        ..selectDeparture(null);

      expect(data().departure, isNull);
    });
  });

  group('refresh', () {
    late List<TripPlannerState> states;

    List<String> destinations() => [
      for (final city in (data().destinations as DestinationsLoaded).cities)
        city.name,
    ];

    void searchFor(String from, String to) => cubit
      ..selectDeparture(from)
      ..selectDestination(to)
      ..search();

    setUp(() async {
      await loadConnections(skippedCount: 1);
      repository.answerCities(['Beta', 'Gamma']);
      await pumpEventQueue();
      states = [];
      final subscription = cubit.stream.listen(states.add);
      addTearDown(subscription.cancel);
    });

    test('requests both lists and never goes back to loading', () async {
      final outcome = cubit.refresh();
      expect(repository.connectionRequests, hasLength(2));
      expect(repository.cityRequests, hasLength(2));

      repository
        ..answerConnections([connection('Alpha', 'Beta', 1)])
        ..answerCities(['Beta']);

      expect(await outcome, RefreshOutcome.updated);
      expect(states, everyElement(isA<TripPlannerLoaded>()));
      expect(
        [for (final state in states.cast<TripPlannerLoaded>()) state.data],
        everyElement(
          isA<TripData>().having(
            (data) => data.destinations,
            'destinations',
            isA<DestinationsLoaded>(),
          ),
        ),
      );
      expect(data().cities, ['Alpha', 'Beta']);
      expect(data().skippedCount, 0);
      expect(destinations(), ['Beta']);
    });

    test('keeps the chosen cities without searching', () async {
      cubit.selectDeparture('Alpha');

      final outcome = cubit.refresh();
      repository
        ..answerConnections(connections)
        ..answerCities(['Beta']);
      await outcome;

      expect(cubit.state, isA<TripPlannerReady>());
      expect(data().departure, 'Alpha');
    });

    test('searches again with the new prices', () async {
      searchFor('Alpha', 'Gamma');

      final outcome = cubit.refresh();
      repository
        ..answerConnections([
          connection('Alpha', 'Beta', 90),
          connection('Alpha', 'Gamma', 35),
        ])
        ..answerCities(['Beta']);
      await outcome;

      final route = (cubit.state as TripPlannerResult).route;
      expect(route.totalPrice.cents, 3500);
      expect(route.legs, hasLength(1));
    });

    test('can turn a missing route into a result', () async {
      searchFor('Delta', 'Alpha');
      expect(cubit.state, isA<TripPlannerNoRoute>());

      final outcome = cubit.refresh();
      repository
        ..answerConnections([connection('Delta', 'Alpha', 7)])
        ..answerCities(['Alpha']);
      await outcome;

      expect(cubit.state, isA<TripPlannerResult>());
    });

    test('forgets a chosen city that no longer exists', () async {
      searchFor('Alpha', 'Gamma');

      final outcome = cubit.refresh();
      repository
        ..answerConnections([connection('Alpha', 'Beta', 1)])
        ..answerCities(['Beta']);
      await outcome;

      expect(cubit.state, isA<TripPlannerReady>());
      expect(data().departure, 'Alpha');
      expect(data().destination, isNull);
    });

    test('uses what was chosen while it was running', () async {
      searchFor('Alpha', 'Gamma');

      final outcome = cubit.refresh();
      cubit.selectDestination('Beta');
      repository
        ..answerConnections(connections)
        ..answerCities(['Beta']);
      await outcome;

      expect(cubit.state, isA<TripPlannerReady>());
      expect(data().destination, 'Beta');
    });

    test('leaves everything in place when it fails', () async {
      searchFor('Alpha', 'Gamma');
      final before = cubit.state as TripPlannerResult;

      final outcome = cubit.refresh();
      repository.connectionRequests.last.completeError(
        const UnreachableFailure('down'),
      );
      repository.cityRequests.last.completeError(
        const UnreachableFailure('down'),
      );

      expect(await outcome, RefreshOutcome.failed);
      expect((cubit.state as TripPlannerResult).route, same(before.route));
      expect(data().cities, before.data.cities);
      expect(data().skippedCount, 1);
      expect(destinations(), ['Beta', 'Gamma']);
    });

    test('fails when only the connections fail', () async {
      searchFor('Alpha', 'Gamma');

      final outcome = cubit.refresh();
      repository
        ..connectionRequests.last.completeError(const InvalidDataFailure('x'))
        ..answerCities(['Beta']);

      expect(await outcome, RefreshOutcome.failed);
      expect(cubit.state, isA<TripPlannerResult>());
    });

    test('shows that there are no flights any more', () async {
      final outcome = cubit.refresh();
      repository
        ..answerConnections([])
        ..answerCities([]);

      expect(await outcome, RefreshOutcome.updated);
      expect(cubit.state, isA<TripPlannerEmpty>());
    });

    test('updates the flights when only the cities fail', () async {
      final outcome = cubit.refresh();
      repository
        ..answerConnections([connection('Alpha', 'Beta', 1)])
        ..cityRequests.last.completeError(const TimeoutFailure('slow'));

      expect(await outcome, RefreshOutcome.destinationsFailed);
      expect(data().cities, ['Alpha', 'Beta']);
      // The earlier cities, limited to those that can still be reached.
      expect(destinations(), ['Beta']);
    });

    test('can bring back a carousel that failed before', () async {
      cubit.loadDestinations();
      repository.cityRequests.last.completeError(const TimeoutFailure('slow'));
      await pumpEventQueue();
      expect(data().destinations, isA<DestinationsError>());

      final outcome = cubit.refresh();
      repository
        ..answerConnections(connections)
        ..answerCities(['Beta']);
      await outcome;

      expect(destinations(), ['Beta']);
    });

    test('does not leave the carousel loading when it fails', () async {
      cubit.loadDestinations();
      expect(data().destinations, isA<DestinationsLoading>());

      final outcome = cubit.refresh();
      repository.answerConnections(connections);
      repository.cityRequests.last.completeError(const TimeoutFailure('slow'));
      await outcome;

      expect(data().destinations, isA<DestinationsError>());
    });

    test('ignores answers that arrive after the screen is closed', () async {
      final outcome = cubit.refresh();
      await cubit.close();
      repository
        ..answerConnections([])
        ..answerCities([]);

      await outcome;
      expect(cubit.state, isA<TripPlannerReady>());
    });
  });

  test('ignores a selection or search before connections are loaded', () {
    cubit
      ..selectDeparture('Alpha')
      ..selectDestination('Beta')
      ..search();

    expect(cubit.state, isA<TripPlannerLoading>());
  });

  group('swapping the cities', () {
    test('exchanges them and removes the result, without searching', () async {
      await loadConnections();
      cubit
        ..selectDeparture('Alpha')
        ..selectDestination('Gamma')
        ..search();
      expect(cubit.state, isA<TripPlannerResult>());

      cubit.swapCities();

      expect(cubit.state, isA<TripPlannerReady>());
      expect(data().departure, 'Gamma');
      expect(data().destination, 'Alpha');
    });

    test('does nothing until two different cities are chosen', () async {
      cubit.swapCities();
      expect(cubit.state, isA<TripPlannerLoading>());

      await loadConnections();
      cubit
        ..selectDeparture('Alpha')
        ..swapCities();
      expect(data().departure, 'Alpha');
      expect(data().destination, isNull);
    });
  });
}
