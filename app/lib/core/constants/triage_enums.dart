/// Core enums for the Outpost clinical triage prototype.
///
/// These enums define the target patient category, triage severity levels,
/// sync states, and supported app languages across Phase 1 and beyond.
library;

/// Represents who the intake assessment is being performed for.
///
/// Maps directly to clinical risk stratifications (e.g., pediatric IMCI
/// vs. maternal danger signs vs. general adult red flags).
enum ForWhom {
  /// Intake is for the user themselves (adult/general).
  myself,

  /// Intake is for an infant or young child (triggers IMCI guidelines).
  child,

  /// Intake is for a pregnant woman (triggers maternal obstetric guidelines).
  pregnant,
}

/// Represents the triage urgency determination level.
///
/// The triage pipeline categorizes patients into exactly one of these
/// three deterministic severity tiers.
enum TriageLevel {
  /// Red-flag danger sign detected; requires immediate referral to emergency care.
  emergency,

  /// Moderate urgency or clinical uncertainty; requires clinical evaluation today.
  seeClinicianToday,

  /// Mild/self-limiting symptoms; safe for supportive home care and monitoring.
  homeCare;

  /// Parses a persisted or API string key into [TriageLevel].
  static TriageLevel fromStorage(String? raw) {
    return switch (raw) {
      'emergency' => TriageLevel.emergency,
      'seeClinicianToday' => TriageLevel.seeClinicianToday,
      _ => TriageLevel.homeCare,
    };
  }
}

/// Supported app localization languages.
enum AppLanguage {
  /// Bangla (Bengali) - default language for local field operations.
  bn('bn', 'বাংলা'),

  /// English - alternative language for bilingual display and review.
  en('en', 'English');

  /// Creates an [AppLanguage] with its ISO 639-1 language code and native name.
  const AppLanguage(this.code, this.nativeName);

  /// ISO 639-1 two-letter language code (e.g., 'bn', 'en').
  final String code;

  /// Native display name for the language switcher.
  final String nativeName;
}

/// Synchronization state of a locally persisted triage case.
enum SyncStatus {
  /// Case is saved locally and waiting to be uploaded to the backend.
  pending('pending'),

  /// Case has been successfully uploaded and acknowledged by the server.
  synced('synced'),

  /// Last sync attempt failed; remains queued for retry with backoff.
  failed('failed');

  const SyncStatus(this.key);

  /// Normalized storage key persisted in SQLite.
  final String key;

  /// Parses a persisted string key into [SyncStatus], defaulting to [pending].
  static SyncStatus fromKey(String? key) {
    return switch (key) {
      'synced' => SyncStatus.synced,
      'failed' => SyncStatus.failed,
      _ => SyncStatus.pending,
    };
  }
}
