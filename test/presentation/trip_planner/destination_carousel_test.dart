import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/city.dart';
import 'package:trip_planner_flutter_challenge/domain/repositories/loaded_records.dart';
import 'package:trip_planner_flutter_challenge/domain/repositories/trip_data_failure.dart';
import 'package:trip_planner_flutter_challenge/presentation/trip_planner/destination_carousel.dart';
import 'package:trip_planner_flutter_challenge/presentation/trip_planner/trip_planner_cubit.dart';
import 'package:trip_planner_flutter_challenge/presentation/trip_planner/trip_planner_state.dart';

import '../../support/connections.dart';
import '../../support/fake_trip_repository.dart';
import '../../support/trip_planner_harness.dart';

const _svg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 12 8">'
    '<rect width="12" height="8" fill="#123456"/></svg>';

void main() {
  late FakeTripRepository repository;
  late TripPlannerCubit cubit;

  setUp(() => repository = FakeTripRepository());

  /// Alpha is the only city without an incoming connection.
  Future<void> pumpLoaded(WidgetTester tester) async {
    cubit = await pumpTripPlanner(tester, repository);
    repository.answerConnections([
      connection('Alpha', 'Beta', 1),
      connection('Alpha', 'Gamma', 1),
      connection('Alpha', 'Delta', 1),
      connection('Alpha', 'Epsilon', 1),
      connection('Alpha', 'Zeta', 1),
    ]);
    await tester.pump();
    await tester.pump();
  }

  final placeholder = find.byIcon(Icons.location_city);

  testWidgets('shows reachable cities, with a placeholder without image', (
    tester,
  ) async {
    await pumpLoaded(tester);
    repository.answerCities(['Alpha', 'Beta']);
    await tester.pumpAndSettle();

    expect(find.text('Beta'), findsOneWidget);
    expect(find.text('Alpha'), findsNothing);
    expect(placeholder, findsOneWidget);
  });

  testWidgets('leaves out the chosen departure', (tester) async {
    await pumpLoaded(tester);
    repository.answerCities(['Beta', 'Gamma']);
    await tester.pumpAndSettle();
    // The names also appear in the fields, so only the cards are searched.
    Finder card(String city) => find.descendant(
      of: find.byType(DestinationCarousel),
      matching: find.text(city),
    );

    await enterCity(tester, 'From', 'Beta');
    expect(card('Beta'), findsNothing);
    expect(card('Gamma'), findsOneWidget);

    await enterCity(tester, 'From', 'Gamma');
    expect(card('Beta'), findsOneWidget);
    expect(card('Gamma'), findsNothing);

    await enterCity(tester, 'From', '');
    expect(card('Beta'), findsOneWidget);
    expect(card('Gamma'), findsOneWidget);
  });

  testWidgets('can be swiped to further cities', (tester) async {
    await pumpLoaded(tester);
    repository.answerCities(['Beta', 'Gamma', 'Delta', 'Epsilon', 'Zeta']);
    await tester.pumpAndSettle();
    expect(find.text('Zeta').hitTestable(), findsNothing);

    await tester.drag(find.text('Beta'), const Offset(-1500, 0));
    await tester.pumpAndSettle();

    expect(find.text('Zeta').hitTestable(), findsOneWidget);
  });

  testWidgets('tapping a city fills the destination without searching', (
    tester,
  ) async {
    await pumpLoaded(tester);
    repository.answerCities(['Beta', 'Gamma']);
    await tester.pumpAndSettle();
    await enterCity(tester, 'From', 'Alpha');

    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(cityField('To')).controller!.text, 'Beta');
    expect(cubit.state, isA<TripPlannerReady>());
  });

  testWidgets('shows progress while the cities load', (tester) async {
    await pumpLoaded(tester);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(cityField('From'), findsOneWidget);
  });

  testWidgets('explains a failure and retries only the cities', (tester) async {
    await pumpLoaded(tester);
    repository.cityRequests.last.completeError(const ServerFailure('x'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Destinations can’t be shown'), findsOneWidget);
    expect(cityField('From'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    repository.answerCities(['Beta']);
    await tester.pumpAndSettle();

    expect(find.text('Beta'), findsOneWidget);
    expect(repository.connectionRequests, hasLength(1));
  });

  testWidgets('says so when no city matches the connections', (tester) async {
    await pumpLoaded(tester);
    repository.answerCities(['Elsewhere']);
    await tester.pumpAndSettle();

    expect(find.text('No destinations to show'), findsOneWidget);
  });

  group('images', () {
    /// Loads one city whose image request is answered by [answer].
    Future<void> pumpImage(
      WidgetTester tester,
      String url,
      http.Response answer,
    ) async {
      final response = Completer<http.Response>();
      await http.runWithClient(() async {
        await pumpLoaded(tester);
        repository.cityRequests.last.complete(
          LoadedRecords([City(name: 'Beta', imageUrl: Uri.parse(url))]),
        );
        await tester.pump();
        await tester.pump();
        expect(placeholder, findsOneWidget, reason: 'shown while loading');
        response.complete(answer);
        // Decoding the picture is real asynchronous work.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)),
        );
        await tester.pumpAndSettle();
      }, () => MockClient((_) => response.future));
    }

    testWidgets('are shown when they load', (tester) async {
      await pumpImage(
        tester,
        'http://images.test/good.svg',
        http.Response(_svg, 200),
      );

      expect(find.byType(SvgPicture), findsOneWidget);
      expect(placeholder, findsNothing);
    });

    testWidgets('are replaced if the server has none', (tester) async {
      await pumpImage(
        tester,
        'http://images.test/missing.svg',
        http.Response('not found', 404),
      );

      expect(placeholder, findsOneWidget);
      expect(find.text('Beta'), findsOneWidget);
    });

    testWidgets('are replaced if they are not valid pictures', (tester) async {
      await pumpImage(
        tester,
        'http://images.test/broken.svg',
        http.Response('this is not a picture', 200),
      );

      expect(placeholder, findsOneWidget);
    });
  });
}
