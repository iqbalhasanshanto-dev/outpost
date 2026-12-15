import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:outpost/domain/triage/voice_symptom_mapper.dart';

void main() {
  test('40-transcript colloquial Bangla/English voice NLP benchmark', () {
    final file = File('../eval/voice_eval.json');
    expect(file.existsSync(), isTrue, reason: 'eval/voice_eval.json must exist');

    final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final cases = (data['cases'] as List<dynamic>).cast<Map<String, dynamic>>();
    expect(cases.length, 40);

    var tp = 0;
    var fp = 0;
    var fn = 0;
    var negationTotal = 0;
    var negationClean = 0;

    for (final item in cases) {
      final transcript = item['transcript'] as String;
      final expected = (item['expected'] as List<dynamic>)
          .map((e) => e.toString())
          .toSet();
      final category = item['category'] as String;
      final predicted = VoiceSymptomMapper.extractFromTranscript(transcript);

      tp += predicted.intersection(expected).length;
      fp += predicted.difference(expected).length;
      fn += expected.difference(predicted).length;

      if (category == 'negation' || category == 'boundary') {
        negationTotal++;
        if (predicted.difference(expected).isEmpty) {
          negationClean++;
        }
      }
    }

    final precision = (tp + fp) > 0 ? tp / (tp + fp) : 1.0;
    final recall = (tp + fn) > 0 ? tp / (tp + fn) : 1.0;
    final f1 = (precision + recall) > 0
        ? (2 * precision * recall) / (precision + recall)
        : 0.0;

    expect(f1, greaterThanOrEqualTo(0.95));
    expect(negationClean, negationTotal);
  });
}
