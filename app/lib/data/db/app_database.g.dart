// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CasesTable extends Cases with TableInfo<$CasesTable, Case> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CasesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _forWhomMeta = const VerificationMeta(
    'forWhom',
  );
  @override
  late final GeneratedColumn<String> forWhom = GeneratedColumn<String>(
    'for_whom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _symptomsJsonMeta = const VerificationMeta(
    'symptomsJson',
  );
  @override
  late final GeneratedColumn<String> symptomsJson = GeneratedColumn<String>(
    'symptoms_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _answersJsonMeta = const VerificationMeta(
    'answersJson',
  );
  @override
  late final GeneratedColumn<String> answersJson = GeneratedColumn<String>(
    'answers_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _redFlagsJsonMeta = const VerificationMeta(
    'redFlagsJson',
  );
  @override
  late final GeneratedColumn<String> redFlagsJson = GeneratedColumn<String>(
    'red_flags_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<String> level = GeneratedColumn<String>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonEnMeta = const VerificationMeta(
    'reasonEn',
  );
  @override
  late final GeneratedColumn<String> reasonEn = GeneratedColumn<String>(
    'reason_en',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reasonBnMeta = const VerificationMeta(
    'reasonBn',
  );
  @override
  late final GeneratedColumn<String> reasonBn = GeneratedColumn<String>(
    'reason_bn',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _citationMeta = const VerificationMeta(
    'citation',
  );
  @override
  late final GeneratedColumn<String> citation = GeneratedColumn<String>(
    'citation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _needsReviewMeta = const VerificationMeta(
    'needsReview',
  );
  @override
  late final GeneratedColumn<bool> needsReview = GeneratedColumn<bool>(
    'needs_review',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("needs_review" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _clinicianDecisionMeta = const VerificationMeta(
    'clinicianDecision',
  );
  @override
  late final GeneratedColumn<String> clinicianDecision =
      GeneratedColumn<String>(
        'clinician_decision',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _clinicianNoteMeta = const VerificationMeta(
    'clinicianNote',
  );
  @override
  late final GeneratedColumn<String> clinicianNote = GeneratedColumn<String>(
    'clinician_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    forWhom,
    symptomsJson,
    answersJson,
    redFlagsJson,
    level,
    reason,
    reasonEn,
    reasonBn,
    citation,
    needsReview,
    syncStatus,
    clinicianDecision,
    clinicianNote,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cases';
  @override
  VerificationContext validateIntegrity(
    Insertable<Case> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('for_whom')) {
      context.handle(
        _forWhomMeta,
        forWhom.isAcceptableOrUnknown(data['for_whom']!, _forWhomMeta),
      );
    } else if (isInserting) {
      context.missing(_forWhomMeta);
    }
    if (data.containsKey('symptoms_json')) {
      context.handle(
        _symptomsJsonMeta,
        symptomsJson.isAcceptableOrUnknown(
          data['symptoms_json']!,
          _symptomsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_symptomsJsonMeta);
    }
    if (data.containsKey('answers_json')) {
      context.handle(
        _answersJsonMeta,
        answersJson.isAcceptableOrUnknown(
          data['answers_json']!,
          _answersJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_answersJsonMeta);
    }
    if (data.containsKey('red_flags_json')) {
      context.handle(
        _redFlagsJsonMeta,
        redFlagsJson.isAcceptableOrUnknown(
          data['red_flags_json']!,
          _redFlagsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_redFlagsJsonMeta);
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    } else if (isInserting) {
      context.missing(_reasonMeta);
    }
    if (data.containsKey('reason_en')) {
      context.handle(
        _reasonEnMeta,
        reasonEn.isAcceptableOrUnknown(data['reason_en']!, _reasonEnMeta),
      );
    }
    if (data.containsKey('reason_bn')) {
      context.handle(
        _reasonBnMeta,
        reasonBn.isAcceptableOrUnknown(data['reason_bn']!, _reasonBnMeta),
      );
    }
    if (data.containsKey('citation')) {
      context.handle(
        _citationMeta,
        citation.isAcceptableOrUnknown(data['citation']!, _citationMeta),
      );
    } else if (isInserting) {
      context.missing(_citationMeta);
    }
    if (data.containsKey('needs_review')) {
      context.handle(
        _needsReviewMeta,
        needsReview.isAcceptableOrUnknown(
          data['needs_review']!,
          _needsReviewMeta,
        ),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('clinician_decision')) {
      context.handle(
        _clinicianDecisionMeta,
        clinicianDecision.isAcceptableOrUnknown(
          data['clinician_decision']!,
          _clinicianDecisionMeta,
        ),
      );
    }
    if (data.containsKey('clinician_note')) {
      context.handle(
        _clinicianNoteMeta,
        clinicianNote.isAcceptableOrUnknown(
          data['clinician_note']!,
          _clinicianNoteMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Case map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Case(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      forWhom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}for_whom'],
      )!,
      symptomsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}symptoms_json'],
      )!,
      answersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answers_json'],
      )!,
      redFlagsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}red_flags_json'],
      )!,
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}level'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      reasonEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason_en'],
      ),
      reasonBn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason_bn'],
      ),
      citation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}citation'],
      )!,
      needsReview: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}needs_review'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      clinicianDecision: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}clinician_decision'],
      ),
      clinicianNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}clinician_note'],
      ),
    );
  }

  @override
  $CasesTable createAlias(String alias) {
    return $CasesTable(attachedDatabase, alias);
  }
}

class Case extends DataClass implements Insertable<Case> {
  /// Unique UUID v4 identifier for this triage case.
  final String id;

  /// UTC timestamp when the triage assessment was completed.
  final DateTime createdAt;

  /// Patient category key (`myself`, `child`, or `pregnant`).
  final String forWhom;

  /// JSON-encoded array of selected symptom IDs.
  final String symptomsJson;

  /// JSON-encoded map of follow-up answers (duration, severity, dangerSigns).
  final String answersJson;

  /// JSON-encoded array of triggered deterministic red-flag IDs.
  final String redFlagsJson;

  /// Assigned urgency tier (`emergency`, `seeClinicianToday`, or `homeCare`).
  final String level;

  /// Plain-language clinical rationale explaining the triage urgency (legacy/sync).
  final String reason;

  /// English clinical rationale for dynamic locale switching (added in v2).
  final String? reasonEn;

  /// Bangla clinical rationale for dynamic locale switching (added in v2).
  final String? reasonBn;

  /// Authoritative WHO guideline source and section citation.
  final String citation;

  /// Whether uncertainty escalation or ambiguity flagged this case for review.
  final bool needsReview;

  /// Synchronization status (`pending`, `synced`, or `failed`).
  final String syncStatus;

  /// Clinician review outcome synced from the web portal (nullable).
  final String? clinicianDecision;

