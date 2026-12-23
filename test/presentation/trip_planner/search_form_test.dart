import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trip_planner_flutter_challenge/presentation/trip_planner/trip_planner_cubit.dart';
import 'package:trip_planner_flutter_challenge/presentation/trip_planner/trip_planner_state.dart';

import '../../support/connections.dart';
import '../../support/fake_trip_repository.dart';
import '../../support/trip_planner_harness.dart';

void main() {
  late TripPlannerCubit cubit;

  TripData data() => (cubit.state as TripPlannerLoaded).data;

  String textIn(WidgetTester tester, String label) =>
      tester.widget<TextField>(cityField(label)).controller!.text;

  bool searchEnabled(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled;

  Future<void> pumpForm(WidgetTester tester) async {
    final repository = FakeTripRepository();
    cubit = await pumpTripPlanner(tester, repository);
    repository
      ..answerConnections([
        connection('Northport', 'Easton', 10),
        connection('Easton', 'Port Vale', 20),
      ])
      ..answerCities([]);
    await tester.pumpAndSettle();
  }

  testWidgets('lists every city when an empty field is tapped', (tester) async {
    await pumpForm(tester);

    await tester.tap(cityField('To'));
    await tester.pumpAndSettle();

    for (final city in ['Easton', 'Northport', 'Port Vale']) {
      expect(find.text(city), findsOneWidget);
    }
  });

  testWidgets('suggests cities containing the text, best match first', (
    tester,
  ) async {
    await pumpForm(tester);

    await tester.enterText(cityField('From'), 'port');
    await tester.pumpAndSettle();

    expect(find.text('Easton'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Port Vale')).dy,
      lessThan(tester.getTopLeft(find.text('Northport')).dy),
    );
  });

  testWidgets('choosing a suggestion selects the city', (tester) async {
    await pumpForm(tester);

    await tester.enterText(cityField('From'), 'nor');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Northport'));
    await tester.pumpAndSettle();

    expect(textIn(tester, 'From'), 'Northport');
    expect(data().departure, 'Northport');
  });

  testWidgets('accepts a fully typed name in any case', (tester) async {
    await pumpForm(tester);

    await enterCity(tester, 'From', ' port vale ');

    expect(data().departure, 'Port Vale');
    expect(textIn(tester, 'From'), 'Port Vale');
  });

  testWidgets('explains a name that is not in the data', (tester) async {
    await pumpForm(tester);

    await tester.enterText(cityField('To'), 'Nowhere');
    await tester.pumpAndSettle();
    expect(find.text('Choose a city from the list'), findsNothing);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    expect(find.text('Choose a city from the list'), findsOneWidget);
    expect(data().destination, isNull);
  });

  testWidgets('editing a chosen city clears the choice', (tester) async {
    await pumpForm(tester);
    await enterCity(tester, 'From', 'Easton');

    await tester.enterText(cityField('From'), 'East');
    await tester.pumpAndSettle();

    expect(data().departure, isNull);
  });

  testWidgets('the clear button empties the field', (tester) async {
    await pumpForm(tester);
    await enterCity(tester, 'From', 'Easton');

    await tester.tap(find.byTooltip('Clear departure city'));
    await tester.pumpAndSettle();

    expect(textIn(tester, 'From'), isEmpty);
    expect(data().departure, isNull);
  });

  testWidgets('submitting part of a name chooses the first suggestion', (
    tester,
  ) async {
    await pumpForm(tester);

    await tester.enterText(cityField('From'), 'north');
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(data().departure, 'Northport');
    expect(textIn(tester, 'From'), 'Northport');
  });

  testWidgets('submitting a full name chooses that city, not a similar one', (
    tester,
  ) async {
    final repository = FakeTripRepository();
    cubit = await pumpTripPlanner(tester, repository);
    // Unusual, but names are the only thing that identifies a city.
    repository
      ..answerConnections([
        connection('easton', 'Easton', 10),
        connection('Easton', 'EASTON', 10),
      ])
      ..answerCities([]);
    await tester.pumpAndSettle();

    for (final city in ['easton', 'Easton', 'EASTON']) {
      await tester.enterText(cityField('From'), city);
      await tester.pumpAndSettle();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(data().departure, city);
      expect(textIn(tester, 'From'), city);
    }
  });

  testWidgets('submitting an empty field does not choose a city', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.tap(cityField('From'));
    await tester.pumpAndSettle();

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(data().departure, isNull);
  });

  testWidgets('shows a destination that was chosen outside the field', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.enterText(cityField('To'), 'half typed');

    cubit.selectDestination('Easton');
    await tester.pumpAndSettle();

    expect(textIn(tester, 'To'), 'Easton');
  });

  testWidgets('searches only when the button is pressed', (tester) async {
    await pumpForm(tester);
    expect(searchEnabled(tester), isFalse);

    await enterCity(tester, 'From', 'Northport');
    expect(searchEnabled(tester), isFalse);
    await enterCity(tester, 'To', 'Port Vale');
    expect(searchEnabled(tester), isTrue);
    expect(cubit.state, isA<TripPlannerReady>());

    await tapSearch(tester);

    expect(cubit.state, isA<TripPlannerResult>());
  });

  testWidgets('asks for two different cities', (tester) async {
    await pumpForm(tester);

    await enterCity(tester, 'From', 'Easton');
    await enterCity(tester, 'To', 'Easton');

    expect(find.text('Choose two different cities'), findsOneWidget);
    expect(searchEnabled(tester), isFalse);
  });
}
