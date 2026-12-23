import 'package:material_ui/material_ui.dart';

/// The app's single screen. Search, results, carousel and map all live here
/// because the brief asks for the route, its price and the map together.
class TripPlannerPage extends StatelessWidget {
  const TripPlannerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('Trip Planner')));
  }
}