  /// Optional clinician review note synced from the web portal (nullable).
  final String? clinicianNote;
  const Case({
    required this.id,
    required this.createdAt,
    required this.forWhom,
    required this.symptomsJson,
    required this.answersJson,
    required this.redFlagsJson,
    required this.level,
    required this.reason,
    this.reasonEn,
    this.reasonBn,
    required this.citation,
    required this.needsReview,
    required this.syncStatus,
    this.clinicianDecision,
    this.clinicianNote,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['for_whom'] = Variable<String>(forWhom);
    map['symptoms_json'] = Variable<String>(symptomsJson);
    map['answers_json'] = Variable<String>(answersJson);
    map['red_flags_json'] = Variable<String>(redFlagsJson);
    map['level'] = Variable<String>(level);
    map['reason'] = Variable<String>(reason);
    if (!nullToAbsent || reasonEn != null) {
      map['reason_en'] = Variable<String>(reasonEn);
    }
    if (!nullToAbsent || reasonBn != null) {
      map['reason_bn'] = Variable<String>(reasonBn);
    }
    map['citation'] = Variable<String>(citation);
    map['needs_review'] = Variable<bool>(needsReview);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || clinicianDecision != null) {
      map['clinician_decision'] = Variable<String>(clinicianDecision);
    }
    if (!nullToAbsent || clinicianNote != null) {
      map['clinician_note'] = Variable<String>(clinicianNote);
    }
    return map;
  }

