import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trip_planner_flutter_challenge/presentation/trip_planner/trip_planner_cubit.dart';

import '../../support/connections.dart';
import '../../support/fake_trip_repository.dart';
import '../../support/trip_planner_harness.dart';

void main() {
  late FakeTripRepository repository;
  late TripPlannerCubit cubit;

  Future<void> pumpLoaded(WidgetTester tester) async {
    repository = FakeTripRepository();
    cubit = await pumpTripPlanner(tester, repository);
    repository.answerConnections([
      connection('Alpha', 'Beta', 20),
      connection('Beta', 'Gamma', 10),
    ]);
    await tester.pump();
    await tester.pump();
  }

  /// Searches and shows the first frame of the outcome.
  Future<void> search(WidgetTester tester, String from, String to) async {
    cubit
      ..selectDeparture(from)
      ..selectDestination(to)
      ..search();
    await tester.pump();
    await tester.pump();
  }

  /// How visible [finder] is, taking every fade around it into account.
  double opacityOf(WidgetTester tester, Finder finder) => tester
      .widgetList<Opacity>(
        find.ancestor(of: finder, matching: find.byType(Opacity)),
      )
      .fold(1, (total, widget) => total * widget.opacity);

  final result = find.text('Cheapest route');
  final noRoute = find.textContaining('No route from');

  testWidgets('a result fades in', (tester) async {
    await pumpLoaded(tester);
    await search(tester, 'Alpha', 'Beta');
    expect(opacityOf(tester, result), lessThan(0.5));

    await tester.pump(const Duration(milliseconds: 500));
    expect(opacityOf(tester, result), 1);
  });

  testWidgets('an outdated result is removed at once', (tester) async {
    await pumpLoaded(tester);
    await search(tester, 'Alpha', 'Beta');
    await tester.pump(const Duration(milliseconds: 500));

    await search(tester, 'Gamma', 'Alpha');

    expect(result, findsNothing);
    expect(opacityOf(tester, noRoute), lessThan(0.5));
  });

  testWidgets('does not fade again when only the carousel changes', (
    tester,
  ) async {
    await pumpLoaded(tester);
    await search(tester, 'Alpha', 'Beta');
    await tester.pump(const Duration(milliseconds: 500));

    repository.answerCities(['Beta']);
    await tester.pump();
    await tester.pump();

    expect(opacityOf(tester, result), 1);
  });

  testWidgets('results appear at once when motion is reduced', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpLoaded(tester);

    await search(tester, 'Alpha', 'Beta');
    expect(opacityOf(tester, result), 1);

    await search(tester, 'Gamma', 'Alpha');
    expect(opacityOf(tester, noRoute), 1);
  });
}
