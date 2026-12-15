import '../entities/triage_models.dart';

/// Maps spoken Bangla and English transcripts to standardized Outpost symptom IDs.
///
/// Implements clause-level splitting, English/Bangla negation filtering, and
/// word-boundary matching so negated symptoms ("No chest pain", "বুকে ব্যথা নেই")
/// and unrelated substrings ("acute", "cold water", "রক্তচাপ") never false-trigger.
abstract final class VoiceSymptomMapper {
  /// Keyword dictionary mapping symptom card IDs to spoken Bangla/English terms.
  static const Map<String, List<String>> _keywordMap = {
    'fever': ['জ্বর', 'গা গরম', 'তাপমাত্রা', 'fever', 'temperature', 'chills'],
    'breathing': [
      'কাশি',
      'শ্বাসকষ্ট',
      'শ্বাস নিতে কষ্ট',
      'দম বন্ধ',
      'গলা ব্যথা',
      'গলাব্যথা',
      'সর্দি',
      'ঠান্ডা',
      'cough',
      'coughing',
      'breathing',
      'shortness of breath',
      'dyspnea',
      'sore throat',
      'throat',
      'common cold',
      'cold and cough',
      'catching a cold',
    ],
    'chest_pain': [
      'বুকে ব্যথা',
      'বুকে চাপ',
      'বুক ব্যথা',
      'chest pain',
      'chest tightness',
      'chest pressure',
    ],
    'bleeding': [
      'রক্তক্ষরণ',
      'রক্তপাত',
      'রক্ত পড়',
      'রক্ত পড়',
      'রক্ত বের',
      'রক্ত বমি',
      'bleeding',
      'blood',
      'hemorrhage',
    ],
    'stomach': [
      'পেটে ব্যথা',
      'পেট ব্যথা',
      'পেট খারাপ',
      'পেটে যন্ত্রণা',
      'stomach',
      'abdominal pain',
      'belly pain',
    ],
    'headache': ['মাথা ব্যথা', 'মাথাব্যথা', 'headache', 'migraine'],
    'diarrhea': [
      'বমি',
      'পাতলা পায়খানা',
      'পাতলা পায়খানা',
      'ডায়রিয়া',
      'ডায়রিয়া',
      'vomit',
      'vomiting',
      'diarrhea',
      'diarrhoea',
    ],
    'pregnancy': [
      'গর্ভ',
      'গর্ভবতী',
      'গর্ভকালীন',
      'pregnant',
      'pregnancy',
    ],
    'injury': [
      'আঘাত',
      'ইনজুরি',
      'কেটে গেছে',
      'হাত কেটে',
      'পা কেটে',
      'কাটা',
      'চোট',
      'পড়ে গেছে',
      'পড়ে গেছে',
      'পড়ে গেছি',
      'পড়ে গেছি',
      'injury',
      'injured',
      'wound',
      'trauma',
      'cut',
    ],
    'dizziness': [
      'মাথা ঘোরা',
      'মাথা ঘুরছে',
      'মাথা ঘুরতেছে',
      'মাথা চক্কর',
      'অজ্ঞান',
      'dizzy',
      'dizziness',
      'vertigo',
      'faint',
      'fainting',
      'lightheaded',
    ],
    'rash': [
      'ফুসকুড়ি',
      'ফুসকুড়ি',
      'চুলকানি',
      'র‍্যাশ',
      'র্যাশ',
      'rash',
      'skin rash',
      'itching',
      'itchy',
      'hives',
    ],
    'other': [
      'দুর্বলতা',
      'গায়ে ব্যথা',
      'গায়ে ব্যথা',
      'অন্যান্য',
      'weakness',
      'body ache',
      'other',
    ],
  };

  static final RegExp _clauseSplitPattern = RegExp(
    r'[.,;!?।]+|\s+(?:but|এবং|কিন্তু|তবে)\s+',
    caseSensitive: false,
  );

  static final RegExp _asciiWordPattern = RegExp(r'^[a-z0-9\s\-]+$');

  static final RegExp _englishNegationBefore = RegExp(
    r"\b(no|not|without|never|denies|none|don't have|doesn't have)\b",
    caseSensitive: false,
  );

  static final RegExp _banglaNegationAfter = RegExp(
    r'(নেই|নাই|না|হয়নি|হয়নি|নয়|নয়)',
  );

