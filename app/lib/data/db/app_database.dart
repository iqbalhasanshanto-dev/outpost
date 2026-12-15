import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'case_dao.dart';
import 'guideline_dao.dart';
import 'sync_queue_dao.dart';

part 'app_database.g.dart';

/// Local SQLite table storing patient triage assessments.
///
/// Matches `Architecture.md` Section 7. Cases are always persisted locally
/// first with `syncStatus = 'pending'` so offline usage never loses data.
class Cases extends Table {
  /// Unique UUID v4 identifier for this triage case.
  TextColumn get id => text()();

  /// UTC timestamp when the triage assessment was completed.
  DateTimeColumn get createdAt => dateTime()();

  /// Patient category key (`myself`, `child`, or `pregnant`).
  TextColumn get forWhom => text()();

  /// JSON-encoded array of selected symptom IDs.
  TextColumn get symptomsJson => text()();

  /// JSON-encoded map of follow-up answers (duration, severity, dangerSigns).
  TextColumn get answersJson => text()();

  /// JSON-encoded array of triggered deterministic red-flag IDs.
  TextColumn get redFlagsJson => text()();

  /// Assigned urgency tier (`emergency`, `seeClinicianToday`, or `homeCare`).
  TextColumn get level => text()();

  /// Plain-language clinical rationale explaining the triage urgency (legacy/sync).
  TextColumn get reason => text()();

  /// English clinical rationale for dynamic locale switching (added in v2).
  TextColumn get reasonEn => text().nullable()();

  /// Bangla clinical rationale for dynamic locale switching (added in v2).
  TextColumn get reasonBn => text().nullable()();

  /// Authoritative WHO guideline source and section citation.
  TextColumn get citation => text()();

  /// Whether uncertainty escalation or ambiguity flagged this case for review.
  BoolColumn get needsReview => boolean().withDefault(const Constant(false))();

  /// Synchronization status (`pending`, `synced`, or `failed`).
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();

  /// Clinician review outcome synced from the web portal (nullable).
  TextColumn get clinicianDecision => text().nullable()();

  /// Optional clinician review note synced from the web portal (nullable).
  TextColumn get clinicianNote => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Pre-chunked WHO clinical guideline passages for offline retrieval.
///
/// Paired with the SQLite FTS5 virtual table `guideline_chunks_fts` for fast
/// offline keyword and MeSH-style symptom search.
class GuidelineChunks extends Table {
  /// Unique identifier for the guideline passage.
  TextColumn get id => text()();

  /// Source document title (e.g., "WHO IMCI Chart Booklet 2024").
  TextColumn get source => text()();

  /// Chapter or section reference within the source document.
  TextColumn get section => text()();

  /// Full guideline passage text (stored in SQLite column `text`).
  TextColumn get chunkText => text().named('text')();

  /// Space- or comma-separated MeSH-style symptom keywords and tags.
  TextColumn get tags => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Cached local healthcare facilities (clinics, hospitals, pharmacies).
class Facilities extends Table {
  /// Unique facility identifier.
  TextColumn get id => text()();

  /// Facility name in Bangla.
  TextColumn get nameBn => text()();

  /// Facility name in English.
  TextColumn get nameEn => text()();

  /// Facility classification (`clinic`, `hospital`, or `pharmacy`).
  TextColumn get type => text()();

  /// Geographic latitude in decimal degrees.
  RealColumn get lat => real()();

  /// Geographic longitude in decimal degrees.
  RealColumn get lon => real()();

  /// Local emergency or reception phone number.
  TextColumn get phone => text()();

