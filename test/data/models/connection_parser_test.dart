import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/data/models/connection_parser.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/coordinates.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/price.dart';

import '../../support/api_json.dart';

void main() {
  group('parseConnections', () {
    test('reads every field of a connection', () {
      final result = parseConnections({
        'connections': [connectionJson(price: 220)],
      });

      final connection = result.records.single;
      expect(connection.from, 'Alpha');
      expect(connection.to, 'Beta');
      expect(connection.price, Price.fromAmount(220));
      expect(
        connection.fromCoordinates,
        Coordinates(latitude: 1.5, longitude: 2),
      );
      expect(
        connection.toCoordinates,
        Coordinates(latitude: -3, longitude: -4.5),
      );
      expect(result.skippedCount, 0);
    });

    test('keeps the order and repeated pairs', () {
      final result = parseConnections({
        'connections': [
          connectionJson(price: 30),
          connectionJson(price: 10),
          connectionJson(from: 'Beta', to: 'Alpha', price: 20),
        ],
      });

      expect(result.records.map((connection) => connection.price.cents), [
        3000,
        1000,
        2000,
      ]);
    });

    for (final (price, cents) in [(0, 0), (49.5, 4950), (19.99, 1999)]) {
      test('accepts a price of $price', () {
        final result = parseConnections({
          'connections': [connectionJson(price: price)],
        });

        expect(result.records.single.price.cents, cents);
      });
    }

    test('ignores fields it does not know', () {
      final result = parseConnections({
        'version': 2,
        'connections': [
          {...connectionJson(), 'airline': 'Example Air'},
        ],
      });

      expect(result.records, hasLength(1));
      expect(result.skippedCount, 0);
    });

    test('accepts an empty list', () {
      final result = parseConnections({'connections': []});

      expect(result.records, isEmpty);
      expect(result.skippedCount, 0);
    });

    final invalidRecords = <String, Object?>{
      'null': null,
      'text instead of an object': 'Alpha to Beta',
      'an empty object': <String, Object?>{},
      'no departure': connectionJson()..remove('from'),
      'a numeric departure': connectionJson(from: 1),
      'a blank departure': connectionJson(from: ' '),
      'no destination': connectionJson()..remove('to'),
      'a blank destination': connectionJson(to: ''),
      'no price': connectionJson()..remove('price'),
      'a null price': connectionJson(price: null),
      'a price sent as text': connectionJson(price: '100'),
      'a negative price': connectionJson(price: -1),
      'a price with three decimals': connectionJson(price: 9.999),
      'no coordinates': connectionJson()..remove('coordinates'),
      'coordinates for one city only': connectionJson(toPoint: null),
      'a latitude sent as text': connectionJson(
        fromPoint: {'lat': '1', 'long': 2},
      ),
      'a missing longitude': connectionJson(fromPoint: {'lat': 1}),
      'an out-of-range latitude': connectionJson(
        fromPoint: {'lat': 90.1, 'long': 2},
      ),
      'an out-of-range longitude': connectionJson(
        toPoint: {'lat': 1, 'long': -180.1},
      ),
    };

    invalidRecords.forEach((description, invalid) {
      test('skips and counts a record with $description', () {
        final result = parseConnections({
          'connections': [
            connectionJson(price: 10),
            invalid,
            connectionJson(price: 20),
          ],
        });

        expect(result.records.map((connection) => connection.price.cents), [
          1000,
          2000,
        ]);
        expect(result.skippedCount, 1);
      });
    });

    test('skips a price too large for a double', () {
      // Valid JSON that Dart decodes to infinity.
      final json = jsonEncode({
        'connections': [connectionJson(), connectionJson(price: 12345)],
      }).replaceFirst('12345', '1e999');

      expect(parseConnections(jsonDecode(json)).skippedCount, 1);
    });

    test('accepts an empty list', () {
      expect(parseConnections({'connections': []}).records, isEmpty);
    });

    test('rejects the whole payload when no record is valid', () {
      final payload = {
        'connections': [null, connectionJson(price: -1)],
      };

      expect(() => parseConnections(payload), throwsFormatException);
    });

    for (final payload in <Object?>[
      null,
      'text',
      <Object?>[],
      <String, Object?>{},
      {'connections': null},
      {'connections': <String, Object?>{}},
    ]) {
      test('rejects the whole payload $payload', () {
        expect(() => parseConnections(payload), throwsFormatException);
      });
    }

    test('returns a list that cannot be changed', () {
      final result = parseConnections({
        'connections': [connectionJson()],
      });

      expect(result.records.clear, throwsUnsupportedError);
    });
  });
}
