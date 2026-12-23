import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/app/trip_planner_app.dart';

void main() {
  testWidgets('opens on the trip planner screen', (tester) async {
    await tester.pumpWidget(const TripPlannerApp());

    expect(find.text('Trip Planner'), findsOneWidget);
  });
}
