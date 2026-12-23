import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/app/app_config.dart';

void main() {
  group('AppConfig', () {
    test('uses the local API when no value is supplied', () {
      expect(
        AppConfig.fromEnvironment().apiBaseUrl,
        Uri.parse('http://localhost:8000'),
      );
    });

    test('accepts a custom host and port', () {
      expect(
        AppConfig.parse('http://10.0.2.2:9000').apiBaseUrl,
        Uri.parse('http://10.0.2.2:9000'),
      );
    });

    test('ignores surrounding spaces and trailing slashes', () {
      expect(
        AppConfig.parse(' http://localhost:8000// ').apiBaseUrl,
        Uri.parse('http://localhost:8000'),
      );
    });

    for (final invalid in ['', 'localhost:8000', 'ftp://host', 'http://']) {
      test('rejects "$invalid" with a message naming the setting', () {
        expect(
          () => AppConfig.parse(invalid),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'message',
              contains('API_BASE_URL'),
            ),
          ),
        );
      });
    }
  });
}
