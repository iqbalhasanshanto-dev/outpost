/// Backend API configuration for Outpost store-and-forward sync and AI services.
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

  /// Relative path for online retrieval-constrained WHO explanation.
  static const String explainEndpoint = '/explain';

  /// Relative path for online Whisper Bangla audio transcription.
  static const String transcribeEndpoint = '/transcribe';

  /// Short connection timeout so offline attempts fail fast and never hang UI.
  static const Duration connectTimeout = Duration(seconds: 5);

  /// Short receive timeout for fast store-and-forward `/sync` requests.
  static const Duration receiveTimeout = Duration(seconds: 8);

  /// Extended receive timeout for `/explain` (LLM) and `/transcribe` (Whisper).
  static const Duration aiReceiveTimeout = Duration(seconds: 25);
}
