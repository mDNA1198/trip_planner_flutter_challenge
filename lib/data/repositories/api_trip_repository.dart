import '../../domain/entities/city.dart';
import '../../domain/entities/connection.dart';
import '../../domain/repositories/loaded_records.dart';
import '../../domain/repositories/trip_data_failure.dart';
import '../../domain/repositories/trip_repository.dart';
import '../api/api_client.dart';
import '../models/city_parser.dart';
import '../models/connection_parser.dart';

/// Loads travel data from the Connections API.
class ApiTripRepository implements TripRepository {
  const ApiTripRepository(this._api);

  final ApiClient _api;

  @override
  Future<LoadedRecords<Connection>> fetchConnections() =>
      _load('/connections', parseConnections);

  @override
  Future<LoadedRecords<City>> fetchCities() => _load(
    '/cities',
    (json) => parseCities(json, resolveImageUrl: _api.resolveUrl),
  );

  Future<LoadedRecords<T>> _load<T>(
    String path,
    LoadedRecords<T> Function(Object? json) parse,
  ) async {
    final json = await _api.getJson(path);
    try {
      return parse(json);
    } on FormatException catch (error) {
      throw InvalidDataFailure('GET $path: ${error.message}');
    }
  }
}