  /// Human-readable street/area address (added in v2).
  TextColumn get address => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Outbox queue tracking cases awaiting upload to the FastAPI backend.
class SyncQueueItems extends Table {
  /// Foreign key referencing [Cases.id]; deleted automatically if the case is removed.
  TextColumn get caseId =>
      text().references(Cases, #id, onDelete: KeyAction.cascade)();

  /// Number of failed sync attempts recorded for exponential backoff.
  IntColumn get attempts => integer().withDefault(const Constant(0))();

  /// Most recent error message from a failed sync attempt (nullable).
  TextColumn get lastError => text().nullable()();

  /// UTC timestamp of the last enqueue or retry attempt.
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {caseId};
}

/// Drift SQLite database for Outpost's offline-first triage core.
@DriftDatabase(
  tables: [Cases, GuidelineChunks, Facilities, SyncQueueItems],
  daos: [CaseDao, GuidelineDao, SyncQueueDao],
)
class AppDatabase extends _$AppDatabase {
  /// Opens the persistent on-device SQLite database (or uses [executor] if provided).
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  /// Opens the database with an explicit [QueryExecutor] (e.g., in-memory for tests).
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _createFts5Schema();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(facilities, facilities.address);
            await m.addColumn(cases, cases.reasonEn);
            await m.addColumn(cases, cases.reasonBn);
          }
        },
        beforeOpen: (OpeningDetails details) async {
          // Ensure SQLite enforces foreign key constraints (e.g., cascade deletes).
          await customStatement('PRAGMA foreign_keys = ON');
          // Key-value table for persistent app settings (e.g., backend API URL).
          await customStatement('''
            CREATE TABLE IF NOT EXISTS app_settings (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            );
          ''');
        },
      );

  /// Reads a persisted key-value setting from `app_settings`, or `null`.
  Future<String?> getSetting(String key) async {
    final row = await customSelect(
      'SELECT value FROM app_settings WHERE key = ?',
      variables: [Variable<String>(key)],
    ).getSingleOrNull();
    return row?.read<String>('value');
  }

  /// Persists a key-value setting in `app_settings` (upsert).
  Future<void> setSetting(String key, String value) async {
    await customStatement(
      'INSERT INTO app_settings (key, value) VALUES (?, ?) '
      'ON CONFLICT(key) DO UPDATE SET value = excluded.value',
      [key, value],
    );
  }

  /// Returns the persistent 64-character hex device sync token for `X-Device-Token`,
  /// generating and storing one on first use with `Random.secure()`.
  Future<String> getOrCreateDeviceSyncToken() async {
    const tokenKey = 'device_sync_token';
    final existing = await getSetting(tokenKey);
    if (existing != null && existing.trim().length >= 32) {
      return existing.trim();
    }
    final rng = math.Random.secure();
    final bytes = List<int>.generate(32, (_) => rng.nextInt(256));
    final token = bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    await setSetting(tokenKey, token);
    return token;
  }

  /// Creates the external-content FTS5 virtual table and sync triggers for [GuidelineChunks].
  ///
  /// Keeping `guideline_chunks_fts` synchronized via SQLite triggers guarantees
  /// that inserts, updates, and deletes on `guideline_chunks` are immediately
  /// searchable offline via `MATCH` and `bm25()`.
  Future<void> _createFts5Schema() async {
    await customStatement('''
      CREATE VIRTUAL TABLE IF NOT EXISTS guideline_chunks_fts USING fts5(
        id UNINDEXED,
        source,
        section,
        text,
        tags,
        content='guideline_chunks',
        content_rowid='rowid'
      );
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS guideline_chunks_ai
      AFTER INSERT ON guideline_chunks BEGIN
        INSERT INTO guideline_chunks_fts(rowid, id, source, section, text, tags)
        VALUES (new.rowid, new.id, new.source, new.section, new.text, new.tags);
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS guideline_chunks_ad
      AFTER DELETE ON guideline_chunks BEGIN
        INSERT INTO guideline_chunks_fts(guideline_chunks_fts, rowid, id, source, section, text, tags)
        VALUES ('delete', old.rowid, old.id, old.source, old.section, old.text, old.tags);
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS guideline_chunks_au
      AFTER UPDATE ON guideline_chunks BEGIN
        INSERT INTO guideline_chunks_fts(guideline_chunks_fts, rowid, id, source, section, text, tags)
        VALUES ('delete', old.rowid, old.id, old.source, old.section, old.text, old.tags);
        INSERT INTO guideline_chunks_fts(rowid, id, source, section, text, tags)
        VALUES (new.rowid, new.id, new.source, new.section, new.text, new.tags);
      END;
    ''');
  }

  /// Opens the default SQLite connection via `drift_flutter`.
  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'outpost_db');
  }
}
