import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/main.dart' as app;

void main() {
  testWidgets('starts the whole app and requests the flights', (tester) async {
    app.main();

    // Widget tests answer every HTTP request with status 400, so this message
    // proves that the request went out and its answer reached the screen.
    await tester.pumpAndSettle();
    expect(find.text('The flight service has a problem'), findsOneWidget);
  });
}
