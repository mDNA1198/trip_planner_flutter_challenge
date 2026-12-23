import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trip_planner_flutter_challenge/app/app_theme.dart';
import 'package:trip_planner_flutter_challenge/app/map_tiles.dart';
import 'package:trip_planner_flutter_challenge/domain/services/dijkstra_route_finder.dart';
import 'package:trip_planner_flutter_challenge/presentation/map/map_tile_source.dart';
import 'package:trip_planner_flutter_challenge/presentation/trip_planner/trip_planner_cubit.dart';
import 'package:trip_planner_flutter_challenge/presentation/trip_planner/trip_planner_page.dart';

import 'fake_tile_provider.dart';
import 'fake_trip_repository.dart';

/// Shows the whole screen with a real cubit, so tests check what the user sees
/// and not how the widgets are divided. Map tiles are configured as in the app,
/// but never requested.
Future<TripPlannerCubit> pumpTripPlanner(
  WidgetTester tester,
  FakeTripRepository repository, {
  TileProvider Function() createTileProvider = FakeTileProvider.new,
}) async {
  final cubit = TripPlannerCubit(
    repository: repository,
    createRouteFinder: DijkstraRouteFinder.new,
  );
  addTearDown(cubit.close);
  cubit.load();

  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: BlocProvider.value(
        value: cubit,
        child: TripPlannerPage(
          mapTiles: MapTileSource(
            urlTemplate: openStreetMapTiles.urlTemplate,
            credit: openStreetMapTiles.credit,
            userAgentPackageName: openStreetMapTiles.userAgentPackageName,
            createTileProvider: createTileProvider,
          ),
        ),
      ),
    ),
  );
  return cubit;
}

Finder cityField(String label) => find.widgetWithText(TextField, label);

/// Types a full city name and leaves the field.
Future<void> enterCity(WidgetTester tester, String label, String city) async {
  await tester.enterText(cityField(label), city);
  await tester.pumpAndSettle();
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

Future<void> tapSearch(WidgetTester tester) async {
  await tester.tap(find.text('Find cheapest route'));
  await tester.pumpAndSettle();
}
