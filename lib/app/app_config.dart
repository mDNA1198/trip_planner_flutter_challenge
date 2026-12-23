/// Settings supplied at build time.
///
/// The API address depends on where the app runs: an Android emulator, for
/// example, reaches the host machine through `10.0.2.2`, not `localhost`.
/// It is therefore set per run with `--dart-define=API_BASE_URL=...`.
class AppConfig {
  const AppConfig._({required this.apiBaseUrl});

  factory AppConfig.fromEnvironment() {
    // `String.fromEnvironment` only sees --dart-define values when const.
    return AppConfig.parse(
      const String.fromEnvironment(
        _apiBaseUrlKey,
        defaultValue: 'http://localhost:8000',
      ),
    );
  }

  /// Validates [rawBaseUrl] up front, so a typo is reported as a configuration
  /// mistake instead of surfacing later as a confusing network failure.
  factory AppConfig.parse(String rawBaseUrl) {
    // Without trailing slashes, endpoint paths can be appended predictably.
    final normalised = rawBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(normalised);

    // `localhost:8000` is a valid URI whose scheme is "localhost", so the
    // scheme has to be checked explicitly.
    final isHttp =
        uri != null && (uri.isScheme('http') || uri.isScheme('https'));
    if (!isHttp || uri.host.isEmpty) {
      throw FormatException(
        '$_apiBaseUrlKey must be a full URL such as http://localhost:8000',
        rawBaseUrl,
      );
    }
    return AppConfig._(apiBaseUrl: uri);
  }

  static const _apiBaseUrlKey = 'API_BASE_URL';

  final Uri apiBaseUrl;
}
