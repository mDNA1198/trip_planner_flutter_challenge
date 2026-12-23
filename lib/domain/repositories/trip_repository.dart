import '../entities/city.dart';
import '../entities/connection.dart';
import 'loaded_records.dart';
import 'trip_data_failure.dart';

/// Source of the travel data.
///
/// The two requests are separate, and fail separately, because searching only
/// needs connections. Missing city images must not prevent it.
///
/// Records that are all invalid are an [InvalidDataFailure], so an empty result
/// always means that the source has none.
abstract interface class TripRepository {
  /// Throws a [TripDataFailure] if the connections cannot be loaded.
  Future<LoadedRecords<Connection>> fetchConnections();

  /// Throws a [TripDataFailure] if the cities cannot be loaded.
  Future<LoadedRecords<City>> fetchCities();
}
