import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trip_planner_flutter_challenge/domain/repositories/trip_data_failure.dart';

import '../../support/connections.dart';
import '../../support/fake_trip_repository.dart';
import '../../support/trip_planner_harness.dart';

void main() {
  late FakeTripRepository repository;

  final map = find.byType(FlutterMap);
  final title = find.text('Trip Planner');

  Future<void> pumpLoaded(WidgetTester tester) async {
    // A phone, so the form, the result and the map do not fit together.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 700);
    addTearDown(tester.view.reset);
    repository = FakeTripRepository();
    await pumpTripPlanner(tester, repository);
    repository
      ..answerConnections([
        connection('Alpha', 'Beta', 20, fromAt: (50, 0), toAt: (40, 60)),
      ])
      ..answerCities(['Beta']);
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester) async {
    await enterCity(tester, 'From', 'Alpha');
    await enterCity(tester, 'To', 'Beta');
    await tapSearch(tester);
  }

  /// Pulls the page down, and stops while the answers are still missing.
  Future<void> pullFrom(WidgetTester tester, Offset start) async {
    await tester.dragFrom(start, const Offset(0, 400));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> fail(WidgetTester tester) async {
    repository.connectionRequests.last.completeError(
      const UnreachableFailure('down'),
    );
    repository.cityRequests.last.completeError(
      const UnreachableFailure('down'),
    );
    await tester.pumpAndSettle();
  }

  String textIn(WidgetTester tester, String label) =>
      tester.widget<TextField>(cityField(label)).controller!.text;

  testWidgets('pulling down updates the result and keeps the search', (
    tester,
  ) async {
    await pumpLoaded(tester);
    await search(tester);

    await pullFrom(tester, tester.getCenter(find.text('Cheapest route')));
    expect(repository.connectionRequests, hasLength(2));
    expect(find.text('Cheapest route'), findsOneWidget);
    expect(find.byType(RefreshProgressIndicator), findsOneWidget);

    repository
      ..answerConnections([connection('Alpha', 'Beta', 35)])
      ..answerCities(['Beta']);
    await tester.pumpAndSettle();

    expect(find.text('35'), findsNWidgets(2));
    expect(textIn(tester, 'From'), 'Alpha');
    expect(textIn(tester, 'To'), 'Beta');
    expect(find.byType(RefreshProgressIndicator), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('works when the page is too short to scroll', (tester) async {
    await pumpLoaded(tester);
    tester.view.physicalSize = const Size(400, 1400);
    await tester.pumpAndSettle();

    await pullFrom(tester, tester.getCenter(find.text('Destinations')));

    expect(repository.connectionRequests, hasLength(2));
  });

  testWidgets('works when the pull starts on the map', (tester) async {
    await pumpLoaded(tester);
    await search(tester);
    // The page is at its top, with the upper part of the map in view.
    final start = tester.getRect(map).topCenter + const Offset(0, 40);
    expect(start.dy, lessThan(700));

    await pullFrom(tester, start);

    expect(repository.connectionRequests, hasLength(2));
  });

  testWidgets('only scrolls when the map is pulled further down the page', (
    tester,
  ) async {
    await pumpLoaded(tester);
    await search(tester);
    await tester.scrollUntilVisible(
      find.text('Destinations'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    final top = tester.getTopLeft(map).dy;

    await tester.drag(map, const Offset(0, 60));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(map).dy, greaterThan(top));
    expect(repository.connectionRequests, hasLength(1));
  });

  testWidgets('does not start when the map is pinched', (tester) async {
    await pumpLoaded(tester);
    await search(tester);
    final center = tester.getRect(map).topCenter + const Offset(0, 60);

    final one = await tester.startGesture(center - const Offset(20, 0));
    final two = await tester.startGesture(center + const Offset(20, 0));
    for (var i = 0; i < 10; i++) {
      await one.moveBy(const Offset(-10, 0));
      await two.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    await one.up();
    await two.up();
    await tester.pumpAndSettle();

    expect(repository.connectionRequests, hasLength(1));
  });

  testWidgets('does not start when two fingers move the map', (tester) async {
    await pumpLoaded(tester);
    await search(tester);
    final start = tester.getRect(map).topCenter + const Offset(0, 40);
    final camera = MapCamera.of(tester.element(find.byType(MarkerLayer)));

    final one = await tester.startGesture(start - const Offset(40, 0));
    final two = await tester.startGesture(start + const Offset(40, 0));
    // On a device, frames pass between touching the screen and moving.
    await tester.pump();
    for (var i = 0; i < 20; i++) {
      await one.moveBy(const Offset(0, 15));
      await two.moveBy(const Offset(0, 15));
      await tester.pump();
    }
    await one.up();
    await two.up();
    await tester.pumpAndSettle();

    expect(repository.connectionRequests, hasLength(1));
    expect(
      MapCamera.of(tester.element(find.byType(MarkerLayer))).center,
      isNot(camera.center),
    );
  });

  testWidgets('does not start when the carousel is swiped', (tester) async {
    await pumpLoaded(tester);

    await tester.fling(
      find.descendant(of: find.byType(ListView), matching: find.text('Beta')),
      const Offset(300, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(repository.connectionRequests, hasLength(1));
  });

  testWidgets('says that it failed and leaves everything in place', (
    tester,
  ) async {
    await pumpLoaded(tester);
    await search(tester);

    await pullFrom(tester, tester.getCenter(title) + const Offset(0, 60));
    await fail(tester);

    expect(
      find.text('Couldn’t refresh. You still see the earlier flights.'),
      findsOneWidget,
    );
    expect(find.text('Cheapest route'), findsOneWidget);
    expect(map, findsOneWidget);
    expect(textIn(tester, 'From'), 'Alpha');
    expect(textIn(tester, 'To'), 'Beta');
  });

  testWidgets('says that only the destinations could not be refreshed', (
    tester,
  ) async {
    await pumpLoaded(tester);

    await pullFrom(tester, tester.getCenter(title) + const Offset(0, 60));
    repository.answerConnections([connection('Alpha', 'Beta', 35)]);
    repository.cityRequests.last.completeError(const TimeoutFailure('slow'));
    await tester.pumpAndSettle();

    expect(
      find.text('Flights are up to date, but destinations couldn’t refresh.'),
      findsOneWidget,
    );
  });

  testWidgets('keeps half-typed text', (tester) async {
    await pumpLoaded(tester);
    await tester.enterText(cityField('From'), 'Alp');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    await pullFrom(tester, tester.getCenter(title) + const Offset(0, 60));
    repository
      ..answerConnections([connection('Alpha', 'Beta', 35)])
      ..answerCities(['Beta']);
    await tester.pumpAndSettle();

    expect(textIn(tester, 'From'), 'Alp');
  });

  testWidgets('explains a chosen city that is gone, and accepts a new one', (
    tester,
  ) async {
    await pumpLoaded(tester);
    await enterCity(tester, 'From', 'Alpha');
    await enterCity(tester, 'To', 'Gamma');
    expect(find.text('Choose a city from the list'), findsOneWidget);

    await pullFrom(tester, tester.getCenter(title) + const Offset(0, 60));
    repository
      ..answerConnections([connection('Beta', 'Gamma', 35)])
      ..answerCities(['Gamma']);
    await tester.pumpAndSettle();

    // Alpha is gone, while Gamma was typed before it became available.
    expect(textIn(tester, 'From'), 'Alpha');
    expect(
      find.descendant(
        of: cityField('From'),
        matching: find.text('Choose a city from the list'),
      ),
      findsOneWidget,
    );
    expect(find.text('Choose a city from the list'), findsOneWidget);
  });
}
