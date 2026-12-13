import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../../core/constants/api_config.dart';
import '../db/app_database.dart';
import '../repositories/case_repository.dart';
import 'sync_service.dart';

/// Top-level WorkManager callback invoked in a background isolate on Android/iOS.
///
/// Opens a short-lived [AppDatabase] connection, runs [SyncService.syncPendingCases],
/// and closes the database before returning.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    final db = AppDatabase();
    try {
      final savedUrl = await db.getSetting('api_base_url');
      final baseUrl = (savedUrl != null && savedUrl.trim().isNotEmpty)
          ? savedUrl.trim()
          : (inputData?['baseUrl'] as String?) ?? ApiConfig.defaultBaseUrl;
      final caseRepo = CaseRepository(database: db);
      final syncService = SyncService(
        database: db,
        caseRepository: caseRepo,
        baseUrl: baseUrl,
      );
      final result = await syncService.syncPendingCases(force: false);
      return result.isSuccess;
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint('[BackgroundSync] Task "$task" failed: $error');
      }
      return false;
    } finally {
      await db.close();
    }
  });
}

/// Registers periodic and one-off WorkManager background sync tasks on mobile.
abstract final class BackgroundSyncScheduler {
  /// Unique name for the periodic 15-minute sync task.
  static const String periodicTaskName = 'outpost_periodic_sync';

  /// Unique name for an immediate network-constrained one-off sync task.
  static const String oneOffTaskName = 'outpost_one_off_sync';

  /// Initializes WorkManager and registers the periodic background sync task.
  ///
  /// Safely no-ops on web/desktop or in test environments without plugins.
  static Future<void> initialize() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
      return;
    }

    try {
      await Workmanager().initialize(callbackDispatcher);
      await Workmanager().registerPeriodicTask(
        periodicTaskName,
        periodicTaskName,
        frequency: const Duration(minutes: 15),
        constraints: Constraints(
          networkType: NetworkType.connected,
        ),
        existingWorkPolicy: ExistingWorkPolicy.keep,
      );
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint('[BackgroundSync] WorkManager init skipped: $error');
      }
    }
  }

  /// Schedules a one-off background sync when network connectivity is available.
  static Future<void> scheduleOneOffSync({
    String baseUrl = ApiConfig.defaultBaseUrl,
  }) async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
      return;
    }

    try {
      await Workmanager().registerOneOffTask(
        oneOffTaskName,
        oneOffTaskName,
        inputData: <String, Object?>{'baseUrl': baseUrl},
        constraints: Constraints(
          networkType: NetworkType.connected,
        ),
        existingWorkPolicy: ExistingWorkPolicy.replace,
      );
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint('[BackgroundSync] One-off schedule skipped: $error');
      }
    }
  }
}
