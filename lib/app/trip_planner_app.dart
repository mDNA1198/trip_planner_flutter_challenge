import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/repositories/trip_repository.dart';
import '../domain/services/dijkstra_route_finder.dart';
import '../presentation/trip_planner/trip_planner_cubit.dart';
import '../presentation/trip_planner/trip_planner_page.dart';
import 'app_theme.dart';
import 'map_tiles.dart';

/// Root widget: holds app-wide concerns such as the theme, and connects the
/// screen to the services it needs.
class TripPlannerApp extends StatelessWidget {
  const TripPlannerApp({super.key, required this.repository});

  final TripRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trip Planner',
      theme: buildAppTheme(),
      home: BlocProvider(
        // Loading starts with the app, not when a widget first asks for state.
        lazy: false,
        create: (_) => TripPlannerCubit(
          repository: repository,
          createRouteFinder: DijkstraRouteFinder.new,
        )..load(),
        child: const TripPlannerPage(mapTiles: openStreetMapTiles),
      ),
    );
  }
}
