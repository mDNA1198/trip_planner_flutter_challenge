import 'package:http/http.dart' as http;

import '../data/api/api_client.dart';
import '../data/repositories/api_trip_repository.dart';
import '../domain/repositories/trip_repository.dart';
import 'app_config.dart';

/// Builds the repository the app runs with. This is the only place that knows
/// where the data comes from.
TripRepository createTripRepository(AppConfig config) {
  return ApiTripRepository(
    ApiClient(httpClient: http.Client(), baseUrl: config.apiBaseUrl),
  );
}