  static bool _matchesClause(String clause, String keyword) {
    final bool isAscii = _asciiWordPattern.hasMatch(keyword);
    if (isAscii) {
      final escaped = RegExp.escape(keyword);
      final pattern = RegExp(r'\b' + escaped + r'\b', caseSensitive: false);
      for (final match in pattern.allMatches(clause)) {
        final before = clause.substring(0, match.start);
        final after = clause.substring(match.end);
        if (_englishNegationBefore.hasMatch(before)) continue;
        if (_banglaNegationAfter.hasMatch(after)) continue;
        return true;
      }
      return false;
    }

    int startIndex = 0;
    while (true) {
      final idx = clause.indexOf(keyword, startIndex);
      if (idx == -1) return false;
      final before = clause.substring(0, idx);
      final after = clause.substring(idx + keyword.length);
      final negatedEn = _englishNegationBefore.hasMatch(before);
      final negatedBn = _banglaNegationAfter.hasMatch(after);
      if (!negatedEn && !negatedBn) {
        return true;
      }
      startIndex = idx + keyword.length;
    }
  }

  /// Extracts matching symptom IDs from [transcript] with negation and boundary safety.
  static Set<String> extractFromTranscript(String transcript) {
    final normalized = transcript.trim().toLowerCase();
    if (normalized.isEmpty) return const <String>{};

    final clauses = normalized
        .split(_clauseSplitPattern)
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .toList();

    final matched = <String>{};
    for (final clause in clauses) {
      for (final entry in _keywordMap.entries) {
        if (matched.contains(entry.key)) continue;
        for (final keyword in entry.value) {
          if (_matchesClause(clause, keyword)) {
            matched.add(entry.key);
            break;
          }
        }
      }
    }
    return matched;
  }

  /// Extracts a [SymptomDuration] hint from spoken Bangla/English [transcript].
  ///
  /// Returns `null` when no clear duration phrase is detected so the user can
  /// choose manually on the follow-up screen.
  static SymptomDuration? extractDurationFromTranscript(String transcript) {
    final normalized = transcript.trim().toLowerCase();
    if (normalized.isEmpty) return null;

    const threePlusKeywords = [
      'দু-তিনদিন',
      'দু-তিন দিন',
      'দুই-তিনদিন',
      'দুই-তিন দিন',
      'দুই তিন দিন',
      '২-৩ দিন',
      '২ ৩ দিন',
      'তিনদিন',
      '৩ দিন',
      'তিন দিন',
      'তিন চার দিন',
      '৩-৪ দিন',
      'চার দিন',
      '৪ দিন',
      'পাঁচ দিন',
      '৫ দিন',
      'সপ্তাহ',
      'অনেক দিন',
      '3+ day',
      '3 day',
      '3-4 day',
      '2-3 day',
      '2 to 3 day',
      'two to three day',
      '4 day',
      '5 day',
      'three day',
      'four day',
      'week',
    ];
    for (final kw in threePlusKeywords) {
      if (normalized.contains(kw)) {
        return SymptomDuration.threePlusDays;
      }
    }

    const oneToTwoKeywords = [
      '১-২ দিন',
      '১-২দিন',
      'গতকাল',
      'গত কাল',
      'কালকে',
      'কাল থেকে',
      'কাল রাত',
      'কাল সকাল',
      'কাল দুপুর',
      'কাল বিকেল',
      'কাল সন্ধ্যা',
      '২ দিন',
      '২দিন',
      'দুই দিন',
      'দুইদিন',
      '1-2 day',
      '1 to 2 day',
      '2 day',
      'two day',
      'yesterday',
    ];
    for (final kw in oneToTwoKeywords) {
      if (normalized.contains(kw)) {
        return SymptomDuration.oneToTwoDays;
      }
    }

    const todayKeywords = [
      'আজকে',
      'আজ সকাল',
      'সকাল থেকে',
      'দুপুর থেকে',
      'বিকেল থেকে',
      'সন্ধ্যা থেকে',
      'রাত থেকে',
      'একটু আগে',
      'আজ',
      'today',
      'this morning',
      'this afternoon',
      'this evening',
      'since morning',
      'since afternoon',
    ];
    for (final kw in todayKeywords) {
      if (normalized.contains(kw)) {
        return SymptomDuration.today;
      }
    }

    return null;
  }
}
