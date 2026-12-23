import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/app/map_tiles.dart';
import 'package:trip_planner_flutter_challenge/app/trip_planner_app.dart';
import 'package:trip_planner_flutter_challenge/presentation/trip_planner/trip_planner_page.dart';

import '../support/fake_trip_repository.dart';

void main() {
  testWidgets('opens the trip planner and starts loading', (tester) async {
    final repository = FakeTripRepository();

    await tester.pumpWidget(TripPlannerApp(repository: repository));

    expect(find.text('Trip Planner'), findsOneWidget);
    expect(repository.connectionRequests, hasLength(1));
    expect(repository.cityRequests, hasLength(1));
  });

  testWidgets('draws maps with the tiles configured for the app', (
    tester,
  ) async {
    await tester.pumpWidget(TripPlannerApp(repository: FakeTripRepository()));

    final page = tester.widget<TripPlannerPage>(find.byType(TripPlannerPage));
    expect(page.mapTiles, same(openStreetMapTiles));
  });
}
