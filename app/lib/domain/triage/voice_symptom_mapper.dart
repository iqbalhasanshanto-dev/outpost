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
}
