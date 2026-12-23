import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/city.dart';

void main() {
  group('City', () {
    final image = Uri.parse('http://host/a.svg');

    test('are equal when name and image match', () {
      final a = City(name: 'A', imageUrl: image);
      final b = City(name: 'A', imageUrl: Uri.parse('http://host/a.svg'));

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(City(name: 'B', imageUrl: image)));
      expect(a, isNot(const City(name: 'A')));
    });

    test('may have no image', () {
      expect(const City(name: 'A').imageUrl, isNull);
    });

    test('is described by its name', () {
      expect('${const City(name: 'A')}', 'City(A)');
    });
  });
}
