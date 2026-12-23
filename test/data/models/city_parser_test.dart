import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/data/models/city_parser.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/city.dart';
import 'package:trip_planner_flutter_challenge/domain/repositories/loaded_records.dart';

/// Stands in for the real address rules, which are tested on their own.
Uri? _resolve(String reference) =>
    reference == 'unusable' ? null : Uri.parse('http://images.test/$reference');

LoadedRecords<City> _parse(Object? json) =>
    parseCities(json, resolveImageUrl: _resolve);

void main() {
  group('parseCities', () {
    test('reads the name and resolves the image address', () {
      final result = _parse({
        'cities': [
          {'name': 'Alpha', 'imageUrl': 'alpha.svg'},
          {'name': 'Beta', 'imageUrl': 'beta.svg'},
        ],
      });

      expect(result.records, [
        City(
          name: 'Alpha',
          imageUrl: Uri.parse('http://images.test/alpha.svg'),
        ),
        City(name: 'Beta', imageUrl: Uri.parse('http://images.test/beta.svg')),
      ]);
      expect(result.skippedCount, 0);
    });

    final withoutUsableImage = <String, Map<String, Object?>>{
      'no image': {'name': 'Alpha'},
      'a null image': {'name': 'Alpha', 'imageUrl': null},
      'a numeric image': {'name': 'Alpha', 'imageUrl': 7},
      'an unusable image address': {'name': 'Alpha', 'imageUrl': 'unusable'},
    };

    withoutUsableImage.forEach((description, record) {
      test('keeps a city with $description, without counting it', () {
        final result = _parse({
          'cities': [record],
        });

        expect(result.records, [const City(name: 'Alpha')]);
        expect(result.skippedCount, 0);
      });
    });

    for (final invalid in <Object?>[
      null,
      'Alpha',
      {'imageUrl': 'alpha.svg'},
      {'name': 5, 'imageUrl': 'alpha.svg'},
      {'name': '  ', 'imageUrl': 'alpha.svg'},
    ]) {
      test('skips and counts $invalid', () {
        final result = _parse({
          'cities': [
            invalid,
            {'name': 'Beta'},
          ],
        });

        expect(result.records, [const City(name: 'Beta')]);
        expect(result.skippedCount, 1);
      });
    }

    test('rejects the whole payload when no record is valid', () {
      final payload = {
        'cities': [
          null,
          {'name': ' '},
        ],
      };

      expect(() => _parse(payload), throwsFormatException);
    });

    test('accepts an empty list', () {
      expect(_parse({'cities': []}).records, isEmpty);
    });

    for (final payload in <Object?>[
      null,
      <Object?>[],
      <String, Object?>{},
      {'cities': 'Alpha'},
    ]) {
      test('rejects the whole payload $payload', () {
        expect(() => _parse(payload), throwsFormatException);
      });
    }
  });
}
