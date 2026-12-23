import '../entities/city.dart';
import '../entities/connection.dart';
import 'loaded_records.dart';

/// Source of the travel data.
///
/// The two requests are separate, and fail separately, because searching only
/// needs connections. Missing city images must not prevent it.
abstract interface class TripRepository {
  /// Throws a `TripDataFailure` if the connections cannot be loaded.
  Future<LoadedRecords<Connection>> fetchConnections();

  /// Throws a `TripDataFailure` if the cities cannot be loaded.
  Future<LoadedRecords<City>> fetchCities();
}
