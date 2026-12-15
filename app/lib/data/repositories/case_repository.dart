import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/triage_enums.dart';
import '../../core/errors/result.dart';
import '../../domain/entities/triage_models.dart';
import '../db/app_database.dart';

/// Repository managing offline-first persistence and sync state for triage cases.
///
/// Every method validates inputs at the boundary and returns a typed
/// [Result<T, Failure>] instead of throwing exceptions across layers.
class CaseRepository {
  /// Creates a [CaseRepository] backed by [AppDatabase].
  CaseRepository({
    required AppDatabase database,
    Uuid? uuid,
  })  : _db = database,
        _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  /// Persists a completed triage assessment locally and enqueues it for sync.
  ///
  /// Both the [Cases] insert and [SyncQueueItems] enqueue run inside a single
  /// SQLite transaction so a partial write can never leave an unqueued case.
  Future<Result<Case, Failure>> saveCase({
    required ForWhom forWhom,
    required List<String> symptoms,
    required FollowUpAnswers answers,
    required List<String> redFlags,
    required TriageResult triageResult,
    bool isBangla = true,
  }) async {
    // Validate inputs at the repository boundary.
    if (symptoms.isEmpty &&
        redFlags.isEmpty &&
        !triageResult.needsClinicianReview) {
      return const Result<Case, Failure>.failure(
        ValidationFailure(
          message: 'At least one symptom or red flag is required to save a case.',
          field: 'symptoms',
        ),
      );
    }

    final reason =
        isBangla ? triageResult.reasonBn.trim() : triageResult.reasonEn.trim();
    if (reason.isEmpty) {
      return const Result<Case, Failure>.failure(
        ValidationFailure(
          message: 'Triage reason cannot be empty.',
          field: 'reason',
        ),
      );
    }

    final citation =
        '${triageResult.guidelineSource.trim()} — ${triageResult.sectionCitation.trim()}';
    if (triageResult.guidelineSource.trim().isEmpty ||
        triageResult.sectionCitation.trim().isEmpty) {
      return const Result<Case, Failure>.failure(
        ValidationFailure(
          message: 'Guideline citation is required for every triage case.',
          field: 'citation',
        ),
      );
    }

    try {
      final id = _uuid.v4();
      final now = DateTime.now().toUtc();
      final answersMap = <String, Object?>{
        'duration': answers.duration.key,
        'severity': answers.severity.key,
        'dangerSigns': answers.dangerSigns.toList(),
        'isYoungInfant': answers.isYoungInfant,
      };

      final companion = CasesCompanion.insert(
        id: id,
        createdAt: now,
        forWhom: forWhom.name,
        symptomsJson: jsonEncode(symptoms),
        answersJson: jsonEncode(answersMap),
        redFlagsJson: jsonEncode(redFlags),
        level: triageResult.level.name,
        reason: reason,
        reasonEn: Value(triageResult.reasonEn.trim()),
        reasonBn: Value(triageResult.reasonBn.trim()),
        citation: citation,
        needsReview: Value(triageResult.needsClinicianReview),
        syncStatus: Value(SyncStatus.pending.key),
      );

      final savedCase = await _db.transaction<Case>(() async {
        await _db.caseDao.upsertCase(companion);
        await _db.syncQueueDao.enqueueCase(id);
        final fetched = await _db.caseDao.getCaseById(id);
        if (fetched == null) {
          throw StateError('Inserted case $id could not be read back.');
        }
        return fetched;
      });

      return Result<Case, Failure>.success(savedCase);
    } on Object catch (error, stackTrace) {
      _logDebugError('Failed to save triage case', error, stackTrace);
      return Result<Case, Failure>.failure(
        DatabaseFailure(
          message: 'Could not save the triage case locally.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Returns all locally stored triage cases ordered newest-first.
  Future<Result<List<Case>, Failure>> getAllCases() async {
    try {
      final list = await _db.caseDao.getAllCases();
      return Result<List<Case>, Failure>.success(list);
    } on Object catch (error, stackTrace) {
      _logDebugError('Failed to load cases', error, stackTrace);
      return Result<List<Case>, Failure>.failure(
        DatabaseFailure(
          message: 'Could not load saved triage cases.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Watches all locally stored triage cases ordered newest-first.
  Stream<List<Case>> watchAllCases() => _db.caseDao.watchAllCases();

  /// Fetches a single case by [id], returning [ValidationFailure] if [id] is blank.
  Future<Result<Case?, Failure>> getCaseById(String id) async {
    if (id.trim().isEmpty) {
      return const Result<Case?, Failure>.failure(
        ValidationFailure(
          message: 'Case ID cannot be empty.',
          field: 'id',
        ),
      );
    }

    try {
      final item = await _db.caseDao.getCaseById(id);
      return Result<Case?, Failure>.success(item);
    } on Object catch (error, stackTrace) {
      _logDebugError('Failed to fetch case $id', error, stackTrace);
      return Result<Case?, Failure>.failure(
        DatabaseFailure(
          message: 'Could not load the requested triage case.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Returns all cases waiting to be uploaded (`pending` or `failed`).
  Future<Result<List<Case>, Failure>> getPendingSyncCases() async {
    try {
      final pending = await _db.caseDao.getPendingCases();
      return Result<List<Case>, Failure>.success(pending);
    } on Object catch (error, stackTrace) {
      _logDebugError('Failed to load pending sync cases', error, stackTrace);
      return Result<List<Case>, Failure>.failure(
        DatabaseFailure(
          message: 'Could not load cases awaiting sync.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Marks [caseId] as synced and removes it from the local sync outbox.
  Future<Result<void, Failure>> markCaseSynced(String caseId) async {
    if (caseId.trim().isEmpty) {
      return const Result<void, Failure>.failure(
        ValidationFailure(
          message: 'Case ID cannot be empty.',
          field: 'caseId',
        ),
      );
    }

    try {
      final updated = await _db.transaction<int>(() async {
        final rows = await _db.caseDao.updateSyncStatus(
          caseId,
          SyncStatus.synced,
        );
        await _db.syncQueueDao.removeItem(caseId);
        return rows;
      });

      if (updated == 0) {
        return Result<void, Failure>.failure(
          DatabaseFailure(message: 'Case $caseId was not found.'),
        );
      }

      return const Result<void, Failure>.success(null);
    } on Object catch (error, stackTrace) {
      _logDebugError('Failed to mark case $caseId synced', error, stackTrace);
      return Result<void, Failure>.failure(
        DatabaseFailure(
          message: 'Could not update sync status for case.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Records a failed sync attempt without deleting or altering the local case.
  Future<Result<void, Failure>> recordSyncFailure({
    required String caseId,
    required String errorMessage,
  }) async {
    if (caseId.trim().isEmpty) {
      return const Result<void, Failure>.failure(
        ValidationFailure(
          message: 'Case ID cannot be empty.',
          field: 'caseId',
        ),
      );
    }

    try {
      await _db.transaction<void>(() async {
        await _db.caseDao.updateSyncStatus(caseId, SyncStatus.failed);
        await _db.syncQueueDao.recordFailure(
          caseId: caseId,
          error: errorMessage,
        );
      });
      return const Result<void, Failure>.success(null);
    } on Object catch (error, stackTrace) {
      _logDebugError(
        'Failed to record sync failure for $caseId',
        error,
        stackTrace,
      );
      return Result<void, Failure>.failure(
        DatabaseFailure(
          message: 'Could not record sync failure.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Saves a clinician's review decision, optional note, and optional [level].
  Future<Result<void, Failure>> applyClinicianDecision({
    required String caseId,
    required String decision,
    String? note,
    String? level,
  }) async {
    if (caseId.trim().isEmpty || decision.trim().isEmpty) {
      return Result<void, Failure>.failure(
        ValidationFailure(
          message: 'Case ID and clinician decision are required.',
          field: caseId.trim().isEmpty ? 'caseId' : 'decision',
        ),
      );
    }

    try {
      final rows = await _db.caseDao.updateClinicianDecision(
        id: caseId,
        decision: decision.trim(),
        note: note?.trim(),
        level: level?.trim(),
      );

      if (rows == 0) {
        return Result<void, Failure>.failure(
          DatabaseFailure(message: 'Case $caseId was not found.'),
        );
      }

      return const Result<void, Failure>.success(null);
    } on Object catch (error, stackTrace) {
      _logDebugError(
        'Failed to apply clinician decision for $caseId',
        error,
        stackTrace,
      );
      return Result<void, Failure>.failure(
        DatabaseFailure(
          message: 'Could not save clinician decision.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Logs technical error details only in debug builds per `rules.md`.
  void _logDebugError(String context, Object error, StackTrace stackTrace) {
    if (kDebugMode) {
      debugPrint('[CaseRepository] $context: $error\n$stackTrace');
    }
  }
}
