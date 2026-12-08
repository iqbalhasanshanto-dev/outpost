import 'package:drift/drift.dart';

import 'app_database.dart';

part 'sync_queue_dao.g.dart';

/// Data Access Object for managing the offline [SyncQueueItems] outbox.
@DriftAccessor(tables: [SyncQueueItems])
class SyncQueueDao extends DatabaseAccessor<AppDatabase>
    with _$SyncQueueDaoMixin {
  /// Creates a [SyncQueueDao] bound to [attachedDatabase].
  SyncQueueDao(super.attachedDatabase);

  /// Enqueues [caseId] for upload to the backend, or resets its retry state.
  Future<void> enqueueCase(String caseId) {
    return into(syncQueueItems).insertOnConflictUpdate(
      SyncQueueItemsCompanion.insert(
        caseId: caseId,
        attempts: const Value(0),
        lastError: const Value(null),
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  /// Returns all queued sync items ordered by oldest [updatedAt] first.
  Future<List<SyncQueueItem>> getPendingItems() {
    return (select(syncQueueItems)
          ..orderBy([(t) => OrderingTerm.asc(t.updatedAt)]))
        .get();
  }

  /// Increments the attempt counter and records [error] after a failed sync.
  ///
  /// Never deletes the queued item or the underlying local case.
  Future<void> recordFailure({
    required String caseId,
    required String error,
  }) async {
    final existing = await (select(syncQueueItems)
          ..where((t) => t.caseId.equals(caseId)))
        .getSingleOrNull();

    final nextAttempts = (existing?.attempts ?? 0) + 1;
    await into(syncQueueItems).insertOnConflictUpdate(
      SyncQueueItemsCompanion.insert(
        caseId: caseId,
        attempts: Value(nextAttempts),
        lastError: Value(error),
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  /// Removes [caseId] from the sync queue after successful server acknowledgment.
  Future<int> removeItem(String caseId) {
    return (delete(syncQueueItems)..where((t) => t.caseId.equals(caseId))).go();
  }

  /// Returns the number of cases currently waiting in the sync queue.
  Future<int> pendingCount() async {
    final row = await customSelect(
      'SELECT COUNT(*) AS total FROM sync_queue_items',
      readsFrom: {syncQueueItems},
    ).getSingle();
    return row.read<int>('total');
  }
}
