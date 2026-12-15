import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/constants/triage_enums.dart';
import '../../core/errors/result.dart';
import '../db/app_database.dart';

/// Repository for seeding and querying offline WHO clinical guideline passages.
///
/// Uses SQLite FTS5 via [GuidelineDao] to retrieve relevant WHO IMCI, MCPC,
/// PEN, ETAT, and Primary Care passages using standardized MeSH-style keywords.
class GuidelineRepository {
  /// Creates a [GuidelineRepository] backed by [AppDatabase].
  GuidelineRepository({
    required AppDatabase database,
    AssetBundle? assetBundle,
  })  : _db = database,
        _assetBundle = assetBundle ?? rootBundle;

  /// Bundled asset path for pre-chunked WHO guideline passages.
  static const String defaultAssetPath = 'assets/guidelines/who_guidelines.json';

  final AppDatabase _db;
  final AssetBundle _assetBundle;

  /// Maps UI symptom identifiers to standardized MeSH-style FTS5 search terms.
  static const Map<String, List<String>> _symptomToMeshTerms = {
    'fever': ['fever', 'meningitis', 'stiff_neck'],
    'cough': ['cough', 'dyspnea', 'pneumonia', 'respiratory'],
    'breathing': ['dyspnea', 'breathing', 'fast_breathing', 'respiratory'],
    'chest_pain': ['chest_pain', 'cardiac', 'dyspnea'],
    'bleeding': ['bleeding', 'uncontrolled_bleeding', 'pregnancy_bleeding'],
    'stomach': ['abdominal_pain', 'diarrhea', 'vomiting'],
    'headache': ['headache', 'preeclampsia', 'stiff_neck'],
    'diarrhea': ['diarrhea', 'vomiting', 'dehydration'],
    'vomiting_diarrhea': ['diarrhea', 'vomiting', 'dehydration'],
    'pregnancy': ['pregnant', 'pregnancy_bleeding', 'preeclampsia'],
    'injury': ['injury', 'trauma', 'wound'],
    'rash': ['rash', 'swelling'],
    'dizziness': ['dizziness', 'fainting', 'unconscious'],
    'other': ['uncertain', 'unclear', 'clinician_today'],
  };

  /// Seeds [who_guidelines.json] into Drift + FTS5 if the table is empty.
  ///
  /// Returns the number of chunks inserted (`0` if already seeded).
  Future<Result<int, Failure>> seedIfEmpty({
    String assetPath = defaultAssetPath,
  }) async {
    try {
      final existingCount = await _db.guidelineDao.countChunks();
      if (existingCount > 0) {
        return const Result<int, Failure>.success(0);
      }

      final rawJson = await _assetBundle.loadString(assetPath);
      return await seedFromJsonString(rawJson);
    } on Object catch (error, stackTrace) {
      _logDebugError('Failed to seed WHO guidelines', error, stackTrace);
      return Result<int, Failure>.failure(
        DatabaseFailure(
          message: 'Could not load offline WHO guidelines.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Parses [rawJson] and upserts guideline chunks into Drift + FTS5.
  ///
  /// Exposed so tests can seed directly from a JSON string or fixture.
  Future<Result<int, Failure>> seedFromJsonString(String rawJson) async {
    if (rawJson.trim().isEmpty) {
      return const Result<int, Failure>.failure(
        ValidationFailure(
          message: 'Guideline JSON payload cannot be empty.',
          field: 'rawJson',
        ),
      );
    }

    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List<dynamic>) {
        return const Result<int, Failure>.failure(
          ValidationFailure(
            message: 'Guideline JSON must be a top-level array.',
            field: 'rawJson',
          ),
        );
      }

      final companions = <GuidelineChunksCompanion>[];
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        final id = (item['id'] as String?)?.trim() ?? '';
        final source = (item['source'] as String?)?.trim() ?? '';
        final section = (item['section'] as String?)?.trim() ?? '';
        final chunkText = (item['text'] as String?)?.trim() ?? '';
        final tags = (item['tags'] as String?)?.trim() ?? '';

        if (id.isEmpty || source.isEmpty || chunkText.isEmpty) {
          continue;
        }

        companions.add(
          GuidelineChunksCompanion.insert(
            id: id,
            source: source,
            section: section,
            chunkText: chunkText,
            tags: tags,
          ),
        );
      }

      await _db.guidelineDao.upsertChunks(companions);
      return Result<int, Failure>.success(companions.length);
    } on Object catch (error, stackTrace) {
      _logDebugError('Failed to parse/upsert WHO guidelines', error, stackTrace);
      return Result<int, Failure>.failure(
        DatabaseFailure(
          message: 'Could not store WHO guideline passages locally.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Searches guideline chunks using raw FTS5 keywords or MeSH tags.
  Future<Result<List<GuidelineChunk>, Failure>> search(
    String query, {
    int limit = 5,
  }) async {
    if (query.trim().isEmpty) {
      return const Result<List<GuidelineChunk>, Failure>.failure(
        ValidationFailure(
          message: 'Search query cannot be empty.',
          field: 'query',
        ),
      );
    }

    try {
      final results = await _db.guidelineDao.searchByKeywords(
        query,
        limit: limit,
      );
      return Result<List<GuidelineChunk>, Failure>.success(results);
    } on Object catch (error, stackTrace) {
      _logDebugError('FTS5 search failed for "$query"', error, stackTrace);
      return Result<List<GuidelineChunk>, Failure>.failure(
        DatabaseFailure(
          message: 'Offline guideline search failed.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Retrieves top matching WHO guideline passages for a triage intake context.
  ///
  /// Expands UI symptom keys and [forWhom] into standardized MeSH-style terms
  /// before querying the FTS5 virtual table.
  Future<Result<List<GuidelineChunk>, Failure>> searchForSymptoms({
    required ForWhom forWhom,
    required Set<String> symptoms,
    Set<String> dangerSigns = const <String>{},
    int limit = 3,
  }) async {
    final searchTerms = <String>{
      switch (forWhom) {
        ForWhom.child => 'child',
        ForWhom.pregnant => 'pregnant',
        ForWhom.myself => 'adult',
      },
    };

    for (final symptom in symptoms) {
      final mapped = _symptomToMeshTerms[symptom];
      if (mapped != null) {
        searchTerms.addAll(mapped);
      } else if (symptom.trim().isNotEmpty) {
        searchTerms.add(symptom.trim());
      }
    }

    for (final sign in dangerSigns) {
      if (sign == 'unsure_danger_signs') {
        searchTerms.addAll(const <String>['uncertain', 'unclear']);
      } else if (sign.trim().isNotEmpty) {
        searchTerms.add(sign.trim());
      }
    }

    if (searchTerms.isEmpty) {
      return const Result<List<GuidelineChunk>, Failure>.success(
        <GuidelineChunk>[],
      );
    }

    return search(searchTerms.join(' '), limit: limit);
  }

  /// Logs technical error details only in debug builds per `rules.md`.
  void _logDebugError(String context, Object error, StackTrace stackTrace) {
    if (kDebugMode) {
      debugPrint('[GuidelineRepository] $context: $error\n$stackTrace');
    }
  }
}
