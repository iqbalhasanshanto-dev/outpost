import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/triage_enums.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/db/app_database.dart';
import '../../l10n/app_strings.dart';
import '../state/language_provider.dart';
import 'triage_badge.dart';

/// Modal bottom sheet displaying full details of a saved offline [Case],
/// including parsed symptoms, red flags, WHO citation, and any synced
/// clinician review decision and note.
class CaseDetailSheet extends ConsumerWidget {
  /// Creates a [CaseDetailSheet].
  const CaseDetailSheet({
    super.key,
    required this.item,
  });

  /// The locally persisted triage case to inspect.
  final Case item;

  /// Presents [CaseDetailSheet] as a scrollable modal bottom sheet.
  static Future<void> show(BuildContext context, Case item) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusCard),
        ),
      ),
      builder: (_) => CaseDetailSheet(item: item),
    );
  }

  List<String> _parseJsonList(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List<dynamic>) {
        return decoded.whereType<String>().toList();
      }
      return const <String>[];
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint('[CaseDetailSheet] Failed to parse JSON list: $error');
      }
      return const <String>[];
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(languageProvider);
    final strings = ref.watch(stringsProvider);
    final isBangla = language == AppLanguage.bn;
    final level = TriageLevel.fromStorage(item.level);
    final localizedReason = isBangla
        ? (item.reasonBn ?? item.reason)
        : (item.reasonEn ?? item.reason);
    final symptoms = _parseJsonList(item.symptomsJson);
    final redFlags = _parseJsonList(item.redFlagsJson);
    final decision = item.clinicianDecision;
    final hasDecision = decision != null && decision.trim().isNotEmpty;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    strings.caseDetailTitle,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  tooltip: strings.closeLabel,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Urgency Badge
            TriageBadge(level: level),
            const SizedBox(height: AppSpacing.md),

            // Synced Clinician Review card (if pulled back from FastAPI)
            if (hasDecision) ...[
              _ClinicianDecisionCard(
                decision: decision,
                note: item.clinicianNote,
                strings: strings,
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            // Clinical rationale
            Text(
              strings.reasonHeading,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: AppSpacing.cardBorderRadius,
                border: Border.all(color: AppColors.outlineBorder),
              ),
              child: Text(
                localizedReason,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // WHO Citation
            Text(
              strings.guidelineSourceHeading,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: AppSpacing.cardBorderRadius,
              ),
              child: Text(
                item.citation,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),

            // Symptoms & Red Flags
            if (symptoms.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                strings.symptomsLabel,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: symptoms
                    .map(
                      (s) => Chip(
                        label: Text(
                          strings.symptomLabel(s),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        backgroundColor: AppColors.surfaceCard,
                        side: const BorderSide(color: AppColors.outlineBorder),
                      ),
                    )
                    .toList(),
              ),
            ],

            if (redFlags.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                strings.redFlagsLabel,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.emergencyRed,
                    ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: redFlags
                    .map(
                      (f) => Chip(
                        label: Text(
                          strings.dangerSignLabel(f),
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: AppColors.emergencyRed,
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        backgroundColor: AppColors.emergencyRedLight,
                        side: BorderSide(
                          color: AppColors.emergencyRed.withValues(alpha: 0.3),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],

            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(strings.closeLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClinicianDecisionCard extends StatelessWidget {
  const _ClinicianDecisionCard({
    required this.decision,
    required this.note,
    required this.strings,
  });

  final String decision;
  final String? note;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final isOverridden = decision.toLowerCase() == 'overridden';
    final badgeColor =
        isOverridden ? AppColors.clinicianTodayAmber : AppColors.homeCareGreen;
    final badgeBg = isOverridden
        ? AppColors.clinicianTodayAmberLight
        : AppColors.homeCareGreenLight;
    final label = isOverridden
        ? strings.clinicianDecisionOverridden
        : strings.clinicianDecisionConfirmed;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: badgeBg,
        borderRadius: AppSpacing.cardBorderRadius,
        border: Border.all(color: badgeColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isOverridden
                    ? Icons.edit_note_rounded
                    : Icons.verified_rounded,
                size: 18,
                color: badgeColor,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '${strings.clinicianReviewHeading}: $label',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: badgeColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          if (note != null && note!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${strings.clinicianNotePrefix} $note',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textPrimary,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}
