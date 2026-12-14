import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/constants/app_routes.dart';
import '../../core/constants/triage_enums.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/triage/voice_symptom_mapper.dart';
import '../state/language_provider.dart';
import '../state/triage_provider.dart';
import '../widgets/offline_status_banner.dart';
import '../widgets/outpost_app_bar.dart';
import '../widgets/symptom_card.dart';

/// Symptom intake and icon selection grid screen.
///
/// Designed per Figma frame `03 · Choose a symptom` and `13 · Tap a symptom instead`:
/// - Provides an accessible 8-item icon grid with multi-select support.
/// - Wires Android `speech_to_text` (`bn_BD` / `en_US`) to highlight spoken
///   symptoms for user confirmation, falling back gracefully to the tap picker
///   when offline without a Bangla speech pack.
class SymptomIntakeScreen extends ConsumerStatefulWidget {
  /// Creates the [SymptomIntakeScreen].
  const SymptomIntakeScreen({super.key});

  @override
  ConsumerState<SymptomIntakeScreen> createState() =>
      _SymptomIntakeScreenState();
}

class _SymptomIntakeScreenState extends ConsumerState<SymptomIntakeScreen> {
  final SpeechToText _speech = SpeechToText();
  bool _isListening = false;
  bool _showPickerFallback = false;
  String _lastTranscript = '';
  AppLanguage? _voiceLanguageOverride;

  @override
  void dispose() {
    if (_isListening) {
      _speech.stop();
    }
    super.dispose();
  }

