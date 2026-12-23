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

    test('sorts city names without regard to case', () async {
      cubit.load();
      repository.answerConnections([connection('Zeta', 'eta', 1)]);
      await pumpEventQueue();

      expect(data().cities, ['eta', 'Zeta']);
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

    test('reports invalid data when every connection was skipped', () async {
      cubit.load();
      repository.answerConnections([], skippedCount: 2);
      await pumpEventQueue();

      expect(
        cubit.state,
        isA<TripPlannerError>().having(
          (state) => state.failure,
          'failure',
          isA<InvalidDataFailure>(),
        ),
      );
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

    test('list a repeated city once', () async {
      await loadConnections();
      repository.answerCities(['Beta', 'Beta']);
      await pumpEventQueue();

      expect(names(), ['Beta']);
    });

    test('fail without affecting the search', () async {
      await loadConnections();
      repository.cityRequests.last.completeError(
        const ServerFailure(500, 'broken'),
      );
      await pumpEventQueue();

      expect(data().destinations, isA<DestinationsError>());
      cubit
        ..selectDeparture('Alpha')
        ..selectDestination('Beta')
        ..search();
      expect(cubit.state, isA<TripPlannerResult>());
    });

    test('fail when every city record was invalid', () async {
      await loadConnections();
      repository.answerCities([], skippedCount: 2);
      await pumpEventQueue();

      expect(data().destinations, isA<DestinationsError>());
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

  test('ignores a selection or search before connections are loaded', () {
    cubit
      ..selectDeparture('Alpha')
      ..selectDestination('Beta')
      ..search();

    expect(cubit.state, isA<TripPlannerLoading>());
  });
}
