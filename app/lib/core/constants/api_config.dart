/// Backend API configuration for Outpost store-and-forward sync.
///
/// Reads `API_BASE_URL` from `--dart-define=API_BASE_URL=...` at compile time,
/// defaulting to `http://10.0.2.2:8000` (Android emulator host loopback).
/// Physical devices can override this at build time or via Settings.
abstract final class ApiConfig {
  /// Default backend base URL resolved from `--dart-define=API_BASE_URL`.
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  /// Relative path for batch store-and-forward case sync.
  static const String syncEndpoint = '/sync';

  /// Short connection timeout so offline attempts fail fast and never hang UI.
  static const Duration connectTimeout = Duration(seconds: 5);

  /// Short receive timeout for sync responses.
  static const Duration receiveTimeout = Duration(seconds: 8);
}