  Future<void> _toggleVoiceInput(AppLanguage language) async {
    if (_isListening) {
      await _stopListening();
      return;
    }

    try {
      final available = await _speech.initialize(
        onError: (_) {
          if (!mounted) return;
          setState(() {
            _isListening = false;
            _showPickerFallback = true;
          });
        },
        onStatus: (status) {
          if (!mounted) return;
          if (status == 'done' || status == 'notListening') {
            setState(() => _isListening = false);
          }
        },
      );

      if (!available) {
        if (!mounted) return;
        setState(() {
          _isListening = false;
          _showPickerFallback = true;
        });
        return;
      }

      if (!mounted) return;
      setState(() {
        _isListening = true;
        _showPickerFallback = false;
        _lastTranscript = '';
      });

      final preferredPrefix = language == AppLanguage.bn ? 'bn' : 'en';
      String? resolvedLocaleId;
      try {
        final locales = await _speech.locales();
        for (final locale in locales) {
          if (locale.localeId.toLowerCase().startsWith(preferredPrefix)) {
            resolvedLocaleId = locale.localeId;
            break;
          }
        }
      } on Object catch (_) {
        // Fall back to device default locale if locale enumeration fails.
      }

      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: resolvedLocaleId,
          listenFor: const Duration(seconds: 15),
          pauseFor: const Duration(seconds: 3),
        ),
        onResult: (result) {
          if (!mounted) return;
          final words = result.recognizedWords;
          setState(() => _lastTranscript = words);

          final matched = VoiceSymptomMapper.extractFromTranscript(words);
          final durationHint =
              VoiceSymptomMapper.extractDurationFromTranscript(words);
          if (durationHint != null) {
            ref.read(triageProvider.notifier).setDuration(durationHint);
          }
          if (matched.isNotEmpty) {
            final current = ref.read(triageProvider).selectedSymptoms;
            ref.read(triageProvider.notifier).setSymptoms(
              <String>{...current, ...matched},
              preserveDuration: durationHint != null,
            );

            if (result.finalResult) {
              final strings = ref.read(stringsProvider);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(strings.voiceMatchedNotice(matched.length)),
                  backgroundColor: AppColors.primaryTeal,
                ),
              );
            }
          } else if (result.finalResult && words.trim().isNotEmpty) {
            final strings = ref.read(stringsProvider);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(strings.voiceNoMatchNotice),
                backgroundColor: AppColors.clinicianTodayAmber,
              ),
            );
          }
        },
      );
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint('[SymptomIntake] Voice input fallback triggered: $error');
      }
      if (!mounted) return;
      setState(() {
        _isListening = false;
        _showPickerFallback = true;
      });
    }
  }

  Future<void> _stopListening() async {
    try {
      await _speech.stop();
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint('[SymptomIntake] Speech stop error: $error');
      }
    }
    if (!mounted) return;
    setState(() => _isListening = false);
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final activeLanguage = ref.watch(languageProvider);
    final triageState = ref.watch(triageProvider);
    final selectedSymptoms = triageState.selectedSymptoms;

    // 8 core symptom categories matching Figma 03 · Symptoms
    final symptomsList = [
      (
        id: 'fever',
        label: strings.symptomFever,
        icon: Icons.thermostat_rounded,
      ),
      (
        id: 'breathing',
        label: strings.symptomCoughBreathing,
        icon: Icons.air_rounded,
      ),
      (
        id: 'chest_pain',
        label: strings.symptomChestPain,
        icon: Icons.favorite_rounded,
      ),
      (
        id: 'bleeding',
        label: strings.symptomBleeding,
        icon: Icons.water_drop_rounded,
      ),
      (
        id: 'stomach',
        label: strings.symptomStomach,
        icon: Icons.sentiment_dissatisfied_rounded,
      ),
      (
        id: 'headache',
        label: strings.symptomHeadache,
        icon: Icons.psychology_rounded,
      ),
      (
        id: 'diarrhea',
        label: strings.symptomVomitingDiarrhea,
        icon: Icons.waves_rounded,
      ),
      (
        id: 'pregnancy',
        label: strings.symptomPregnancy,
        icon: Icons.pregnant_woman_rounded,
      ),
      (
        id: 'injury',
        label: strings.symptomInjury,
        icon: Icons.healing_rounded,
      ),
      (
        id: 'dizziness',
        label: strings.symptomDizziness,
        icon: Icons.cyclone_rounded,
      ),
      (
        id: 'rash',
        label: strings.symptomRash,
        icon: Icons.grain_rounded,
      ),
      (
        id: 'other',
        label: strings.symptomOther,
        icon: Icons.more_horiz_rounded,
      ),
    ];

    return Scaffold(
      appBar: const OutpostAppBar(showBackButton: true),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.xs),
              const Center(child: OfflineStatusBanner(compact: true)),
              const SizedBox(height: AppSpacing.base),
              Text(
                strings.symptomsTitle,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                strings.symptomsSubtitle,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),

              // Interactive Voice Input Bar (with independent BN/EN voice selector)
              Builder(
                builder: (context) {
                  final voiceLang = _voiceLanguageOverride ?? activeLanguage;
                  return InkWell(
                    borderRadius: AppSpacing.cardBorderRadius,
                    onTap: () => _toggleVoiceInput(voiceLang),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: _isListening
                            ? AppColors.primaryLight
                            : AppColors.surfaceCard,
                        borderRadius: AppSpacing.cardBorderRadius,
                        border: Border.all(
                          color: _isListening
                              ? AppColors.primaryTeal
                              : AppColors.outlineBorder,
                          width: _isListening ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.xs),
                            decoration: BoxDecoration(
                              color: _isListening
                                  ? AppColors.primaryTeal
                                  : AppColors.primaryLight,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _isListening
                                  ? Icons.mic_rounded
                                  : Icons.mic_none_rounded,
                              color: _isListening
                                  ? AppColors.surfaceWhite
                                  : AppColors.primaryTeal,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _isListening
                                      ? strings.voiceListeningLabel
                                      : strings.voiceTapToSpeak,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: AppColors.primaryTeal,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                                if (_lastTranscript.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    _lastTranscript,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: AppColors.textPrimary,
                                        ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          InkWell(
                            borderRadius: AppSpacing.badgeBorderRadius,
                            onTap: () {
                              setState(() {
                                _voiceLanguageOverride =
                                    voiceLang == AppLanguage.bn
                                        ? AppLanguage.en
                                        : AppLanguage.bn;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: AppSpacing.badgeBorderRadius,
                                border: Border.all(
                                  color: AppColors.primaryTeal
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                voiceLang == AppLanguage.bn ? 'বাংলা' : 'EN',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: AppColors.primaryTeal,
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Icon(
                            _isListening
                                ? Icons.stop_circle_outlined
                                : Icons.graphic_eq_rounded,
                            size: 18,
                            color: AppColors.primaryTeal,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              // Friendly Picker Fallback Banner (Figma 13 · Tap a symptom instead)
              if (_showPickerFallback) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.clinicianTodayAmberLight,
                    borderRadius: AppSpacing.badgeBorderRadius,
                    border: Border.all(
                      color:
                          AppColors.clinicianTodayAmber.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.touch_app_rounded,
                        size: 18,
                        color: AppColors.clinicianTodayAmber,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.voiceFallbackTitle,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: AppColors.clinicianTodayAmber,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            Text(
                              strings.voiceFallbackSubtitle,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontSize: 10,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.base),

              // 8-item Icon-based Symptom Grid (2 columns for large, readable tap targets)
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: AppSpacing.mdCompact,
                    crossAxisSpacing: AppSpacing.mdCompact,
                    childAspectRatio: 1.35,
                  ),
                  itemCount: symptomsList.length,
                  itemBuilder: (context, index) {
                    final item = symptomsList[index];
                    final isSelected = selectedSymptoms.contains(item.id);

                    return SymptomCard(
                      id: item.id,
                      label: item.label,
                      icon: item.icon,
                      isSelected: isSelected,
                      onTap: () {
                        ref
                            .read(triageProvider.notifier)
                            .toggleSymptom(item.id);
                      },
                    );
                  },
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // Next navigation button
              ElevatedButton(
                onPressed: selectedSymptoms.isEmpty
                    ? () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(strings.selectAtLeastOneSymptom),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    : () {
                        Navigator.of(context).pushNamed(AppRoutes.followUp);
                      },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(strings.btnNext),
                    const SizedBox(width: AppSpacing.sm),
                    const Icon(Icons.arrow_forward_rounded),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}
