import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/presentation/widgets/city_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/connections.dart';
import '../../support/fake_trip_repository.dart';
import '../../support/trip_planner_harness.dart';

/// The API sends everything at once, so the lists must not build everything at
/// once.
void main() {
  const cityCount = 3000;
  String name(int index) => 'City ${'$index'.padLeft(4, '0')}';

  Future<void> pumpLoaded(WidgetTester tester) async {
    final repository = FakeTripRepository();
    await pumpTripPlanner(tester, repository);
    repository
      ..answerConnections([
        // A ring, so that every city can be reached.
        for (var i = 0; i < cityCount; i++)
          connection(name(i), name((i + 1) % cityCount), 1),
      ])
      ..answerCities([for (var i = 0; i < cityCount; i++) name(i)]);
    await tester.pumpAndSettle();
  }

  testWidgets('the carousel only builds the cards near the screen', (
    tester,
  ) async {
    await pumpLoaded(tester);

    expect(find.text(name(0)), findsOneWidget);
    expect(tester.widgetList(find.byType(CityImage)).length, lessThan(15));
  });

  testWidgets('the suggestions only build the rows near the screen', (
    tester,
  ) async {
    await pumpLoaded(tester);

    await tester.enterText(cityField('From'), 'city');
    await tester.pumpAndSettle();

    final rows = find.descendant(
      of: find.byType(ListView),
      matching: find.textContaining('City '),
    );
    expect(rows, findsWidgets);
    expect(tester.widgetList(rows).length, lessThan(40));
  });

  testWidgets('the last city can be found by typing', (tester) async {
    await pumpLoaded(tester);

    await enterCity(tester, 'From', name(cityCount - 1));
    await enterCity(tester, 'To', name(1));
    await tapSearch(tester);

    expect(find.text('Cheapest route'), findsOneWidget);
    expect(find.text('2 flights'), findsOneWidget);
  });
}
