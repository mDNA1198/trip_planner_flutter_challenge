import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/connections.dart';
import '../../support/fake_trip_repository.dart';
import '../../support/trip_planner_harness.dart';

void main() {
  final button = find.byTooltip('Scroll to top');

  /// A small screen, so that the page is long enough to scroll.
  Future<void> pumpResult(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 600);
    addTearDown(tester.view.reset);
    final repository = FakeTripRepository();
    await pumpTripPlanner(tester, repository);
    repository
      ..answerConnections([
        connection('Alpha', 'Beta', 1, fromAt: (50, 0), toAt: (40, 60)),
      ])
      ..answerCities(['Beta']);
    await tester.pumpAndSettle();
    await enterCity(tester, 'From', 'Alpha');
    await enterCity(tester, 'To', 'Beta');
    await tapSearch(tester);
  }

  double pageOffset(WidgetTester tester) =>
      Scrollable.of(tester.element(find.text('Find cheapest route')))
          .position
          .pixels;

  Future<void> scrollDown(WidgetTester tester) async {
    // Beside the map, the carousel and the fields.
    await tester.dragFrom(const Offset(5, 550), const Offset(0, -500));
    await tester.pumpAndSettle();
  }

  testWidgets('appears after scrolling down and returns to the top', (
    tester,
  ) async {
    await pumpResult(tester);
    expect(button, findsNothing);

    await scrollDown(tester);
    expect(pageOffset(tester), greaterThan(300));
    expect(button, findsOneWidget);

    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Moves there visibly.
    expect(pageOffset(tester), greaterThan(0));
    await tester.pumpAndSettle();

    expect(pageOffset(tester), 0);
    expect(button, findsNothing);
  });

  testWidgets('stays away for a small movement', (tester) async {
    await pumpResult(tester);

    await tester.dragFrom(const Offset(5, 550), const Offset(0, -100));
    await tester.pumpAndSettle();

    expect(pageOffset(tester), greaterThan(0));
    expect(button, findsNothing);
  });

  testWidgets('jumps when the device asks for less motion', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpResult(tester);
    await scrollDown(tester);

    await tester.tap(button);
    await tester.pump();

    expect(pageOffset(tester), 0);
  });
}
