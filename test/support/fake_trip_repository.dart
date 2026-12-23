import 'dart:async';

import 'package:trip_planner_flutter_challenge/domain/entities/city.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/connection.dart';
import 'package:trip_planner_flutter_challenge/domain/repositories/loaded_records.dart';
import 'package:trip_planner_flutter_challenge/domain/repositories/trip_repository.dart';

/// Answers each request only when the test completes it, so tests control the
/// order in which the two responses arrive.
class FakeTripRepository implements TripRepository {
  final connectionRequests = <Completer<LoadedRecords<Connection>>>[];
  final cityRequests = <Completer<LoadedRecords<City>>>[];

  @override
  Future<LoadedRecords<Connection>> fetchConnections() {
    final request = Completer<LoadedRecords<Connection>>();
    connectionRequests.add(request);
    return request.future;
  }

  @override
  Future<LoadedRecords<City>> fetchCities() {
    final request = Completer<LoadedRecords<City>>();
    cityRequests.add(request);
    return request.future;
  }

  /// Answers the latest connections request.
  void answerConnections(List<Connection> records, {int skippedCount = 0}) =>
      connectionRequests.last.complete(
        LoadedRecords(records, skippedCount: skippedCount),
      );

  /// Answers the latest cities request with cities that have no image.
  void answerCities(List<String> names, {int skippedCount = 0}) =>
      cityRequests.last.complete(
        LoadedRecords([
          for (final name in names) City(name: name),
        ], skippedCount: skippedCount),
      );
}
