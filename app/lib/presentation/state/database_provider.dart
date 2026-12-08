import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../data/repositories/case_repository.dart';
import '../../data/repositories/facility_repository.dart';
import '../../data/repositories/guideline_repository.dart';

/// Singleton Drift database provider for the Outpost app.
///
/// Automatically closes the SQLite connection when the provider scope disposes.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Repository provider for offline-first triage case persistence.
final caseRepositoryProvider = Provider<CaseRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return CaseRepository(database: db);
});

/// Repository provider for seeding and searching offline WHO guideline chunks.
final guidelineRepositoryProvider = Provider<GuidelineRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return GuidelineRepository(database: db);
});

/// Repository provider for bundled OpenStreetMap facilities and Haversine sorting.
final facilityRepositoryProvider = Provider<FacilityRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return FacilityRepository(database: db);
});

/// Reactive stream of all locally persisted triage cases ordered newest-first.
final caseHistoryProvider = StreamProvider<List<Case>>((ref) {
  final repo = ref.watch(caseRepositoryProvider);
  return repo.watchAllCases();
});
