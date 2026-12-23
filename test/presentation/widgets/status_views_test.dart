import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trip_planner_flutter_challenge/domain/repositories/trip_data_failure.dart';

import '../../support/connections.dart';
import '../../support/fake_trip_repository.dart';
import '../../support/trip_planner_harness.dart';

void main() {
  late FakeTripRepository repository;
  setUp(() => repository = FakeTripRepository());

  testWidgets('shows progress while connections load', (tester) async {
    await pumpTripPlanner(tester, repository);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Loading flights'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('says that there are no flights', (tester) async {
    await pumpTripPlanner(tester, repository);
    repository.answerConnections([]);
    await tester.pumpAndSettle();

    expect(find.text('No flights available'), findsOneWidget);

    await tester.tap(find.text('Check again'));
    await tester.pump();
    expect(repository.connectionRequests, hasLength(2));
  });

  for (final (failure, title) in [
    (const UnreachableFailure('x'), 'Can’t reach the flight service'),
    (const TimeoutFailure('x'), 'The flight service is taking too long'),
    (const ServerFailure(503, 'x'), 'The flight service has a problem'),
    (const InvalidDataFailure('x'), 'The flight data is invalid'),
  ]) {
    testWidgets('explains ${failure.runtimeType} and retries', (tester) async {
      await pumpTripPlanner(tester, repository);
      repository.connectionRequests.last.completeError(failure);
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      repository.answerConnections([connection('Alpha', 'Beta', 1)]);
      await tester.pump();
      await tester.pump();
      expect(cityField('From'), findsOneWidget);
    });
  }
}
