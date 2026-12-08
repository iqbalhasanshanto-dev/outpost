import 'package:drift/drift.dart';

import '../../core/constants/triage_enums.dart';
import 'app_database.dart';

part 'case_dao.g.dart';

/// Data Access Object for reading and writing [Cases] in SQLite.
@DriftAccessor(tables: [Cases])
class CaseDao extends DatabaseAccessor<AppDatabase> with _$CaseDaoMixin {
  /// Creates a [CaseDao] bound to [attachedDatabase].
  CaseDao(super.attachedDatabase);

  /// Inserts a new triage case or updates an existing one with the same primary key.
  Future<void> upsertCase(CasesCompanion entry) {
    return into(cases).insertOnConflictUpdate(entry);
  }

  /// Returns all saved triage cases ordered from newest to oldest.
  Future<List<Case>> getAllCases() {
    return (select(cases)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  /// Watches all saved triage cases ordered from newest to oldest.
  Stream<List<Case>> watchAllCases() {
    return (select(cases)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  /// Fetches a single triage case by its UUID [id], or `null` if not found.
  Future<Case?> getCaseById(String id) {
    return (select(cases)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Returns all cases that have not yet been synced (`pending` or `failed`).
  Future<List<Case>> getPendingCases() {
    return (select(cases)
          ..where(
            (t) =>
                t.syncStatus.equals(SyncStatus.pending.key) |
                t.syncStatus.equals(SyncStatus.failed.key),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
  }

  /// Updates the [syncStatus] of the case matching [id].
  ///
  /// Returns the number of affected rows (0 if [id] does not exist).
  Future<int> updateSyncStatus(String id, SyncStatus status) {
    return (update(cases)..where((t) => t.id.equals(id))).write(
      CasesCompanion(syncStatus: Value(status.key)),
    );
  }

  /// Returns IDs of cases already marked `synced` so server reviews can be polled.
  Future<List<String>> getSyncedCaseIds() async {
    final rows = await (select(cases)
          ..where((t) => t.syncStatus.equals(SyncStatus.synced.key)))
        .get();
    return rows.map((row) => row.id).toList();
  }

  /// Stores the clinician's review decision, optional note, and updated [level].
  Future<int> updateClinicianDecision({
    required String id,
    required String decision,
    String? note,
    String? level,
  }) {
    return (update(cases)..where((t) => t.id.equals(id))).write(
      CasesCompanion(
        clinicianDecision: Value(decision),
        clinicianNote: Value(note),
        level: level != null ? Value(level) : const Value.absent(),
        needsReview: const Value(false),
      ),
    );
  }
}
