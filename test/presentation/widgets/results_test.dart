import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/connections.dart';
import '../../support/fake_trip_repository.dart';
import '../../support/trip_planner_harness.dart';

void main() {
  Future<void> pumpLoaded(WidgetTester tester, {int skippedCount = 0}) async {
    final repository = FakeTripRepository();
    await pumpTripPlanner(tester, repository);
    repository
      ..answerConnections([
        connection('Alpha', 'Beta', 20.5),
        connection('Beta', 'Gamma', 10),
        connection('Alpha', 'Gamma', 40),
      ], skippedCount: skippedCount)
      ..answerCities([]);
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester, String from, String to) async {
    await enterCity(tester, 'From', from);
    await enterCity(tester, 'To', to);
    await tapSearch(tester);
  }

  testWidgets('shows ordered legs with prices and the total', (tester) async {
    await pumpLoaded(tester);
    await search(tester, 'Alpha', 'Gamma');

    expect(find.text('2 flights'), findsOneWidget);
    expect(find.text('20.50'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('30.50'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Flight to Beta')).dy,
      lessThan(tester.getTopLeft(find.text('Flight to Gamma')).dy),
    );
  });

  testWidgets('describes a direct flight in the singular', (tester) async {
    await pumpLoaded(tester);
    await search(tester, 'Alpha', 'Beta');

    expect(find.text('1 flight'), findsOneWidget);
    // Once for the leg and once as the total.
    expect(find.text('20.50'), findsNWidgets(2));
  });

  testWidgets('names both cities when there is no route', (tester) async {
    await pumpLoaded(tester);
    await search(tester, 'Gamma', 'Alpha');

    expect(find.text('No route from Gamma to Alpha'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    expect(cityField('From'), findsOneWidget);
  });

  testWidgets('removes the result when a city changes', (tester) async {
    await pumpLoaded(tester);
    await search(tester, 'Alpha', 'Gamma');

    await enterCity(tester, 'To', 'Beta');

    expect(find.text('Cheapest route'), findsNothing);
  });

  testWidgets('tells how many connections were skipped', (tester) async {
    await pumpLoaded(tester, skippedCount: 2);

    expect(
      find.text(
        '2 connections had invalid data and were left out. '
        'A cheaper route may be missing.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('describes one skipped connection in the singular', (
    tester,
  ) async {
    await pumpLoaded(tester, skippedCount: 1);

    expect(
      find.textContaining('1 connection had invalid data and was left out.'),
      findsOneWidget,
    );
  });

  testWidgets('shows no notice when nothing was skipped', (tester) async {
    await pumpLoaded(tester);

    expect(find.textContaining('left out'), findsNothing);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    // An overflowing layout fails the test by itself.
    await pumpLoaded(tester, skippedCount: 2);
    await enterCity(tester, 'From', 'Alpha');
    await enterCity(tester, 'To', 'Gamma');
    await tester.ensureVisible(find.text('Find cheapest route'));
    await tapSearch(tester);

    expect(find.text('Cheapest route'), findsOneWidget);
  });
}
