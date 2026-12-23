import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trip_planner_flutter_challenge/data/api/api_client.dart';
import 'package:trip_planner_flutter_challenge/domain/repositories/trip_data_failure.dart';

ApiClient _client(
  Future<http.Response> Function(http.Request request) handler, {
  String baseUrl = 'http://api.test:8000',
  Duration timeout = const Duration(seconds: 5),
}) {
  return ApiClient(
    httpClient: MockClient(handler),
    baseUrl: Uri.parse(baseUrl),
    timeout: timeout,
  );
}

void main() {
  group('ApiClient.getJson', () {
    for (final (baseUrl, expected) in [
      ('http://api.test:8000', 'http://api.test:8000/connections'),
      ('http://api.test/v1', 'http://api.test/v1/connections'),
    ]) {
      test('requests a path below $baseUrl', () async {
        late http.Request sent;
        final client = _client((request) async {
          sent = request;
          return http.Response('{}', 200);
        }, baseUrl: baseUrl);

        await client.getJson('/connections');

        expect(sent.method, 'GET');
        expect(sent.url, Uri.parse(expected));
      });
    }

    test('returns the decoded body', () async {
      final client = _client((_) async => http.Response('{"a": [1]}', 200));

      expect(await client.getJson('/any'), {
        'a': [1],
      });
    });

    test('reads the body as UTF-8 when no charset is declared', () async {
      final client = _client(
        (_) async => http.Response.bytes(utf8.encode('{"name": "Åéñ"}'), 200),
      );

      expect(await client.getJson('/any'), {'name': 'Åéñ'});
    });

    for (final statusCode in [204, 404, 500]) {
      test('reports status $statusCode as a server failure', () {
        final client = _client((_) async => http.Response('{}', statusCode));

        expect(
          client.getJson('/any'),
          throwsA(
            isA<ServerFailure>().having(
              (failure) => failure.details,
              'details',
              contains('status $statusCode'),
            ),
          ),
        );
      });
    }

    for (final error in <Exception>[
      http.ClientException('refused'),
      const SocketException('dropped'),
      const HandshakeException('bad certificate'),
    ]) {
      test('reports ${error.runtimeType} as an unreachable server', () {
        final client = _client((_) async => throw error);

        expect(client.getJson('/any'), throwsA(isA<UnreachableFailure>()));
      });
    }

    test('gives up when the server does not answer in time', () {
      final client = _client(
        (_) => Completer<http.Response>().future,
        timeout: const Duration(milliseconds: 10),
      );

      expect(client.getJson('/any'), throwsA(isA<TimeoutFailure>()));
    });

    for (final (description, body) in [
      ('an empty body', <int>[]),
      ('a web page', utf8.encode('<html></html>')),
      ('invalid UTF-8', [0x22, 0xff, 0x22]),
    ]) {
      test('reports $description as invalid data', () {
        final client = _client((_) async => http.Response.bytes(body, 200));

        expect(client.getJson('/any'), throwsA(isA<InvalidDataFailure>()));
      });
    }
  });

  group('ApiClient.resolveUrl', () {
    for (final (baseUrl, reference, expected) in [
      ('http://api.test:8000', '/img/a.svg', 'http://api.test:8000/img/a.svg'),
      ('http://api.test:8000', 'img/a.svg', 'http://api.test:8000/img/a.svg'),
      // The API does not know the path it is published under.
      ('http://api.test/v1', '/img/a.svg', 'http://api.test/v1/img/a.svg'),
      ('http://api.test', '/a.svg?size=2', 'http://api.test/a.svg?size=2'),
      ('http://api.test', '/a b.svg', 'http://api.test/a%20b.svg'),
      ('http://api.test', 'https://cdn.test/a.svg', 'https://cdn.test/a.svg'),
      ('https://api.test/v1', '//cdn.test/a.svg', 'https://cdn.test/a.svg'),
    ]) {
      test('resolves $reference against $baseUrl', () {
        final client = _client(
          (_) async => http.Response('', 200),
          baseUrl: baseUrl,
        );

        expect(client.resolveUrl(reference), Uri.parse(expected));
      });
    }

    for (final unusable in [
      '',
      '  ',
      'file:///a.svg',
      'https://',
      'http://[',
    ]) {
      test('returns null for "$unusable"', () {
        final client = _client((_) async => http.Response('', 200));

        expect(client.resolveUrl(unusable), isNull);
      });
    }
  });
}
