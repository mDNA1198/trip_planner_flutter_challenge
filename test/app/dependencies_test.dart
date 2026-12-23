import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/app/app_config.dart';
import 'package:trip_planner_flutter_challenge/app/dependencies.dart';

void main() {
  // A real server on this computer, because the point is that the configured
  // address reaches the network through the real HTTP client.
  test('the repository loads from the configured address', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final requestedPaths = <String>[];
    server.listen((request) {
      requestedPaths.add(request.uri.path);
      request.response
        ..write(
          jsonEncode({
            'cities': [
              {'name': 'Alpha', 'imageUrl': '/alpha.svg'},
            ],
          }),
        )
        ..close();
    });
    final baseUrl = 'http://${server.address.host}:${server.port}/api';

    final repository = createTripRepository(AppConfig.parse(baseUrl));
    final cities = await repository.fetchCities();

    expect(requestedPaths, ['/api/cities']);
    expect(cities.records.single.name, 'Alpha');
    expect(cities.records.single.imageUrl, Uri.parse('$baseUrl/alpha.svg'));
  });
}
