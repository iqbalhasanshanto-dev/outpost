import 'package:drift/drift.dart';

import 'app_database.dart';

part 'guideline_dao.g.dart';

/// Data Access Object for WHO [GuidelineChunks] and offline FTS5 search.
@DriftAccessor(tables: [GuidelineChunks])
class GuidelineDao extends DatabaseAccessor<AppDatabase>
    with _$GuidelineDaoMixin {
  /// Creates a [GuidelineDao] bound to [attachedDatabase].
  GuidelineDao(super.attachedDatabase);

  /// Inserts or updates a batch of pre-chunked guideline passages.
  ///
  /// The SQLite triggers defined in [AppDatabase] automatically keep
  /// `guideline_chunks_fts` synchronized on every insert or update.
  Future<void> upsertChunks(List<GuidelineChunksCompanion> entries) async {
    if (entries.isEmpty) return;
    await batch((Batch b) {
      b.insertAllOnConflictUpdate(guidelineChunks, entries);
    });
  }

  /// Returns the total number of guideline chunks stored locally.
  Future<int> countChunks() async {
    final row = await customSelect(
      'SELECT COUNT(*) AS total FROM guideline_chunks',
      readsFrom: {guidelineChunks},
    ).getSingle();
    return row.read<int>('total');
  }

  /// Searches guideline chunks offline using SQLite FTS5 BM25 ranking.
  ///
  /// Supports keyword and MeSH-style tag queries. Returns at most [limit]
  /// passages ordered by relevance, or an empty list if [query] has no
  /// searchable tokens.
  Future<List<GuidelineChunk>> searchByKeywords(
    String query, {
    int limit = 5,
  }) async {
    final ftsQuery = _buildSafeFtsQuery(query);
    if (ftsQuery == null || limit <= 0) {
      return const <GuidelineChunk>[];
    }

    final rows = await customSelect(
      '''
      SELECT gc.*
      FROM guideline_chunks gc
      INNER JOIN guideline_chunks_fts fts ON fts.rowid = gc.rowid
      WHERE guideline_chunks_fts MATCH ?
      ORDER BY bm25(guideline_chunks_fts)
      LIMIT ?
      ''',
      variables: <Variable<Object>>[
        Variable.withString(ftsQuery),
        Variable.withInt(limit),
      ],
      readsFrom: <ResultSetImplementation<HasResultSet, dynamic>>{
        guidelineChunks,
      },
    ).get();

    return Future.wait(rows.map(guidelineChunks.mapFromRow));
  }

  /// Returns all guideline chunks belonging to a specific [source] document.
  Future<List<GuidelineChunk>> getChunksBySource(String source) {
    return (select(guidelineChunks)
          ..where((t) => t.source.equals(source)))
        .get();
  }

  /// Converts arbitrary input text into a safe FTS5 `MATCH` expression.
  ///
  /// Strips FTS5 operators and punctuation, then joins prefix-matched tokens
  /// with `OR` so partial symptom/MeSH terms never raise a syntax error.
  String? _buildSafeFtsQuery(String rawQuery) {
    final sanitized = rawQuery
        .replaceAll(RegExp(r'["\x27*:()\-^+]'), ' ')
        .trim();
    if (sanitized.isEmpty) return null;

    final tokens = sanitized
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .map((token) => '"$token"*')
        .toList();

    if (tokens.isEmpty) return null;
    return tokens.join(' OR ');
  }
}
