import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/connections.dart';
import '../../support/fake_trip_repository.dart';
import '../../support/trip_planner_harness.dart';

const _alpha = (50.0, 0.0);
const _beta = (40.0, 60.0);
const _gamma = (-30.0, 100.0);

void main() {
  final map = find.byType(FlutterMap);

  Future<void> pumpLoaded(WidgetTester tester) async {
    final repository = FakeTripRepository();
    await pumpTripPlanner(tester, repository);
    repository
      ..answerConnections([
        connection('Alpha', 'Beta', 1, fromAt: _alpha, toAt: _beta),
        connection('Beta', 'Gamma', 1, fromAt: _beta, toAt: _gamma),
        // Both cities at the same place, so there is no area to fit.
        connection('Gamma', 'Delta', 1, fromAt: _gamma, toAt: _gamma),
      ])
      ..answerCities([]);
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester, String from, String to) async {
    await enterCity(tester, 'From', from);
    await enterCity(tester, 'To', to);
    await tapSearch(tester);
    await tester.pumpAndSettle();
  }

  MapCamera camera(WidgetTester tester) =>
      MapCamera.of(tester.element(find.byType(MarkerLayer)));

  /// Marks are drawn inside the map's edges, not only near them.
  void expectStopsVisible(WidgetTester tester, List<String> cities) {
    final area = tester.getRect(map);
    for (final city in cities) {
      final marker = find.byTooltip(city);
      expect(marker, findsOneWidget, reason: city);
      final rect = tester.getRect(marker);
      expect(area.contains(rect.topLeft), isTrue, reason: '$city: $rect');
      expect(area.contains(rect.bottomRight), isTrue, reason: '$city: $rect');
    }
  }

  testWidgets('is only shown together with a route', (tester) async {
    await pumpLoaded(tester);
    expect(map, findsNothing);

    await search(tester, 'Gamma', 'Alpha');
    expect(find.text('No route from Gamma to Alpha'), findsOneWidget);
    expect(map, findsNothing);

    await search(tester, 'Alpha', 'Gamma');
    expect(find.text('Cheapest route'), findsOneWidget);
    expect(map, findsOneWidget);

    await enterCity(tester, 'To', 'Beta');
    expect(map, findsNothing);
  });

  testWidgets('draws every stop and leg inside the map', (tester) async {
    await pumpLoaded(tester);
    await search(tester, 'Alpha', 'Gamma');

    expectStopsVisible(tester, ['Alpha', 'Beta', 'Gamma']);
    final lines = tester
        .widget<PolylineLayer>(find.byType(PolylineLayer))
        .polylines;
    expect(lines.map((line) => line.points), const [
      [LatLng(50, 0), LatLng(40, 60)],
      [LatLng(40, 60), LatLng(-30, 100)],
    ]);
  });

  testWidgets('fits the camera again for another route', (tester) async {
    await pumpLoaded(tester);
    await search(tester, 'Alpha', 'Beta');
    final first = camera(tester);

    await search(tester, 'Beta', 'Gamma');

    expect(camera(tester).center, isNot(first.center));
    expectStopsVisible(tester, ['Beta', 'Gamma']);
  });

  testWidgets('fits the camera again when the screen size changes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 1200);
    addTearDown(tester.view.reset);
    await pumpLoaded(tester);
    await search(tester, 'Alpha', 'Gamma');

    tester.view.physicalSize = const Size(320, 1200);
    await tester.pumpAndSettle();

    expectStopsVisible(tester, ['Alpha', 'Beta', 'Gamma']);
  });

  testWidgets('copes with stops at the same place', (tester) async {
    await pumpLoaded(tester);
    await search(tester, 'Gamma', 'Delta');

    expect(camera(tester).zoom, lessThanOrEqualTo(12));
    expectStopsVisible(tester, ['Gamma', 'Delta']);
  });

  testWidgets('credits OpenStreetMap and identifies the app to it', (
    tester,
  ) async {
    await pumpLoaded(tester);
    await search(tester, 'Alpha', 'Gamma');

    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    final tiles = tester.widget<TileLayer>(find.byType(TileLayer));
    expect(
      tiles.tileProvider.headers['User-Agent'],
      contains('trip_planner_flutter_challenge'),
    );
  });

  testWidgets('lets the page scroll when dragged vertically', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 600);
    addTearDown(tester.view.reset);
    await pumpLoaded(tester);
    await search(tester, 'Alpha', 'Gamma');
    await tester.ensureVisible(map);
    await tester.pumpAndSettle();
    final top = tester.getTopLeft(map).dy;
    final center = camera(tester).center;

    await tester.drag(map, const Offset(0, 100));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(map).dy, greaterThan(top + 50));
    expect(camera(tester).center, center);
  });

  testWidgets('zooms in when pinched', (tester) async {
    await pumpLoaded(tester);
    await search(tester, 'Alpha', 'Gamma');
    await tester.ensureVisible(map);
    await tester.pumpAndSettle();
    final zoom = camera(tester).zoom;

    final center = tester.getCenter(map);
    final one = await tester.startGesture(center - const Offset(20, 0));
    final two = await tester.startGesture(center + const Offset(20, 0));
    for (var i = 0; i < 6; i++) {
      await one.moveBy(const Offset(-10, 0));
      await two.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    await one.up();
    await two.up();
    await tester.pumpAndSettle();

    expect(camera(tester).zoom, greaterThan(zoom));
  });
}
