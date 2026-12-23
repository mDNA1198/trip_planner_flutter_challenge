import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/connection.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/trip_route.dart';
import 'package:trip_planner_flutter_challenge/presentation/map/map_tile_source.dart';
import 'package:trip_planner_flutter_challenge/presentation/widgets/route_map.dart';

import '../../support/connections.dart';
import '../../support/fake_tile_provider.dart';
import '../../support/fake_trip_repository.dart';
import '../../support/trip_planner_harness.dart';

const _alpha = (50.0, 0.0);
const _beta = (40.0, 60.0);
const _gamma = (-30.0, 100.0);

void main() {
  final map = find.byType(FlutterMap);

  Future<void> pumpLoaded(
    WidgetTester tester, {
    TileProvider Function() createTileProvider = FakeTileProvider.new,
  }) async {
    final repository = FakeTripRepository();
    await pumpTripPlanner(
      tester,
      repository,
      createTileProvider: createTileProvider,
    );
    repository
      ..answerConnections([
        connection('Alpha', 'Beta', 1, fromAt: _alpha, toAt: _beta),
        connection('Beta', 'Gamma', 1, fromAt: _beta, toAt: _gamma),
        // Both cities at the same place, so there is no area to fit.
        connection('Gamma', 'Delta', 1, fromAt: _gamma, toAt: _gamma),
        connection('Near', 'Next', 1, fromAt: (0, 0), toAt: (0, 2)),
        connection('Next', 'Away', 1, fromAt: (0, 2), toAt: (0, 90)),
        // Crosses the 180° meridian, and then continues around the world.
        connection('West', 'East', 1, fromAt: (34, -118), toAt: (35, 140)),
        connection('East', 'South', 1, fromAt: (35, 140), toAt: (-34, 18)),
        connection('South', 'Far', 1, fromAt: (-34, 18), toAt: (-10, -50)),
        // By now more than once around, which only fits below zoom level 0.
        connection('Far', 'Beyond', 1, fromAt: (-10, -50), toAt: (0, -170)),
      ])
      ..answerCities([]);
    await tester.pumpAndSettle();
  }

  /// Shows the map alone, for routes that [pumpLoaded] does not offer.
  Future<void> pumpRoute(WidgetTester tester, List<Connection> legs) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RouteMap(
            route: TripRoute(legs),
            tiles: const MapTileSource(
              urlTemplate: '',
              credit: '',
              userAgentPackageName: '',
              createTileProvider: FakeTileProvider.new,
            ),
          ),
        ),
      ),
    );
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

  /// Moves two fingers apart by twice [step] at a time, or together if it is
  /// negative.
  Future<void> pinch(WidgetTester tester, double step) async {
    final center = tester.getCenter(map);
    final distance = Offset(step > 0 ? 20 : 100, 0);
    final one = await tester.startGesture(center - distance);
    final two = await tester.startGesture(center + distance);
    for (var i = 0; i < 6; i++) {
      await one.moveBy(Offset(-step, 0));
      await two.moveBy(Offset(step, 0));
      await tester.pump();
    }
    await one.up();
    await two.up();
    await tester.pumpAndSettle();
  }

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

  group('city names', () {
    Finder nameOf(String city) =>
        find.descendant(of: map, matching: find.text(city));

    testWidgets('are written next to every stop', (tester) async {
      await pumpLoaded(tester);
      await search(tester, 'Alpha', 'Gamma');

      final area = tester.getRect(map);
      final names = [
        for (final city in ['Alpha', 'Beta', 'Gamma'])
          tester.getRect(nameOf(city)),
      ];
      for (final (index, city) in ['Alpha', 'Beta', 'Gamma'].indexed) {
        final name = names[index];
        final stop = tester.getCenter(find.byTooltip(city));
        expect(area.expandToInclude(name), area, reason: city);
        expect(name.inflate(16).contains(stop), isTrue, reason: city);
        expect(name.contains(stop), isFalse, reason: city);
        for (final other in names.skip(index + 1)) {
          expect(name.overlaps(other), isFalse, reason: city);
        }
      }
    });

    testWidgets('are both shown for two stops at the same place', (
      tester,
    ) async {
      await pumpLoaded(tester);
      await search(tester, 'Gamma', 'Delta');

      expect(nameOf('Gamma'), findsOneWidget);
      expect(nameOf('Delta'), findsOneWidget);
      expect(
        tester
            .getRect(nameOf('Gamma'))
            .overlaps(tester.getRect(nameOf('Delta'))),
        isFalse,
      );
    });

    testWidgets('of the first and last stop matter most when space is short', (
      tester,
    ) async {
      await pumpRoute(tester, [
        for (var i = 0; i < 9; i++) connection('Stop $i', 'Stop ${i + 1}', 1),
      ]);

      expect(nameOf('Stop 0'), findsOneWidget);
      expect(nameOf('Stop 9'), findsOneWidget);
      expect(nameOf('Stop 5'), findsNothing);
      // A tap still names it.
      expect(find.byTooltip('Stop 5'), findsOneWidget);
    });

    testWidgets('that are very long are shortened', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 600);
      addTearDown(tester.view.reset);
      final long = 'Long name ' * 20;
      await pumpRoute(tester, [connection(long, 'Beta', 1, toAt: _beta)]);

      expect(nameOf(long), findsOneWidget);
      expect(tester.getSize(nameOf(long)).width, lessThanOrEqualTo(140));
    });

    testWidgets('stay complete when the device asks for bold text', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(boldText: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await pumpLoaded(tester);
      await search(tester, 'Alpha', 'Gamma');

      final name = tester.renderObject<RenderParagraph>(
        find.descendant(of: nameOf('Alpha'), matching: find.byType(RichText)),
      );
      expect(name.didExceedMaxLines, isFalse);
      expect(name.text.style!.fontWeight, FontWeight.bold);
    });
  });

  group('direction arrows', () {
    final arrows = find.byIcon(Icons.navigation);

    /// The way an arrow points on the screen. The icon itself points up.
    Offset directionOf(WidgetTester tester, Finder arrow) {
      final box = tester.renderObject<RenderBox>(arrow);
      final up = box.size.topCenter(Offset.zero);
      final down = box.size.bottomCenter(Offset.zero);
      final direction = box.localToGlobal(up) - box.localToGlobal(down);
      return direction / direction.distance;
    }

    testWidgets('lie on their leg and point to its end', (tester) async {
      await pumpLoaded(tester);
      await search(tester, 'Alpha', 'Gamma');

      expect(arrows, findsNWidgets(2));
      for (final (index, (from, to)) in const [
        ('Alpha', 'Beta'),
        ('Beta', 'Gamma'),
      ].indexed) {
        final start = tester.getCenter(find.byTooltip(from));
        final end = tester.getCenter(find.byTooltip(to));
        final leg = end - start;
        final direction = directionOf(tester, arrows.at(index));
        expect(direction.dx, closeTo(leg.dx / leg.distance, 0.01));
        expect(direction.dy, closeTo(leg.dy / leg.distance, 0.01));

        final center = tester.getCenter(arrows.at(index));
        expect((center - (start + end) / 2).distance, lessThan(1));
      }
    });

    testWidgets('are left out while a leg is too short to show them', (
      tester,
    ) async {
      await pumpLoaded(tester);
      await search(tester, 'Near', 'Away');
      // Only the long leg, as the short one is hidden by its stops.
      expect(arrows, findsOneWidget);

      await search(tester, 'Gamma', 'Delta');
      expect(arrows, findsNothing);
    });

    testWidgets('appear on a short leg once it is zoomed in', (tester) async {
      await pumpRoute(tester, [
        connection('Near', 'Next', 1, fromAt: (0, 0), toAt: (0, 3)),
        connection('Next', 'Away', 1, fromAt: (0, 3), toAt: (0, 90)),
      ]);
      expect(arrows, findsOneWidget);

      final element = tester.element(find.byType(MarkerLayer));
      MapController.of(element).move(const LatLng(0, 1.5), 6);
      await tester.pumpAndSettle();

      // The other arrow is now outside the map.
      expect(arrows, findsOneWidget);
      expect(
        (tester.getCenter(arrows) - tester.getCenter(map)).distance,
        lessThan(1),
      );
    });
  });

  testWidgets('draws the first and last stop above the others', (tester) async {
    await pumpRoute(tester, [
      for (final (from, to) in [('One', 'Two'), ('Two', 'Six'), ('Six', 'Ten')])
        connection(from, to, 1),
    ]);

    final stops = tester
        .widgetList<Tooltip>(
          find.descendant(of: map, matching: find.byType(Tooltip)),
        )
        .map((stop) => stop.message)
        .toList();
    expect(stops.take(2), unorderedEquals(['Two', 'Six']));
    expect(stops.skip(2), unorderedEquals(['One', 'Ten']));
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

  testWidgets('takes its tiles and their credit from the given source', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RouteMap(
            route: TripRoute([connection('Alpha', 'Beta', 1, toAt: _beta)]),
            tiles: const MapTileSource(
              urlTemplate: 'https://tiles.test/{z}/{x}/{y}.png',
              credit: '© Test tiles',
              userAgentPackageName: 'test.app',
              createTileProvider: FakeTileProvider.new,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final layer = tester.widget<TileLayer>(find.byType(TileLayer));
    expect(layer.urlTemplate, 'https://tiles.test/{z}/{x}/{y}.png');
    expect(layer.tileProvider.headers['User-Agent'], contains('test.app'));
    expect(find.text('© Test tiles'), findsOneWidget);
    expect(find.textContaining('OpenStreetMap'), findsNothing);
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

    await pinch(tester, 10);

    expect(camera(tester).zoom, greaterThan(zoom));
  });

  group('when zoomed in', () {
    Future<void> pumpZoomedIn(WidgetTester tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 600);
      addTearDown(tester.view.reset);
      await pumpLoaded(tester);
      await search(tester, 'Alpha', 'Gamma');
      await tester.ensureVisible(map);
      await tester.pumpAndSettle();
      await pinch(tester, 10);
    }

    for (final (direction, offset) in const [
      ('down', Offset(0, 80)),
      ('up', Offset(0, -80)),
      ('sideways', Offset(80, 0)),
      ('diagonally', Offset(60, 60)),
    ]) {
      testWidgets('moves $direction with one finger, and the page stays', (
        tester,
      ) async {
        await pumpZoomedIn(tester);
        final top = tester.getTopLeft(map).dy;
        final before = camera(tester);

        await tester.drag(map, offset);
        await tester.pumpAndSettle();

        expect(tester.getTopLeft(map).dy, top);
        final moved =
            before.projectAtZoom(before.center) -
            before.projectAtZoom(camera(tester).center);
        // The map follows the finger, except for the distance that it takes to
        // recognise the drag.
        expect(moved.dx, closeTo(offset.dx, 25));
        expect(moved.dy, closeTo(offset.dy, 25));
        expect(moved.distance, greaterThan(40));
      });
    }

    testWidgets('lets the page scroll again after zooming out', (tester) async {
      await pumpZoomedIn(tester);
      // Twice, because one pinch does not undo the whole zoom.
      await pinch(tester, -10);
      await pinch(tester, -10);
      final top = tester.getTopLeft(map).dy;
      final center = camera(tester).center;

      await tester.drag(map, const Offset(0, 100));
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(map).dy, greaterThan(top + 50));
      expect(camera(tester).center, center);
    });

    testWidgets('lets the page scroll over the map of a new search', (
      tester,
    ) async {
      await pumpZoomedIn(tester);
      await tester.ensureVisible(cityField('From'));
      await search(tester, 'Alpha', 'Beta');
      await tester.ensureVisible(map);
      await tester.pumpAndSettle();
      final top = tester.getTopLeft(map).dy;

      await tester.drag(map, const Offset(0, 100));
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(map).dy, greaterThan(top + 50));
    });
  });

  testWidgets('takes the short way across the 180° meridian', (tester) async {
    await pumpLoaded(tester);
    await search(tester, 'West', 'East');

    expectStopsVisible(tester, ['West', 'East']);
    // Flying west from West means East is on its left.
    expect(
      tester.getCenter(find.byTooltip('East')).dx,
      lessThan(tester.getCenter(find.byTooltip('West')).dx),
    );
    final line = tester
        .widget<PolylineLayer>(find.byType(PolylineLayer))
        .polylines
        .single;
    expect(line.points, const [LatLng(34, -118), LatLng(35, -220)]);
  });

  testWidgets('fits a route around the whole world on a small screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 1200);
    addTearDown(tester.view.reset);
    await pumpLoaded(tester);
    await search(tester, 'West', 'Beyond');

    final area = tester.getRect(map);
    // The world repeats when it is smaller than the map, so a stop may be
    // shown twice. The copies that the lines connect must all be visible.
    final view = camera(tester);
    for (final layer in tester.widgetList<PolylineLayer>(
      find.byType(PolylineLayer),
    )) {
      for (final point in layer.polylines.expand((line) => line.points)) {
        final offset = view.latLngToScreenOffset(point);
        expect((Offset.zero & area.size).contains(offset), isTrue);
      }
    }
  });

  testWidgets('only requests tiles for the area it shows', (tester) async {
    final requested = <TileCoordinates>[];
    await pumpLoaded(
      tester,
      createTileProvider: () => RecordingTileProvider(requested),
    );
    await search(tester, 'Alpha', 'Gamma');

    // The map package starts at a place of its own, close up. Tiles from there
    // are never seen, but would count as failed when the device is offline.
    expect(requested, isNotEmpty);
    expect(requested.map((tile) => tile.z).toSet(), {
      camera(tester).zoom.round(),
    });
  });

  testWidgets('still draws the route when map tiles fail', (tester) async {
    await pumpLoaded(tester, createTileProvider: FailingTileProvider.new);
    await search(tester, 'Alpha', 'Gamma');

    expectStopsVisible(tester, ['Alpha', 'Beta', 'Gamma']);
    expect(
      tester.widget<PolylineLayer>(find.byType(PolylineLayer)).polylines,
      hasLength(2),
    );
    expect(find.textContaining('background could not be loaded'), findsOne);
    expect(find.text('Cheapest route'), findsOneWidget);
  });

  testWidgets('says nothing about tiles while they work', (tester) async {
    await pumpLoaded(tester);
    await search(tester, 'Alpha', 'Gamma');

    expect(find.textContaining('could not be loaded'), findsNothing);
  });
}
