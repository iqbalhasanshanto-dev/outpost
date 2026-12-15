import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:outpost/core/constants/triage_enums.dart';
import 'package:outpost/core/errors/result.dart';
import 'package:outpost/data/sync/explain_service.dart';
import 'package:outpost/domain/entities/triage_models.dart';
import 'package:outpost/domain/triage/triage_engine.dart';
import 'package:outpost/domain/triage/voice_symptom_mapper.dart';

class _MockExplainAdapter implements HttpClientAdapter {
  _MockExplainAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('VoiceSymptomMapper', () {
    test('extracts Bangla spoken symptoms into SymptomCard IDs', () {
      final matched = VoiceSymptomMapper.extractFromTranscript(
        'রোগীর জ্বর এবং বুকে ব্যথা ও শ্বাসকষ্ট হচ্ছে',
      );
      expect(matched, containsAll(<String>['fever', 'chest_pain', 'breathing']));
    });

    test('extracts English spoken symptoms into SymptomCard IDs', () {
      final matched = VoiceSymptomMapper.extractFromTranscript(
        'Severe headache with vomiting and stomach pain',
      );
      expect(matched, containsAll(<String>['headache', 'diarrhea', 'stomach']));
    });

    test('returns empty set for empty or unmatched transcript', () {
      expect(VoiceSymptomMapper.extractFromTranscript('   '), isEmpty);
      expect(VoiceSymptomMapper.extractFromTranscript('hello world'), isEmpty);
    });

    test('filters English and Bangla negations and avoids substring false positives', () {
      expect(VoiceSymptomMapper.extractFromTranscript('No chest pain'), isEmpty);
      expect(VoiceSymptomMapper.extractFromTranscript('আমার বুকে ব্যথা নেই'), isEmpty);
      expect(VoiceSymptomMapper.extractFromTranscript('আমার রক্তচাপ বেশি'), isEmpty);
      expect(VoiceSymptomMapper.extractFromTranscript('I drank cold water'), isEmpty);
      expect(
        VoiceSymptomMapper.extractFromTranscript('acute headache'),
        equals(<String>{'headache'}),
      );
      expect(
        VoiceSymptomMapper.extractFromTranscript('Fever but no chest pain'),
        equals(<String>{'fever'}),
      );
    });
  });

  group('Canonical TriageEngine Phase 1 safety rules', () {
    test('newborn (< 2 months) with mild fever today escalates to emergency', () {
      const engine = TriageEngine();
      final res = engine.evaluate(
        forWhom: ForWhom.child,
        symptoms: const <String>{'fever'},
        answers: const FollowUpAnswers(
          duration: SymptomDuration.today,
          severity: SymptomSeverity.mild,
          isYoungInfant: true,
        ),
      );
      expect(res.level, TriageLevel.emergency);
      expect(res.needsClinicianReview, isTrue);
    });

    test('rash + breathing (mild, today) escalates to emergency (anaphylaxis)', () {
      const engine = TriageEngine();
      final res = engine.evaluate(
        forWhom: ForWhom.myself,
        symptoms: const <String>{'rash', 'breathing'},
        answers: const FollowUpAnswers(
          duration: SymptomDuration.today,
          severity: SymptomSeverity.mild,
        ),
      );
      expect(res.level, TriageLevel.emergency);
      expect(res.needsClinicianReview, isTrue);
    });
  });

  group('ExplainService', () {
    test('parses grounded explanation and preserves local Emergency level',
        () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000'));
      dio.httpClientAdapter = _MockExplainAdapter((options) async {
        expect(options.path, '/explain');
        return ResponseBody.fromString(
          jsonEncode(<String, Object?>{
            // Even if server returned a lower level, client must never downgrade Emergency
            'triage_level': 'homeCare',
            'explanation':
                'জরুরি নির্দেশনা: অবিলম্বে নিকটস্থ হাসপাতালে যান।',
            'citations': <Map<String, String>>[
              <String, String>{
                'id': 'pen_01',
                'source': 'WHO PEN',
                'section': 'Protocol 1',
              },
            ],
            'used_llm': false,
            'escalated': false,
          }),
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>[Headers.jsonContentType],
          },
        );
      });

      final service = ExplainService(dio: dio);
      final res = await service.fetchExplanation(
        forWhom: ForWhom.myself,
        symptoms: const <String>{'chest_pain'},
        redFlags: const <String>{'chest_pain_or_pressure'},
        localLevel: TriageLevel.emergency,
        language: AppLanguage.bn,
      );

      expect(res.isSuccess, isTrue);
      expect(res.valueOrNull!.triageLevel, TriageLevel.emergency);
      expect(res.valueOrNull!.citations.length, 1);
      expect(res.valueOrNull!.explanation, contains('হাসপাতালে'));
    });

    test('returns NetworkFailure gracefully when offline', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000'));
      dio.httpClientAdapter = _MockExplainAdapter((options) async {
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'Offline',
        );
      });

      final service = ExplainService(dio: dio);
      final res = await service.fetchExplanation(
        forWhom: ForWhom.myself,
        symptoms: const <String>{'fever'},
        redFlags: const <String>{},
        localLevel: TriageLevel.homeCare,
        language: AppLanguage.en,
      );

      expect(res.isFailure, isTrue);
      expect(res.failureOrNull, isA<NetworkFailure>());
    });
  });
}
