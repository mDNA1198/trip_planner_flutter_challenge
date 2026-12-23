import 'package:material_ui/material_ui.dart';

import '../presentation/trip_planner/trip_planner_page.dart';

/// Root widget: holds app-wide concerns such as the theme, and no features.
class TripPlannerApp extends StatelessWidget {
  const TripPlannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trip Planner',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.blue)),
      home: const TripPlannerPage(),
    );
  }
}
