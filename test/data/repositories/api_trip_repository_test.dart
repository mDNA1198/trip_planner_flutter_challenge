import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trip_planner_flutter_challenge/data/api/api_client.dart';
import 'package:trip_planner_flutter_challenge/data/repositories/api_trip_repository.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/city.dart';
import 'package:trip_planner_flutter_challenge/domain/repositories/trip_data_failure.dart';
import 'package:trip_planner_flutter_challenge/domain/repositories/trip_repository.dart';

import '../../support/api_json.dart';

/// Serves [bodies] by path, and answers 500 for every other path.
TripRepository _repository(Map<String, Object?> bodies) {
  return ApiTripRepository(
    ApiClient(
      httpClient: MockClient((request) async {
        final path = request.url.path;
        return bodies.containsKey(path)
            ? http.Response(jsonEncode(bodies[path]), 200)
            : http.Response('{"error": "broken"}', 500);
      }),
      baseUrl: Uri.parse('http://api.test:8000'),
    ),
  );
}

void main() {
  final connections = {
    'connections': [connectionJson(), connectionJson(price: -1)],
  };
  final cities = {
    'cities': [
      {'name': 'Alpha', 'imageUrl': '/img/alpha.svg'},
      {'imageUrl': '/img/nameless.svg'},
    ],
  };

  group('ApiTripRepository', () {
    test('loads connections with the number skipped', () async {
      final result = await _repository({'/connections': connections})
          .fetchConnections();

      expect(result.records.single.from, 'Alpha');
      expect(result.skippedCount, 1);
    });

    test('loads cities with absolute images and the number skipped', () async {
      final result = await _repository({'/cities': cities}).fetchCities();

      expect(result.records, [
        City(
          name: 'Alpha',
          imageUrl: Uri.parse('http://api.test:8000/img/alpha.svg'),
        ),
      ]);
      expect(result.skippedCount, 1);
    });

    test('still loads connections when cities fail', () async {
      final repository = _repository({'/connections': connections});

      await expectLater(
        repository.fetchCities(),
        throwsA(isA<ServerFailure>()),
      );
      expect((await repository.fetchConnections()).records, hasLength(1));
    });

    test('still loads cities when connections fail', () async {
      final repository = _repository({'/cities': cities});

      await expectLater(
        repository.fetchConnections(),
        throwsA(isA<ServerFailure>()),
      );
      expect((await repository.fetchCities()).records, hasLength(1));
    });

    test('reports a list without any valid record as invalid data', () async {
      final repository = _repository({
        '/connections': {
          'connections': [connectionJson(price: -1)],
        },
        '/cities': {
          'cities': [null],
        },
      });

      await expectLater(
        repository.fetchConnections(),
        throwsA(isA<InvalidDataFailure>()),
      );
      await expectLater(
        repository.fetchCities(),
        throwsA(isA<InvalidDataFailure>()),
      );
    });

    test('reports valid JSON of the wrong shape as invalid data', () async {
      final repository = _repository({'/connections': [], '/cities': {}});

      await expectLater(
        repository.fetchConnections(),
        throwsA(isA<InvalidDataFailure>()),
      );
      await expectLater(
        repository.fetchCities(),
        throwsA(isA<InvalidDataFailure>()),
      );
    });
  });
}
