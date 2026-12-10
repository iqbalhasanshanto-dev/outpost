import '../entities/triage_models.dart';

/// Maps spoken Bangla and English transcripts to standardized Outpost symptom IDs.
///
/// Kept in `domain/triage/` so widgets remain free of clinical/matching logic
/// per `rules.md`.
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
      'গলা',
      'সর্দি',
      'ঠান্ডা',
      'cough',
      'breathing',
      'shortness of breath',
      'dyspnea',
      'sore throat',
      'throat',
      'cold',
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
      'রক্ত',
      'bleeding',
      'blood',
      'hemorrhage',
    ],
    'stomach': [
      'পেটে ব্যথা',
      'পেট ব্যথা',
      'পেটে যন্ত্রণা',
      'stomach',
      'abdominal pain',
      'belly pain',
    ],
    'headache': ['মাথা ব্যথা', 'মাথাব্যথা', 'headache', 'migraine'],
    'diarrhea': [
      'বমি',
      'পাতলা পায়খানা',
      'ডায়রিয়া',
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
      'কেটে গেছে',
      'পড়ে গেছে',
      'injury',
      'wound',
      'trauma',
      'cut',
    ],
    'other': [
      'দুর্বলতা',
      'গায়ে ব্যথা',
      'অন্যান্য',
      'weakness',
      'body ache',
      'other',
    ],
  };

  /// Extracts matching symptom IDs from [transcript].
  static Set<String> extractFromTranscript(String transcript) {
    final normalized = transcript.trim().toLowerCase();
    if (normalized.isEmpty) return const <String>{};

    final matched = <String>{};
    for (final entry in _keywordMap.entries) {
      for (final keyword in entry.value) {
        if (normalized.contains(keyword)) {
          matched.add(entry.key);
          break;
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
      'গতকাল',
      'কালকে',
      '২ দিন',
      'দুই দিন',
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

    return null;
  }
}
