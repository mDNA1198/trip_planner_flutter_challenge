import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trip_planner_flutter_challenge/domain/repositories/trip_data_failure.dart';

import '../../support/connections.dart';
import '../../support/fake_tile_provider.dart';
import '../../support/fake_trip_repository.dart';
import '../../support/trip_planner_harness.dart';

void main() {
  late FakeTripRepository repository;

  Future<void> pumpLoaded(WidgetTester tester, {bool failTiles = false}) async {
    repository = FakeTripRepository();
    await pumpTripPlanner(
      tester,
      repository,
      createTileProvider: failTiles
          ? FailingTileProvider.new
          : FakeTileProvider.new,
    );
    repository
      ..answerConnections([
        connection('Alpha', 'Beta', 20.5, fromAt: (50, 0), toAt: (40, 60)),
        connection('Beta', 'Gamma', 10, fromAt: (40, 60), toAt: (-30, 100)),
        connection('Gamma', 'Delta', 1, fromAt: (-30, 100), toAt: (0, 120)),
      ], skippedCount: 2)
      ..answerCities(['Beta', 'Gamma']);
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester, String from, String to) async {
    await enterCity(tester, 'From', from);
    await enterCity(tester, 'To', to);
    await tester.ensureVisible(find.text('Find cheapest route'));
    await tapSearch(tester);
  }

  testWidgets('the fields and their clear buttons are named', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpLoaded(tester);
    await enterCity(tester, 'From', 'Alpha');
    await enterCity(tester, 'To', 'Beta');

    expect(
      find.semantics.byPredicate(
        (node) =>
            node.label.startsWith('Departure city') && node.value == 'Alpha',
      ),
      findsOne,
    );
    expect(
      find.semantics.byPredicate(
        (node) =>
            node.label.startsWith('Destination city') && node.value == 'Beta',
      ),
      findsOne,
    );
    expect(find.byTooltip('Clear departure city'), findsOneWidget);
    expect(find.byTooltip('Clear destination city'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the route is read as a summary and a sentence per leg', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpLoaded(tester);
    await search(tester, 'Alpha', 'Gamma');

    final summary = find.semantics.byLabel(
      'Cheapest route from Alpha to Gamma: 2 flights, total price 30.50',
    );
    expect(summary, findsOne);
    // Announced, because it appears below the button that was pressed.
    expect(summary.evaluate().single.flagsCollection.isLiveRegion, isTrue);
    expect(
      find.semantics.byLabel('Flight 1 of 2: Alpha to Beta, price 20.50'),
      findsOne,
    );
    expect(
      find.semantics.byLabel('Flight 2 of 2: Beta to Gamma, price 10'),
      findsOne,
    );
    semantics.dispose();
  });

  testWidgets('a missing route is announced', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpLoaded(tester);
    await search(tester, 'Gamma', 'Alpha');

    final message = find.semantics.byLabel(
      RegExp('No route from Gamma to Alpha'),
    );
    expect(message.evaluate().single.flagsCollection.isLiveRegion, isTrue);
    semantics.dispose();
  });

  testWidgets('the map is one image, described by its stops', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpLoaded(tester);

    for (final (to, description) in [
      ('Beta', 'Map of the route from Alpha to Beta.'),
      ('Delta', 'Map of the route from Alpha to Delta, by way of Beta, Gamma.'),
    ]) {
      await search(tester, 'Alpha', to);
      await tester.ensureVisible(find.byType(FlutterMap));
      await tester.pumpAndSettle();
      // No tap action: the map's own gestures would be announced as a button.
      expect(
        find.semantics.byLabel(RegExp('OpenStreetMap')).evaluate().single,
        matchesSemantics(
          label: '$description Map data © OpenStreetMap contributors',
          isImage: true,
        ),
      );
    }
    semantics.dispose();
  });

  testWidgets('a destination is one button that says what it does', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpLoaded(tester);
    final card = find.semantics.byLabel('Beta');

    expect(
      card.evaluate().single,
      matchesSemantics(
        label: 'Beta',
        isButton: true,
        isFocusable: true,
        hasSelectedState: true,
        hasTapAction: true,
        hasFocusAction: true,
        onTapHint: 'choose as destination',
      ),
    );

    tester.semantics.tap(card);
    await tester.pumpAndSettle();
    expect(
      card.evaluate().first.flagsCollection.isSelected.toBoolOrNull(),
      isTrue,
    );
    expect(tester.widget<TextField>(cityField('To')).controller!.text, 'Beta');
    semantics.dispose();
  });

  testWidgets('progress indicators say what is loading', (tester) async {
    final semantics = tester.ensureSemantics();
    repository = FakeTripRepository();
    await pumpTripPlanner(tester, repository);
    expect(find.semantics.byLabel(RegExp('Loading flights')), findsOne);

    repository.answerConnections([connection('Alpha', 'Beta', 1)]);
    await tester.pump();
    await tester.pump();
    expect(find.semantics.byLabel('Loading destinations'), findsOne);
    semantics.dispose();
  });

  testWidgets('meets the guidelines for size, names and contrast', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpLoaded(tester);
    await search(tester, 'Alpha', 'Gamma');

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();
  });

  group('with large text on a small screen', () {
    void useSmallScreen(WidgetTester tester, Size size) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
    }

    // An overflowing layout fails a test by itself.
    for (final size in const [Size(320, 480), Size(568, 320)]) {
      testWidgets('fits the outcomes of a search at $size', (tester) async {
        useSmallScreen(tester, size);
        await pumpLoaded(tester, failTiles: true);

        await search(tester, 'Alpha', 'Delta');
        expect(find.text('Cheapest route'), findsOneWidget);
        await search(tester, 'Delta', 'Alpha');
        expect(find.textContaining('No route from'), findsOneWidget);
      });

      testWidgets('fits a failure at $size', (tester) async {
        useSmallScreen(tester, size);
        repository = FakeTripRepository();
        await pumpTripPlanner(tester, repository);
        repository.connectionRequests.last.completeError(
          const UnreachableFailure('down'),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Try again'));
        expect(find.text('Try again').hitTestable(), findsOneWidget);
      });
    }

    testWidgets('the map credit covers little of the map', (tester) async {
      useSmallScreen(tester, const Size(320, 480));
      await pumpLoaded(tester);
      await search(tester, 'Alpha', 'Gamma');

      final credit = tester.renderObject<RenderParagraph>(
        find.text('© OpenStreetMap contributors'),
      );
      // The camera leaves 44 pixels free below the lowest marker.
      expect(credit.size.height, lessThanOrEqualTo(38));
    });
  });
}
