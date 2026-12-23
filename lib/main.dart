import 'package:material_ui/material_ui.dart';

import 'app/app_config.dart';
import 'app/dependencies.dart';
import 'app/trip_planner_app.dart';

void main() {
  final config = AppConfig.fromEnvironment();
  runApp(TripPlannerApp(repository: createTripRepository(config)));
}
