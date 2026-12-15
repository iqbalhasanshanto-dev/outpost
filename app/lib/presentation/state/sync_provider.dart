import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/api_config.dart';
import '../../core/errors/result.dart';
import '../../data/sync/explain_service.dart';
import '../../data/sync/sync_service.dart';
import 'database_provider.dart';

/// Notifier managing the runtime-configurable backend base URL.
///
/// Defaults to [ApiConfig.defaultBaseUrl] (`http://10.0.2.2:8000`), hydrates
/// any saved LAN URL from Drift `app_settings`, and persists updates so both
/// foreground and WorkManager background sync use the saved server URL.
class ApiBaseUrlNotifier extends Notifier<String> {
  static const String _settingKey = 'api_base_url';

  @override
  String build() {
    Future<void>.microtask(_hydrateSavedUrl);
    return ApiConfig.defaultBaseUrl;
  }

  Future<void> _hydrateSavedUrl() async {
    try {
      final db = ref.read(appDatabaseProvider);
      final saved = await db.getSetting(_settingKey);
      if (saved != null && saved.trim().isNotEmpty && saved != state) {
        state = saved.trim();
      }
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint('[ApiBaseUrlNotifier] Could not hydrate saved URL: $error');
      }
    }
  }

  /// Validates and persists the active backend base URL (`http`/`https` with host).
  ///
  /// Returns `true` if valid and applied, or `false` if rejected.
  Future<bool> setBaseUrl(String url) async {
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    final parsed = Uri.tryParse(cleaned);
    final isValid = parsed != null &&
        (parsed.scheme == 'http' || parsed.scheme == 'https') &&
        parsed.host.isNotEmpty;
    if (!isValid) {
      if (kDebugMode) {
        debugPrint('[ApiBaseUrlNotifier] Rejected invalid URL: "$url"');
      }
      return false;
    }
    state = cleaned;
    try {
      await ref.read(appDatabaseProvider).setSetting(_settingKey, cleaned);
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint('[ApiBaseUrlNotifier] Could not persist URL: $error');
      }
    }
    return true;
  }
}

/// Runtime-configurable backend base URL provider.
final apiBaseUrlProvider = NotifierProvider<ApiBaseUrlNotifier, String>(
  ApiBaseUrlNotifier.new,
);

/// Provider supplying the [SyncService] bound to Drift and [apiBaseUrlProvider].
final syncServiceProvider = Provider<SyncService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final caseRepo = ref.watch(caseRepositoryProvider);
  final baseUrl = ref.watch(apiBaseUrlProvider);
  return SyncService(
    database: db,
    caseRepository: caseRepo,
    baseUrl: baseUrl,
  );
});

/// Provider supplying the [ExplainService] for online `/explain` requests.
final explainServiceProvider = Provider<ExplainService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final baseUrl = ref.watch(apiBaseUrlProvider);
  return ExplainService(
    baseUrl: baseUrl,
    deviceTokenProvider: db.getOrCreateDeviceSyncToken,
  );
});

/// UI state representing network connectivity and store-and-forward sync status.
class SyncUiState {
  /// Creates a [SyncUiState].
  const SyncUiState({
    this.isOnline = false,
    this.isSyncing = false,
    this.lastSummary,
    this.lastSyncFailed = false,
    this.lastErrorMessage,
    this.lastSyncedAt,
  });

  /// Whether any non-`none` network interface is currently available.
  final bool isOnline;

  /// Whether a `/sync` request is currently in flight.
  final bool isSyncing;

  /// Outcome summary of the most recent successful sync attempt.
  final SyncSummary? lastSummary;

  /// `true` if the most recent sync attempt failed (cases remain safe locally).
  final bool lastSyncFailed;

  /// Human-readable reason for the last sync failure, if any.
  final String? lastErrorMessage;

  /// Timestamp of the last successful sync.
  final DateTime? lastSyncedAt;

  /// Returns a copy with updated fields.
  SyncUiState copyWith({
    bool? isOnline,
    bool? isSyncing,
    SyncSummary? Function()? lastSummary,
    bool? lastSyncFailed,
    String? Function()? lastErrorMessage,
    DateTime? Function()? lastSyncedAt,
  }) {
    return SyncUiState(
      isOnline: isOnline ?? this.isOnline,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSummary: lastSummary != null ? lastSummary() : this.lastSummary,
      lastSyncFailed: lastSyncFailed ?? this.lastSyncFailed,
      lastErrorMessage: lastErrorMessage != null
          ? lastErrorMessage()
          : this.lastErrorMessage,
      lastSyncedAt: lastSyncedAt != null ? lastSyncedAt() : this.lastSyncedAt,
    );
  }
}

/// Riverpod notifier listening to `connectivity_plus` and coordinating sync.
class SyncNotifier extends Notifier<SyncUiState> {
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  @override
  SyncUiState build() {
    ref.onDispose(() {
      _connectivitySub?.cancel();
    });

    // Defer platform channel subscription so widget tests without mocked
    // connectivity channels never throw during initial build.
    Future<void>.microtask(_initConnectivity);
    return const SyncUiState();
  }

  Future<void> _initConnectivity() async {
    try {
      final connectivity = Connectivity();
      final initial = await connectivity.checkConnectivity();
      final onlineNow = _hasNetwork(initial);
      state = state.copyWith(isOnline: onlineNow);

      _connectivitySub = connectivity.onConnectivityChanged.listen(
        (results) {
          final wasOnline = state.isOnline;
          final isNowOnline = _hasNetwork(results);
          state = state.copyWith(isOnline: isNowOnline);

          // Auto-trigger store-and-forward sync when transitioning back online.
          if (!wasOnline && isNowOnline && !state.isSyncing) {
            syncNow(force: false);
          }
        },
        onError: (Object error) {
          if (kDebugMode) {
            debugPrint('[SyncNotifier] Connectivity stream error: $error');
          }
        },
      );
    } on Object catch (error) {
      // Expected in headless unit/widget test environments without platform channels.
      if (kDebugMode) {
        debugPrint('[SyncNotifier] Connectivity unavailable: $error');
      }
    }
  }

  bool _hasNetwork(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  /// Triggers synchronization against `POST /sync` and returns the [Result].
  ///
  /// Pass `force: true` for manual **Sync Now** taps to bypass backoff.
  Future<Result<SyncSummary, Failure>> syncNow({bool force = true}) async {
    if (state.isSyncing) {
      return const Result<SyncSummary, Failure>.success(
        SyncSummary(uploadedCount: 0, decisionsUpdatedCount: 0),
      );
    }

    state = state.copyWith(
      isSyncing: true,
      lastSyncFailed: false,
      lastErrorMessage: () => null,
    );

    final service = ref.read(syncServiceProvider);
    final result = await service.syncPendingCases(force: force);

    result.fold(
      onSuccess: (summary) {
        state = state.copyWith(
          isSyncing: false,
          lastSyncFailed: false,
          lastErrorMessage: () => null,
          lastSummary: () => summary,
          lastSyncedAt: () => DateTime.now(),
        );
      },
      onFailure: (failure) {
        state = state.copyWith(
          isSyncing: false,
          lastSyncFailed: true,
          lastErrorMessage: () => failure.message,
        );
      },
    );

    return result;
  }
}

/// Global Riverpod provider for connectivity and store-and-forward sync state.
final syncProvider = NotifierProvider<SyncNotifier, SyncUiState>(
  SyncNotifier.new,
);