  CasesCompanion toCompanion(bool nullToAbsent) {
    return CasesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      forWhom: Value(forWhom),
      symptomsJson: Value(symptomsJson),
      answersJson: Value(answersJson),
      redFlagsJson: Value(redFlagsJson),
      level: Value(level),
      reason: Value(reason),
      reasonEn: reasonEn == null && nullToAbsent
          ? const Value.absent()
          : Value(reasonEn),
      reasonBn: reasonBn == null && nullToAbsent
          ? const Value.absent()
          : Value(reasonBn),
      citation: Value(citation),
      needsReview: Value(needsReview),
      syncStatus: Value(syncStatus),
      clinicianDecision: clinicianDecision == null && nullToAbsent
          ? const Value.absent()
          : Value(clinicianDecision),
      clinicianNote: clinicianNote == null && nullToAbsent
          ? const Value.absent()
          : Value(clinicianNote),
    );
  }

  factory Case.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Case(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      forWhom: serializer.fromJson<String>(json['forWhom']),
      symptomsJson: serializer.fromJson<String>(json['symptomsJson']),
      answersJson: serializer.fromJson<String>(json['answersJson']),
      redFlagsJson: serializer.fromJson<String>(json['redFlagsJson']),
      level: serializer.fromJson<String>(json['level']),
      reason: serializer.fromJson<String>(json['reason']),
      reasonEn: serializer.fromJson<String?>(json['reasonEn']),
      reasonBn: serializer.fromJson<String?>(json['reasonBn']),
      citation: serializer.fromJson<String>(json['citation']),
      needsReview: serializer.fromJson<bool>(json['needsReview']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      clinicianDecision: serializer.fromJson<String?>(
        json['clinicianDecision'],
      ),
      clinicianNote: serializer.fromJson<String?>(json['clinicianNote']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'forWhom': serializer.toJson<String>(forWhom),
      'symptomsJson': serializer.toJson<String>(symptomsJson),
      'answersJson': serializer.toJson<String>(answersJson),
      'redFlagsJson': serializer.toJson<String>(redFlagsJson),
      'level': serializer.toJson<String>(level),
      'reason': serializer.toJson<String>(reason),
      'reasonEn': serializer.toJson<String?>(reasonEn),
      'reasonBn': serializer.toJson<String?>(reasonBn),
      'citation': serializer.toJson<String>(citation),
      'needsReview': serializer.toJson<bool>(needsReview),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'clinicianDecision': serializer.toJson<String?>(clinicianDecision),
      'clinicianNote': serializer.toJson<String?>(clinicianNote),
    };
  }

  Case copyWith({
    String? id,
    DateTime? createdAt,
    String? forWhom,
    String? symptomsJson,
    String? answersJson,
    String? redFlagsJson,
    String? level,
    String? reason,
    Value<String?> reasonEn = const Value.absent(),
    Value<String?> reasonBn = const Value.absent(),
    String? citation,
    bool? needsReview,
    String? syncStatus,
    Value<String?> clinicianDecision = const Value.absent(),
    Value<String?> clinicianNote = const Value.absent(),
  }) => Case(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    forWhom: forWhom ?? this.forWhom,
    symptomsJson: symptomsJson ?? this.symptomsJson,
    answersJson: answersJson ?? this.answersJson,
    redFlagsJson: redFlagsJson ?? this.redFlagsJson,
    level: level ?? this.level,
    reason: reason ?? this.reason,
    reasonEn: reasonEn.present ? reasonEn.value : this.reasonEn,
    reasonBn: reasonBn.present ? reasonBn.value : this.reasonBn,
    citation: citation ?? this.citation,
    needsReview: needsReview ?? this.needsReview,
    syncStatus: syncStatus ?? this.syncStatus,
    clinicianDecision: clinicianDecision.present
        ? clinicianDecision.value
        : this.clinicianDecision,
    clinicianNote: clinicianNote.present
        ? clinicianNote.value
        : this.clinicianNote,
  );
  Case copyWithCompanion(CasesCompanion data) {
    return Case(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      forWhom: data.forWhom.present ? data.forWhom.value : this.forWhom,
      symptomsJson: data.symptomsJson.present
          ? data.symptomsJson.value
          : this.symptomsJson,
      answersJson: data.answersJson.present
          ? data.answersJson.value
          : this.answersJson,
      redFlagsJson: data.redFlagsJson.present
          ? data.redFlagsJson.value
          : this.redFlagsJson,
      level: data.level.present ? data.level.value : this.level,
      reason: data.reason.present ? data.reason.value : this.reason,
      reasonEn: data.reasonEn.present ? data.reasonEn.value : this.reasonEn,
      reasonBn: data.reasonBn.present ? data.reasonBn.value : this.reasonBn,
      citation: data.citation.present ? data.citation.value : this.citation,
      needsReview: data.needsReview.present
          ? data.needsReview.value
          : this.needsReview,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      clinicianDecision: data.clinicianDecision.present
          ? data.clinicianDecision.value
          : this.clinicianDecision,
      clinicianNote: data.clinicianNote.present
          ? data.clinicianNote.value
          : this.clinicianNote,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Case(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('forWhom: $forWhom, ')
          ..write('symptomsJson: $symptomsJson, ')
          ..write('answersJson: $answersJson, ')
          ..write('redFlagsJson: $redFlagsJson, ')
          ..write('level: $level, ')
          ..write('reason: $reason, ')
          ..write('reasonEn: $reasonEn, ')
          ..write('reasonBn: $reasonBn, ')
          ..write('citation: $citation, ')
          ..write('needsReview: $needsReview, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('clinicianDecision: $clinicianDecision, ')
          ..write('clinicianNote: $clinicianNote')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    forWhom,
    symptomsJson,
    answersJson,
    redFlagsJson,
    level,
    reason,
    reasonEn,
    reasonBn,
    citation,
    needsReview,
    syncStatus,
    clinicianDecision,
    clinicianNote,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Case &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.forWhom == this.forWhom &&
          other.symptomsJson == this.symptomsJson &&
          other.answersJson == this.answersJson &&
          other.redFlagsJson == this.redFlagsJson &&
          other.level == this.level &&
          other.reason == this.reason &&
          other.reasonEn == this.reasonEn &&
          other.reasonBn == this.reasonBn &&
          other.citation == this.citation &&
          other.needsReview == this.needsReview &&
          other.syncStatus == this.syncStatus &&
          other.clinicianDecision == this.clinicianDecision &&
          other.clinicianNote == this.clinicianNote);
}

class CasesCompanion extends UpdateCompanion<Case> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> forWhom;
  final Value<String> symptomsJson;
  final Value<String> answersJson;
  final Value<String> redFlagsJson;
  final Value<String> level;
  final Value<String> reason;
  final Value<String?> reasonEn;
  final Value<String?> reasonBn;
  final Value<String> citation;
  final Value<bool> needsReview;
  final Value<String> syncStatus;
  final Value<String?> clinicianDecision;
  final Value<String?> clinicianNote;
  final Value<int> rowid;
  const CasesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.forWhom = const Value.absent(),
    this.symptomsJson = const Value.absent(),
    this.answersJson = const Value.absent(),
    this.redFlagsJson = const Value.absent(),
    this.level = const Value.absent(),
    this.reason = const Value.absent(),
    this.reasonEn = const Value.absent(),
    this.reasonBn = const Value.absent(),
    this.citation = const Value.absent(),
    this.needsReview = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.clinicianDecision = const Value.absent(),
    this.clinicianNote = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CasesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String forWhom,
    required String symptomsJson,
    required String answersJson,
    required String redFlagsJson,
    required String level,
    required String reason,
    this.reasonEn = const Value.absent(),
    this.reasonBn = const Value.absent(),
    required String citation,
    this.needsReview = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.clinicianDecision = const Value.absent(),
    this.clinicianNote = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       forWhom = Value(forWhom),
       symptomsJson = Value(symptomsJson),
       answersJson = Value(answersJson),
       redFlagsJson = Value(redFlagsJson),
       level = Value(level),
       reason = Value(reason),
       citation = Value(citation);
  static Insertable<Case> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? forWhom,
    Expression<String>? symptomsJson,
    Expression<String>? answersJson,
    Expression<String>? redFlagsJson,
    Expression<String>? level,
    Expression<String>? reason,
    Expression<String>? reasonEn,
    Expression<String>? reasonBn,
    Expression<String>? citation,
    Expression<bool>? needsReview,
    Expression<String>? syncStatus,
    Expression<String>? clinicianDecision,
    Expression<String>? clinicianNote,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (forWhom != null) 'for_whom': forWhom,
      if (symptomsJson != null) 'symptoms_json': symptomsJson,
      if (answersJson != null) 'answers_json': answersJson,
      if (redFlagsJson != null) 'red_flags_json': redFlagsJson,
      if (level != null) 'level': level,
      if (reason != null) 'reason': reason,
      if (reasonEn != null) 'reason_en': reasonEn,
      if (reasonBn != null) 'reason_bn': reasonBn,
      if (citation != null) 'citation': citation,
      if (needsReview != null) 'needs_review': needsReview,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (clinicianDecision != null) 'clinician_decision': clinicianDecision,
      if (clinicianNote != null) 'clinician_note': clinicianNote,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CasesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? forWhom,
    Value<String>? symptomsJson,
    Value<String>? answersJson,
    Value<String>? redFlagsJson,
    Value<String>? level,
    Value<String>? reason,
    Value<String?>? reasonEn,
    Value<String?>? reasonBn,
    Value<String>? citation,
    Value<bool>? needsReview,
    Value<String>? syncStatus,
    Value<String?>? clinicianDecision,
    Value<String?>? clinicianNote,
    Value<int>? rowid,
  }) {
    return CasesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      forWhom: forWhom ?? this.forWhom,
      symptomsJson: symptomsJson ?? this.symptomsJson,
      answersJson: answersJson ?? this.answersJson,
      redFlagsJson: redFlagsJson ?? this.redFlagsJson,
      level: level ?? this.level,
      reason: reason ?? this.reason,
      reasonEn: reasonEn ?? this.reasonEn,
      reasonBn: reasonBn ?? this.reasonBn,
      citation: citation ?? this.citation,
      needsReview: needsReview ?? this.needsReview,
      syncStatus: syncStatus ?? this.syncStatus,
      clinicianDecision: clinicianDecision ?? this.clinicianDecision,
      clinicianNote: clinicianNote ?? this.clinicianNote,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (forWhom.present) {
      map['for_whom'] = Variable<String>(forWhom.value);
    }
    if (symptomsJson.present) {
      map['symptoms_json'] = Variable<String>(symptomsJson.value);
    }
    if (answersJson.present) {
      map['answers_json'] = Variable<String>(answersJson.value);
    }
    if (redFlagsJson.present) {
      map['red_flags_json'] = Variable<String>(redFlagsJson.value);
    }
    if (level.present) {
      map['level'] = Variable<String>(level.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (reasonEn.present) {
      map['reason_en'] = Variable<String>(reasonEn.value);
    }
    if (reasonBn.present) {
      map['reason_bn'] = Variable<String>(reasonBn.value);
    }
    if (citation.present) {
      map['citation'] = Variable<String>(citation.value);
    }
    if (needsReview.present) {
      map['needs_review'] = Variable<bool>(needsReview.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (clinicianDecision.present) {
      map['clinician_decision'] = Variable<String>(clinicianDecision.value);
    }
    if (clinicianNote.present) {
      map['clinician_note'] = Variable<String>(clinicianNote.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CasesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('forWhom: $forWhom, ')
          ..write('symptomsJson: $symptomsJson, ')
          ..write('answersJson: $answersJson, ')
          ..write('redFlagsJson: $redFlagsJson, ')
          ..write('level: $level, ')
          ..write('reason: $reason, ')
          ..write('reasonEn: $reasonEn, ')
          ..write('reasonBn: $reasonBn, ')
          ..write('citation: $citation, ')
          ..write('needsReview: $needsReview, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('clinicianDecision: $clinicianDecision, ')
          ..write('clinicianNote: $clinicianNote, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GuidelineChunksTable extends GuidelineChunks
    with TableInfo<$GuidelineChunksTable, GuidelineChunk> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GuidelineChunksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sectionMeta = const VerificationMeta(
    'section',
  );
  @override
  late final GeneratedColumn<String> section = GeneratedColumn<String>(
    'section',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chunkTextMeta = const VerificationMeta(
    'chunkText',
  );
  @override
  late final GeneratedColumn<String> chunkText = GeneratedColumn<String>(
    'text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tagsMeta = const VerificationMeta('tags');
  @override
  late final GeneratedColumn<String> tags = GeneratedColumn<String>(
    'tags',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, source, section, chunkText, tags];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'guideline_chunks';
  @override
  VerificationContext validateIntegrity(
    Insertable<GuidelineChunk> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('section')) {
      context.handle(
        _sectionMeta,
        section.isAcceptableOrUnknown(data['section']!, _sectionMeta),
      );
    } else if (isInserting) {
      context.missing(_sectionMeta);
    }
    if (data.containsKey('text')) {
      context.handle(
        _chunkTextMeta,
        chunkText.isAcceptableOrUnknown(data['text']!, _chunkTextMeta),
      );
    } else if (isInserting) {
      context.missing(_chunkTextMeta);
    }
    if (data.containsKey('tags')) {
      context.handle(
        _tagsMeta,
        tags.isAcceptableOrUnknown(data['tags']!, _tagsMeta),
      );
    } else if (isInserting) {
      context.missing(_tagsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GuidelineChunk map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GuidelineChunk(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      section: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}section'],
      )!,
      chunkText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text'],
      )!,
      tags: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags'],
      )!,
    );
  }

  @override
  $GuidelineChunksTable createAlias(String alias) {
    return $GuidelineChunksTable(attachedDatabase, alias);
  }
}

class GuidelineChunk extends DataClass implements Insertable<GuidelineChunk> {
  /// Unique identifier for the guideline passage.
  final String id;

  /// Source document title (e.g., "WHO IMCI Chart Booklet 2024").
  final String source;

  /// Chapter or section reference within the source document.
  final String section;

  /// Full guideline passage text (stored in SQLite column `text`).
  final String chunkText;

  /// Space- or comma-separated MeSH-style symptom keywords and tags.
  final String tags;
  const GuidelineChunk({
    required this.id,
    required this.source,
    required this.section,
    required this.chunkText,
    required this.tags,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['source'] = Variable<String>(source);
    map['section'] = Variable<String>(section);
    map['text'] = Variable<String>(chunkText);
    map['tags'] = Variable<String>(tags);
    return map;
  }

  GuidelineChunksCompanion toCompanion(bool nullToAbsent) {
    return GuidelineChunksCompanion(
      id: Value(id),
      source: Value(source),
      section: Value(section),
      chunkText: Value(chunkText),
      tags: Value(tags),
    );
  }

  factory GuidelineChunk.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GuidelineChunk(
      id: serializer.fromJson<String>(json['id']),
      source: serializer.fromJson<String>(json['source']),
      section: serializer.fromJson<String>(json['section']),
      chunkText: serializer.fromJson<String>(json['chunkText']),
      tags: serializer.fromJson<String>(json['tags']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'source': serializer.toJson<String>(source),
      'section': serializer.toJson<String>(section),
      'chunkText': serializer.toJson<String>(chunkText),
      'tags': serializer.toJson<String>(tags),
    };
  }

  GuidelineChunk copyWith({
    String? id,
    String? source,
    String? section,
    String? chunkText,
    String? tags,
  }) => GuidelineChunk(
    id: id ?? this.id,
    source: source ?? this.source,
    section: section ?? this.section,
    chunkText: chunkText ?? this.chunkText,
    tags: tags ?? this.tags,
  );
  GuidelineChunk copyWithCompanion(GuidelineChunksCompanion data) {
    return GuidelineChunk(
      id: data.id.present ? data.id.value : this.id,
      source: data.source.present ? data.source.value : this.source,
      section: data.section.present ? data.section.value : this.section,
      chunkText: data.chunkText.present ? data.chunkText.value : this.chunkText,
      tags: data.tags.present ? data.tags.value : this.tags,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GuidelineChunk(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('section: $section, ')
          ..write('chunkText: $chunkText, ')
          ..write('tags: $tags')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, source, section, chunkText, tags);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GuidelineChunk &&
          other.id == this.id &&
          other.source == this.source &&
          other.section == this.section &&
          other.chunkText == this.chunkText &&
          other.tags == this.tags);
}

class GuidelineChunksCompanion extends UpdateCompanion<GuidelineChunk> {
  final Value<String> id;
  final Value<String> source;
  final Value<String> section;
  final Value<String> chunkText;
  final Value<String> tags;
  final Value<int> rowid;
  const GuidelineChunksCompanion({
    this.id = const Value.absent(),
    this.source = const Value.absent(),
    this.section = const Value.absent(),
    this.chunkText = const Value.absent(),
    this.tags = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GuidelineChunksCompanion.insert({
    required String id,
    required String source,
    required String section,
    required String chunkText,
    required String tags,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       source = Value(source),
       section = Value(section),
       chunkText = Value(chunkText),
       tags = Value(tags);
  static Insertable<GuidelineChunk> custom({
    Expression<String>? id,
    Expression<String>? source,
    Expression<String>? section,
    Expression<String>? chunkText,
    Expression<String>? tags,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (source != null) 'source': source,
      if (section != null) 'section': section,
      if (chunkText != null) 'text': chunkText,
      if (tags != null) 'tags': tags,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GuidelineChunksCompanion copyWith({
    Value<String>? id,
    Value<String>? source,
    Value<String>? section,
    Value<String>? chunkText,
    Value<String>? tags,
    Value<int>? rowid,
  }) {
    return GuidelineChunksCompanion(
      id: id ?? this.id,
      source: source ?? this.source,
      section: section ?? this.section,
      chunkText: chunkText ?? this.chunkText,
      tags: tags ?? this.tags,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (section.present) {
      map['section'] = Variable<String>(section.value);
    }
    if (chunkText.present) {
      map['text'] = Variable<String>(chunkText.value);
    }
    if (tags.present) {
      map['tags'] = Variable<String>(tags.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GuidelineChunksCompanion(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('section: $section, ')
          ..write('chunkText: $chunkText, ')
          ..write('tags: $tags, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FacilitiesTable extends Facilities
    with TableInfo<$FacilitiesTable, Facility> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FacilitiesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameBnMeta = const VerificationMeta('nameBn');
  @override
  late final GeneratedColumn<String> nameBn = GeneratedColumn<String>(
    'name_bn',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameEnMeta = const VerificationMeta('nameEn');
  @override
  late final GeneratedColumn<String> nameEn = GeneratedColumn<String>(
    'name_en',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lonMeta = const VerificationMeta('lon');
  @override
  late final GeneratedColumn<double> lon = GeneratedColumn<double>(
    'lon',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    nameBn,
    nameEn,
    type,
    lat,
    lon,
    phone,
    address,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'facilities';
  @override
  VerificationContext validateIntegrity(
    Insertable<Facility> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name_bn')) {
      context.handle(
        _nameBnMeta,
        nameBn.isAcceptableOrUnknown(data['name_bn']!, _nameBnMeta),
      );
    } else if (isInserting) {
      context.missing(_nameBnMeta);
    }
    if (data.containsKey('name_en')) {
      context.handle(
        _nameEnMeta,
        nameEn.isAcceptableOrUnknown(data['name_en']!, _nameEnMeta),
      );
    } else if (isInserting) {
      context.missing(_nameEnMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('lat')) {
      context.handle(
        _latMeta,
        lat.isAcceptableOrUnknown(data['lat']!, _latMeta),
      );
    } else if (isInserting) {
      context.missing(_latMeta);
    }
    if (data.containsKey('lon')) {
      context.handle(
        _lonMeta,
        lon.isAcceptableOrUnknown(data['lon']!, _lonMeta),
      );
    } else if (isInserting) {
      context.missing(_lonMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    } else if (isInserting) {
      context.missing(_phoneMeta);
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Facility map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Facility(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nameBn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_bn'],
      )!,
      nameEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_en'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      lat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lat'],
      )!,
      lon: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lon'],
      )!,
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      )!,
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      )!,
    );
  }

  @override
  $FacilitiesTable createAlias(String alias) {
    return $FacilitiesTable(attachedDatabase, alias);
  }
}

class Facility extends DataClass implements Insertable<Facility> {
  /// Unique facility identifier.
  final String id;

  /// Facility name in Bangla.
  final String nameBn;

  /// Facility name in English.
  final String nameEn;

  /// Facility classification (`clinic`, `hospital`, or `pharmacy`).
  final String type;

  /// Geographic latitude in decimal degrees.
  final double lat;

  /// Geographic longitude in decimal degrees.
  final double lon;

  /// Local emergency or reception phone number.
  final String phone;

  /// Human-readable street/area address (added in v2).
  final String address;
  const Facility({
    required this.id,
    required this.nameBn,
    required this.nameEn,
    required this.type,
    required this.lat,
    required this.lon,
    required this.phone,
    required this.address,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name_bn'] = Variable<String>(nameBn);
    map['name_en'] = Variable<String>(nameEn);
    map['type'] = Variable<String>(type);
    map['lat'] = Variable<double>(lat);
    map['lon'] = Variable<double>(lon);
    map['phone'] = Variable<String>(phone);
    map['address'] = Variable<String>(address);
    return map;
  }

  FacilitiesCompanion toCompanion(bool nullToAbsent) {
    return FacilitiesCompanion(
      id: Value(id),
      nameBn: Value(nameBn),
      nameEn: Value(nameEn),
      type: Value(type),
      lat: Value(lat),
      lon: Value(lon),
      phone: Value(phone),
      address: Value(address),
    );
  }

  factory Facility.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Facility(
      id: serializer.fromJson<String>(json['id']),
      nameBn: serializer.fromJson<String>(json['nameBn']),
      nameEn: serializer.fromJson<String>(json['nameEn']),
      type: serializer.fromJson<String>(json['type']),
      lat: serializer.fromJson<double>(json['lat']),
      lon: serializer.fromJson<double>(json['lon']),
      phone: serializer.fromJson<String>(json['phone']),
      address: serializer.fromJson<String>(json['address']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'nameBn': serializer.toJson<String>(nameBn),
      'nameEn': serializer.toJson<String>(nameEn),
      'type': serializer.toJson<String>(type),
      'lat': serializer.toJson<double>(lat),
      'lon': serializer.toJson<double>(lon),
      'phone': serializer.toJson<String>(phone),
      'address': serializer.toJson<String>(address),
    };
  }

  Facility copyWith({
    String? id,
    String? nameBn,
    String? nameEn,
    String? type,
    double? lat,
    double? lon,
    String? phone,
    String? address,
  }) => Facility(
    id: id ?? this.id,
    nameBn: nameBn ?? this.nameBn,
    nameEn: nameEn ?? this.nameEn,
    type: type ?? this.type,
    lat: lat ?? this.lat,
    lon: lon ?? this.lon,
    phone: phone ?? this.phone,
    address: address ?? this.address,
  );
  Facility copyWithCompanion(FacilitiesCompanion data) {
    return Facility(
      id: data.id.present ? data.id.value : this.id,
      nameBn: data.nameBn.present ? data.nameBn.value : this.nameBn,
      nameEn: data.nameEn.present ? data.nameEn.value : this.nameEn,
      type: data.type.present ? data.type.value : this.type,
      lat: data.lat.present ? data.lat.value : this.lat,
      lon: data.lon.present ? data.lon.value : this.lon,
      phone: data.phone.present ? data.phone.value : this.phone,
      address: data.address.present ? data.address.value : this.address,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Facility(')
          ..write('id: $id, ')
          ..write('nameBn: $nameBn, ')
          ..write('nameEn: $nameEn, ')
          ..write('type: $type, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('phone: $phone, ')
          ..write('address: $address')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, nameBn, nameEn, type, lat, lon, phone, address);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Facility &&
          other.id == this.id &&
          other.nameBn == this.nameBn &&
          other.nameEn == this.nameEn &&
          other.type == this.type &&
          other.lat == this.lat &&
          other.lon == this.lon &&
          other.phone == this.phone &&
          other.address == this.address);
}

class FacilitiesCompanion extends UpdateCompanion<Facility> {
  final Value<String> id;
  final Value<String> nameBn;
  final Value<String> nameEn;
  final Value<String> type;
  final Value<double> lat;
  final Value<double> lon;
  final Value<String> phone;
  final Value<String> address;
  final Value<int> rowid;
  const FacilitiesCompanion({
    this.id = const Value.absent(),
    this.nameBn = const Value.absent(),
    this.nameEn = const Value.absent(),
    this.type = const Value.absent(),
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.phone = const Value.absent(),
    this.address = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FacilitiesCompanion.insert({
    required String id,
    required String nameBn,
    required String nameEn,
    required String type,
    required double lat,
    required double lon,
    required String phone,
    this.address = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nameBn = Value(nameBn),
       nameEn = Value(nameEn),
       type = Value(type),
       lat = Value(lat),
       lon = Value(lon),
       phone = Value(phone);
  static Insertable<Facility> custom({
    Expression<String>? id,
    Expression<String>? nameBn,
    Expression<String>? nameEn,
    Expression<String>? type,
    Expression<double>? lat,
    Expression<double>? lon,
    Expression<String>? phone,
    Expression<String>? address,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nameBn != null) 'name_bn': nameBn,
      if (nameEn != null) 'name_en': nameEn,
      if (type != null) 'type': type,
      if (lat != null) 'lat': lat,
      if (lon != null) 'lon': lon,
      if (phone != null) 'phone': phone,
      if (address != null) 'address': address,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FacilitiesCompanion copyWith({
    Value<String>? id,
    Value<String>? nameBn,
    Value<String>? nameEn,
    Value<String>? type,
    Value<double>? lat,
    Value<double>? lon,
    Value<String>? phone,
    Value<String>? address,
    Value<int>? rowid,
  }) {
    return FacilitiesCompanion(
      id: id ?? this.id,
      nameBn: nameBn ?? this.nameBn,
      nameEn: nameEn ?? this.nameEn,
      type: type ?? this.type,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nameBn.present) {
      map['name_bn'] = Variable<String>(nameBn.value);
    }
    if (nameEn.present) {
      map['name_en'] = Variable<String>(nameEn.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lon.present) {
      map['lon'] = Variable<double>(lon.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FacilitiesCompanion(')
          ..write('id: $id, ')
          ..write('nameBn: $nameBn, ')
          ..write('nameEn: $nameEn, ')
          ..write('type: $type, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('phone: $phone, ')
          ..write('address: $address, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncQueueItemsTable extends SyncQueueItems
    with TableInfo<$SyncQueueItemsTable, SyncQueueItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncQueueItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _caseIdMeta = const VerificationMeta('caseId');
  @override
  late final GeneratedColumn<String> caseId = GeneratedColumn<String>(
    'case_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    caseId,
    attempts,
    lastError,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_queue_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncQueueItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('case_id')) {
      context.handle(
        _caseIdMeta,
        caseId.isAcceptableOrUnknown(data['case_id']!, _caseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_caseIdMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {caseId};
  @override
  SyncQueueItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncQueueItem(
      caseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}case_id'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SyncQueueItemsTable createAlias(String alias) {
    return $SyncQueueItemsTable(attachedDatabase, alias);
  }
}

class SyncQueueItem extends DataClass implements Insertable<SyncQueueItem> {
  /// Foreign key referencing [Cases.id]; deleted automatically if the case is removed.
  final String caseId;

  /// Number of failed sync attempts recorded for exponential backoff.
  final int attempts;

  /// Most recent error message from a failed sync attempt (nullable).
  final String? lastError;

  /// UTC timestamp of the last enqueue or retry attempt.
  final DateTime updatedAt;
  const SyncQueueItem({
    required this.caseId,
    required this.attempts,
    this.lastError,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['case_id'] = Variable<String>(caseId);
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  SyncQueueItemsCompanion toCompanion(bool nullToAbsent) {
    return SyncQueueItemsCompanion(
      caseId: Value(caseId),
      attempts: Value(attempts),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      updatedAt: Value(updatedAt),
    );
  }

  factory SyncQueueItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncQueueItem(
      caseId: serializer.fromJson<String>(json['caseId']),
      attempts: serializer.fromJson<int>(json['attempts']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'caseId': serializer.toJson<String>(caseId),
      'attempts': serializer.toJson<int>(attempts),
      'lastError': serializer.toJson<String?>(lastError),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SyncQueueItem copyWith({
    String? caseId,
    int? attempts,
    Value<String?> lastError = const Value.absent(),
    DateTime? updatedAt,
  }) => SyncQueueItem(
    caseId: caseId ?? this.caseId,
    attempts: attempts ?? this.attempts,
    lastError: lastError.present ? lastError.value : this.lastError,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SyncQueueItem copyWithCompanion(SyncQueueItemsCompanion data) {
    return SyncQueueItem(
      caseId: data.caseId.present ? data.caseId.value : this.caseId,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncQueueItem(')
          ..write('caseId: $caseId, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(caseId, attempts, lastError, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncQueueItem &&
          other.caseId == this.caseId &&
          other.attempts == this.attempts &&
          other.lastError == this.lastError &&
          other.updatedAt == this.updatedAt);
}

class SyncQueueItemsCompanion extends UpdateCompanion<SyncQueueItem> {
  final Value<String> caseId;
  final Value<int> attempts;
  final Value<String?> lastError;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SyncQueueItemsCompanion({
    this.caseId = const Value.absent(),
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncQueueItemsCompanion.insert({
    required String caseId,
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : caseId = Value(caseId),
       updatedAt = Value(updatedAt);
  static Insertable<SyncQueueItem> custom({
    Expression<String>? caseId,
    Expression<int>? attempts,
    Expression<String>? lastError,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (caseId != null) 'case_id': caseId,
      if (attempts != null) 'attempts': attempts,
      if (lastError != null) 'last_error': lastError,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncQueueItemsCompanion copyWith({
    Value<String>? caseId,
    Value<int>? attempts,
    Value<String?>? lastError,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return SyncQueueItemsCompanion(
      caseId: caseId ?? this.caseId,
      attempts: attempts ?? this.attempts,
      lastError: lastError ?? this.lastError,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (caseId.present) {
      map['case_id'] = Variable<String>(caseId.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncQueueItemsCompanion(')
          ..write('caseId: $caseId, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CasesTable cases = $CasesTable(this);
  late final $GuidelineChunksTable guidelineChunks = $GuidelineChunksTable(
    this,
  );
  late final $FacilitiesTable facilities = $FacilitiesTable(this);
  late final $SyncQueueItemsTable syncQueueItems = $SyncQueueItemsTable(this);
  late final CaseDao caseDao = CaseDao(this as AppDatabase);
  late final GuidelineDao guidelineDao = GuidelineDao(this as AppDatabase);
  late final SyncQueueDao syncQueueDao = SyncQueueDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cases,
    guidelineChunks,
    facilities,
    syncQueueItems,
  ];
}

typedef $$CasesTableCreateCompanionBuilder =
    CasesCompanion Function({
      required String id,
      required DateTime createdAt,
      required String forWhom,
      required String symptomsJson,
      required String answersJson,
      required String redFlagsJson,
      required String level,
      required String reason,
      Value<String?> reasonEn,
      Value<String?> reasonBn,
      required String citation,
      Value<bool> needsReview,
      Value<String> syncStatus,
      Value<String?> clinicianDecision,
      Value<String?> clinicianNote,
      Value<int> rowid,
    });
typedef $$CasesTableUpdateCompanionBuilder =
    CasesCompanion Function({
      Value<String> id,
      Value<DateTime> createdAt,
      Value<String> forWhom,
      Value<String> symptomsJson,
      Value<String> answersJson,
      Value<String> redFlagsJson,
      Value<String> level,
      Value<String> reason,
      Value<String?> reasonEn,
      Value<String?> reasonBn,
      Value<String> citation,
      Value<bool> needsReview,
      Value<String> syncStatus,
      Value<String?> clinicianDecision,
      Value<String?> clinicianNote,
      Value<int> rowid,
    });

class $$CasesTableFilterComposer extends Composer<_$AppDatabase, $CasesTable> {
  $$CasesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get forWhom => $composableBuilder(
    column: $table.forWhom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get symptomsJson => $composableBuilder(
    column: $table.symptomsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get answersJson => $composableBuilder(
    column: $table.answersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get redFlagsJson => $composableBuilder(
    column: $table.redFlagsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reasonEn => $composableBuilder(
    column: $table.reasonEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reasonBn => $composableBuilder(
    column: $table.reasonBn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get citation => $composableBuilder(
    column: $table.citation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get needsReview => $composableBuilder(
    column: $table.needsReview,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clinicianDecision => $composableBuilder(
    column: $table.clinicianDecision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clinicianNote => $composableBuilder(
    column: $table.clinicianNote,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CasesTableOrderingComposer
    extends Composer<_$AppDatabase, $CasesTable> {
  $$CasesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get forWhom => $composableBuilder(
    column: $table.forWhom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get symptomsJson => $composableBuilder(
    column: $table.symptomsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get answersJson => $composableBuilder(
    column: $table.answersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get redFlagsJson => $composableBuilder(
    column: $table.redFlagsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reasonEn => $composableBuilder(
    column: $table.reasonEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reasonBn => $composableBuilder(
    column: $table.reasonBn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get citation => $composableBuilder(
    column: $table.citation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get needsReview => $composableBuilder(
    column: $table.needsReview,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clinicianDecision => $composableBuilder(
    column: $table.clinicianDecision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clinicianNote => $composableBuilder(
    column: $table.clinicianNote,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CasesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CasesTable> {
  $$CasesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get forWhom =>
      $composableBuilder(column: $table.forWhom, builder: (column) => column);

  GeneratedColumn<String> get symptomsJson => $composableBuilder(
    column: $table.symptomsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get answersJson => $composableBuilder(
    column: $table.answersJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get redFlagsJson => $composableBuilder(
    column: $table.redFlagsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get reasonEn =>
      $composableBuilder(column: $table.reasonEn, builder: (column) => column);

  GeneratedColumn<String> get reasonBn =>
      $composableBuilder(column: $table.reasonBn, builder: (column) => column);

  GeneratedColumn<String> get citation =>
      $composableBuilder(column: $table.citation, builder: (column) => column);

  GeneratedColumn<bool> get needsReview => $composableBuilder(
    column: $table.needsReview,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get clinicianDecision => $composableBuilder(
    column: $table.clinicianDecision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get clinicianNote => $composableBuilder(
    column: $table.clinicianNote,
    builder: (column) => column,
  );
}

class $$CasesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CasesTable,
          Case,
          $$CasesTableFilterComposer,
          $$CasesTableOrderingComposer,
          $$CasesTableAnnotationComposer,
          $$CasesTableCreateCompanionBuilder,
          $$CasesTableUpdateCompanionBuilder,
          (Case, BaseReferences<_$AppDatabase, $CasesTable, Case>),
          Case,
          PrefetchHooks Function()
        > {
  $$CasesTableTableManager(_$AppDatabase db, $CasesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CasesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CasesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CasesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> forWhom = const Value.absent(),
                Value<String> symptomsJson = const Value.absent(),
                Value<String> answersJson = const Value.absent(),
                Value<String> redFlagsJson = const Value.absent(),
                Value<String> level = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<String?> reasonEn = const Value.absent(),
                Value<String?> reasonBn = const Value.absent(),
                Value<String> citation = const Value.absent(),
                Value<bool> needsReview = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<String?> clinicianDecision = const Value.absent(),
                Value<String?> clinicianNote = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CasesCompanion(
                id: id,
                createdAt: createdAt,
                forWhom: forWhom,
                symptomsJson: symptomsJson,
                answersJson: answersJson,
                redFlagsJson: redFlagsJson,
                level: level,
                reason: reason,
                reasonEn: reasonEn,
                reasonBn: reasonBn,
                citation: citation,
                needsReview: needsReview,
                syncStatus: syncStatus,
                clinicianDecision: clinicianDecision,
                clinicianNote: clinicianNote,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime createdAt,
                required String forWhom,
                required String symptomsJson,
                required String answersJson,
                required String redFlagsJson,
                required String level,
                required String reason,
                Value<String?> reasonEn = const Value.absent(),
                Value<String?> reasonBn = const Value.absent(),
                required String citation,
                Value<bool> needsReview = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<String?> clinicianDecision = const Value.absent(),
                Value<String?> clinicianNote = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CasesCompanion.insert(
                id: id,
                createdAt: createdAt,
                forWhom: forWhom,
                symptomsJson: symptomsJson,
                answersJson: answersJson,
                redFlagsJson: redFlagsJson,
                level: level,
                reason: reason,
                reasonEn: reasonEn,
                reasonBn: reasonBn,
                citation: citation,
                needsReview: needsReview,
                syncStatus: syncStatus,
                clinicianDecision: clinicianDecision,
                clinicianNote: clinicianNote,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CasesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CasesTable,
      Case,
      $$CasesTableFilterComposer,
      $$CasesTableOrderingComposer,
      $$CasesTableAnnotationComposer,
      $$CasesTableCreateCompanionBuilder,
      $$CasesTableUpdateCompanionBuilder,
      (Case, BaseReferences<_$AppDatabase, $CasesTable, Case>),
      Case,
      PrefetchHooks Function()
    >;
typedef $$GuidelineChunksTableCreateCompanionBuilder =
    GuidelineChunksCompanion Function({
      required String id,
      required String source,
      required String section,
      required String chunkText,
      required String tags,
      Value<int> rowid,
    });
typedef $$GuidelineChunksTableUpdateCompanionBuilder =
    GuidelineChunksCompanion Function({
      Value<String> id,
      Value<String> source,
      Value<String> section,
      Value<String> chunkText,
      Value<String> tags,
      Value<int> rowid,
    });

class $$GuidelineChunksTableFilterComposer
    extends Composer<_$AppDatabase, $GuidelineChunksTable> {
  $$GuidelineChunksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get section => $composableBuilder(
    column: $table.section,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chunkText => $composableBuilder(
    column: $table.chunkText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnFilters(column),
  );
}

class $$GuidelineChunksTableOrderingComposer
    extends Composer<_$AppDatabase, $GuidelineChunksTable> {
  $$GuidelineChunksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get section => $composableBuilder(
    column: $table.section,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chunkText => $composableBuilder(
    column: $table.chunkText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GuidelineChunksTableAnnotationComposer
    extends Composer<_$AppDatabase, $GuidelineChunksTable> {
  $$GuidelineChunksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get section =>
      $composableBuilder(column: $table.section, builder: (column) => column);

  GeneratedColumn<String> get chunkText =>
      $composableBuilder(column: $table.chunkText, builder: (column) => column);

  GeneratedColumn<String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => column);
}

class $$GuidelineChunksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GuidelineChunksTable,
          GuidelineChunk,
          $$GuidelineChunksTableFilterComposer,
          $$GuidelineChunksTableOrderingComposer,
          $$GuidelineChunksTableAnnotationComposer,
          $$GuidelineChunksTableCreateCompanionBuilder,
          $$GuidelineChunksTableUpdateCompanionBuilder,
          (
            GuidelineChunk,
            BaseReferences<
              _$AppDatabase,
              $GuidelineChunksTable,
              GuidelineChunk
            >,
          ),
          GuidelineChunk,
          PrefetchHooks Function()
        > {
  $$GuidelineChunksTableTableManager(
    _$AppDatabase db,
    $GuidelineChunksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GuidelineChunksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GuidelineChunksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GuidelineChunksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> section = const Value.absent(),
                Value<String> chunkText = const Value.absent(),
                Value<String> tags = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GuidelineChunksCompanion(
                id: id,
                source: source,
                section: section,
                chunkText: chunkText,
                tags: tags,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String source,
                required String section,
                required String chunkText,
                required String tags,
                Value<int> rowid = const Value.absent(),
              }) => GuidelineChunksCompanion.insert(
                id: id,
                source: source,
                section: section,
                chunkText: chunkText,
                tags: tags,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$GuidelineChunksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GuidelineChunksTable,
      GuidelineChunk,
      $$GuidelineChunksTableFilterComposer,
      $$GuidelineChunksTableOrderingComposer,
      $$GuidelineChunksTableAnnotationComposer,
      $$GuidelineChunksTableCreateCompanionBuilder,
      $$GuidelineChunksTableUpdateCompanionBuilder,
      (
        GuidelineChunk,
        BaseReferences<_$AppDatabase, $GuidelineChunksTable, GuidelineChunk>,
      ),
      GuidelineChunk,
      PrefetchHooks Function()
    >;
typedef $$FacilitiesTableCreateCompanionBuilder =
    FacilitiesCompanion Function({
      required String id,
      required String nameBn,
      required String nameEn,
      required String type,
      required double lat,
      required double lon,
      required String phone,
      Value<String> address,
      Value<int> rowid,
    });
typedef $$FacilitiesTableUpdateCompanionBuilder =
    FacilitiesCompanion Function({
      Value<String> id,
      Value<String> nameBn,
      Value<String> nameEn,
      Value<String> type,
      Value<double> lat,
      Value<double> lon,
      Value<String> phone,
      Value<String> address,
      Value<int> rowid,
    });

class $$FacilitiesTableFilterComposer
    extends Composer<_$AppDatabase, $FacilitiesTable> {
  $$FacilitiesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameBn => $composableBuilder(
    column: $table.nameBn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameEn => $composableBuilder(
    column: $table.nameEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lon => $composableBuilder(
    column: $table.lon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FacilitiesTableOrderingComposer
    extends Composer<_$AppDatabase, $FacilitiesTable> {
  $$FacilitiesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameBn => $composableBuilder(
    column: $table.nameBn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameEn => $composableBuilder(
    column: $table.nameEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lon => $composableBuilder(
    column: $table.lon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FacilitiesTableAnnotationComposer
    extends Composer<_$AppDatabase, $FacilitiesTable> {
  $$FacilitiesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nameBn =>
      $composableBuilder(column: $table.nameBn, builder: (column) => column);

  GeneratedColumn<String> get nameEn =>
      $composableBuilder(column: $table.nameEn, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);
}

class $$FacilitiesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FacilitiesTable,
          Facility,
          $$FacilitiesTableFilterComposer,
          $$FacilitiesTableOrderingComposer,
          $$FacilitiesTableAnnotationComposer,
          $$FacilitiesTableCreateCompanionBuilder,
          $$FacilitiesTableUpdateCompanionBuilder,
          (Facility, BaseReferences<_$AppDatabase, $FacilitiesTable, Facility>),
          Facility,
          PrefetchHooks Function()
        > {
  $$FacilitiesTableTableManager(_$AppDatabase db, $FacilitiesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FacilitiesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FacilitiesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FacilitiesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nameBn = const Value.absent(),
                Value<String> nameEn = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<double> lat = const Value.absent(),
                Value<double> lon = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FacilitiesCompanion(
                id: id,
                nameBn: nameBn,
                nameEn: nameEn,
                type: type,
                lat: lat,
                lon: lon,
                phone: phone,
                address: address,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nameBn,
                required String nameEn,
                required String type,
                required double lat,
                required double lon,
                required String phone,
                Value<String> address = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FacilitiesCompanion.insert(
                id: id,
                nameBn: nameBn,
                nameEn: nameEn,
                type: type,
                lat: lat,
                lon: lon,
                phone: phone,
                address: address,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FacilitiesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FacilitiesTable,
      Facility,
      $$FacilitiesTableFilterComposer,
      $$FacilitiesTableOrderingComposer,
      $$FacilitiesTableAnnotationComposer,
      $$FacilitiesTableCreateCompanionBuilder,
      $$FacilitiesTableUpdateCompanionBuilder,
      (Facility, BaseReferences<_$AppDatabase, $FacilitiesTable, Facility>),
      Facility,
      PrefetchHooks Function()
    >;
typedef $$SyncQueueItemsTableCreateCompanionBuilder =
    SyncQueueItemsCompanion Function({
      required String caseId,
      Value<int> attempts,
      Value<String?> lastError,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$SyncQueueItemsTableUpdateCompanionBuilder =
    SyncQueueItemsCompanion Function({
      Value<String> caseId,
      Value<int> attempts,
      Value<String?> lastError,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$SyncQueueItemsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncQueueItemsTable> {
  $$SyncQueueItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get caseId => $composableBuilder(
    column: $table.caseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncQueueItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncQueueItemsTable> {
  $$SyncQueueItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get caseId => $composableBuilder(
    column: $table.caseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncQueueItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncQueueItemsTable> {
  $$SyncQueueItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get caseId =>
      $composableBuilder(column: $table.caseId, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SyncQueueItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncQueueItemsTable,
          SyncQueueItem,
          $$SyncQueueItemsTableFilterComposer,
          $$SyncQueueItemsTableOrderingComposer,
          $$SyncQueueItemsTableAnnotationComposer,
          $$SyncQueueItemsTableCreateCompanionBuilder,
          $$SyncQueueItemsTableUpdateCompanionBuilder,
          (
            SyncQueueItem,
            BaseReferences<_$AppDatabase, $SyncQueueItemsTable, SyncQueueItem>,
          ),
          SyncQueueItem,
          PrefetchHooks Function()
        > {
  $$SyncQueueItemsTableTableManager(
    _$AppDatabase db,
    $SyncQueueItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncQueueItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncQueueItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncQueueItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> caseId = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncQueueItemsCompanion(
                caseId: caseId,
                attempts: attempts,
                lastError: lastError,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String caseId,
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SyncQueueItemsCompanion.insert(
                caseId: caseId,
                attempts: attempts,
                lastError: lastError,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncQueueItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncQueueItemsTable,
      SyncQueueItem,
      $$SyncQueueItemsTableFilterComposer,
      $$SyncQueueItemsTableOrderingComposer,
      $$SyncQueueItemsTableAnnotationComposer,
      $$SyncQueueItemsTableCreateCompanionBuilder,
      $$SyncQueueItemsTableUpdateCompanionBuilder,
      (
        SyncQueueItem,
        BaseReferences<_$AppDatabase, $SyncQueueItemsTable, SyncQueueItem>,
      ),
      SyncQueueItem,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CasesTableTableManager get cases =>
      $$CasesTableTableManager(_db, _db.cases);
  $$GuidelineChunksTableTableManager get guidelineChunks =>
      $$GuidelineChunksTableTableManager(_db, _db.guidelineChunks);
  $$FacilitiesTableTableManager get facilities =>
      $$FacilitiesTableTableManager(_db, _db.facilities);
  $$SyncQueueItemsTableTableManager get syncQueueItems =>
      $$SyncQueueItemsTableTableManager(_db, _db.syncQueueItems);
}
