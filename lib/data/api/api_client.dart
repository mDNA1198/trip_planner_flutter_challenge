import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/repositories/trip_data_failure.dart';

/// Reads JSON from the API and reports every problem as a [TripDataFailure].
///
/// It is the only class that knows the base URL, so endpoints and images are
/// always resolved in the same way.
class ApiClient {
  ApiClient({
    required this._httpClient,
    required this._baseUrl,
    this._timeout = const Duration(seconds: 10),
  });

  final http.Client _httpClient;
  final Uri _baseUrl;
  final Duration _timeout;

  /// Returns the decoded body of a GET request to [path], such as `/cities`.
  Future<Object?> getJson(String path) async {
    final url = _belowBaseUrl(Uri(path: path));
    final response = await _get(url);

    if (response.statusCode != 200) {
      throw ServerFailure('GET $url: status ${response.statusCode}');
    }
    try {
      // `response.body` guesses the encoding from the headers and can fall
      // back to Latin-1, which garbles city names. JSON is always UTF-8.
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException catch (error) {
      throw InvalidDataFailure('GET $url: ${error.message}');
    }
  }

  /// Turns an address supplied by the API into an absolute web address, or
  /// returns null if that is not possible.
  Uri? resolveUrl(String reference) {
    final uri = Uri.tryParse(reference.trim());
    if (uri == null || uri.toString().isEmpty) return null;

    final resolved = uri.hasScheme || uri.hasAuthority
        ? _baseUrl.resolveUri(uri)
        : _belowBaseUrl(uri);
    final isWebAddress =
        (resolved.isScheme('http') || resolved.isScheme('https')) &&
        resolved.host.isNotEmpty;
    return isWebAddress ? resolved : null;
  }

  Future<http.Response> _get(Uri url) async {
    try {
      return await _httpClient.get(url).timeout(_timeout);
    } on TimeoutException {
      throw TimeoutFailure('GET $url: no answer within $_timeout');
    } on Exception catch (error) {
      // Not only ClientException: package:http lets some errors through as
      // they are, such as a failed TLS handshake.
      throw UnreachableFailure('GET $url: $error');
    }
  }

  /// Appends [reference] to the base URL, keeping any path the base URL has.
  /// Standard resolution would drop that path for a leading slash.
  Uri _belowBaseUrl(Uri reference) {
    final directory = _baseUrl.replace(path: '${_baseUrl.path}/');
    final relativePath = reference.path.replaceFirst(RegExp('^/+'), '');
    return directory.resolveUri(reference.replace(path: relativePath));
  }
}
