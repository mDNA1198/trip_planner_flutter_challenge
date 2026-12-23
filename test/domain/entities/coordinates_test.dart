import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/coordinates.dart';

void main() {
  group('Coordinates', () {
    test('are equal when both values match', () {
      final a = Coordinates(latitude: 51.5, longitude: -0.2);
      final b = Coordinates(latitude: 51.5, longitude: -0.2);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(Coordinates(latitude: 51.5, longitude: 0.2)));
    });

    test('accept the limits of the globe', () {
      expect(() => Coordinates(latitude: -90, longitude: 180), returnsNormally);
    });

    test('are described in latitude, longitude order', () {
      expect(
        '${Coordinates(latitude: 51.5, longitude: -0.2)}',
        'Coordinates(51.5, -0.2)',
      );
    });

    for (final (latitude, longitude) in [
      (90.1, 0.0),
      (-90.1, 0.0),
      (0.0, 180.1),
      (0.0, -180.1),
      (double.nan, 0.0),
      (0.0, double.infinity),
    ]) {
      test('reject $latitude, $longitude', () {
        expect(
          () => Coordinates(latitude: latitude, longitude: longitude),
          throwsArgumentError,
        );
      });
    }
  });
}
