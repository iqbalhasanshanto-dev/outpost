import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_routes.dart';
import '../../core/constants/triage_enums.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/sync/explain_service.dart';
import '../../domain/entities/triage_models.dart';
import '../../domain/triage/follow_up_flow.dart';
import '../../domain/triage/red_flag_engine.dart';
import '../../domain/triage/triage_engine.dart';
import '../../l10n/app_strings.dart';
import '../state/language_provider.dart';
import '../state/sync_provider.dart';
import '../state/triage_provider.dart';
import '../widgets/offline_status_banner.dart';
import '../widgets/outpost_app_bar.dart';
import '../widgets/triage_badge.dart';

/// Screen presenting the clinical urgency classification and next steps.
///
/// Implements Figma frames 07 (Emergency), 08 (Clinician today), 09 (Home care),
/// and 17 (Emergency 999 call sheet).
/// - Offline: immediately renders the deterministic result and WHO citation.
/// - Online: asynchronously fetches a retrieval-constrained plain-language
///   explanation from `POST /explain` without ever downgrading Emergency.
class TriageResultScreen extends ConsumerStatefulWidget {
  /// Creates the [TriageResultScreen].
  const TriageResultScreen({super.key});

  @override
  ConsumerState<TriageResultScreen> createState() => _TriageResultScreenState();
}

class _TriageResultScreenState extends ConsumerState<TriageResultScreen> {
  AiExplanation? _aiExplanation;
  bool _loadingAiExplanation = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeFetchOnlineExplanation();
    });
  }

  Future<void> _maybeFetchOnlineExplanation() async {
    final isOnline = ref.read(syncProvider).isOnline;
    if (!isOnline) return;

    final triageState = ref.read(triageProvider);
    final result = triageState.result ??
        const TriageEngine().evaluate(
          forWhom: triageState.forWhom,
          symptoms: triageState.selectedSymptoms,
          answers: triageState.followUpAnswers,
        );
    final activeLanguage = ref.read(languageProvider);

    setState(() => _loadingAiExplanation = true);

    final explainRes = await ref.read(explainServiceProvider).fetchExplanation(
          forWhom: triageState.forWhom,
          symptoms: triageState.selectedSymptoms,
          redFlags: triageState.followUpAnswers.dangerSigns,
          localLevel: result.level,
          language: activeLanguage,
        );

    if (!mounted) return;
    setState(() {
      _loadingAiExplanation = false;
      _aiExplanation = explainRes.valueOrNull;
    });
  }

  void _showEmergencyCallSheet(BuildContext context, AppStrings strings) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusCard),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: const BoxDecoration(
                        color: AppColors.emergencyRedLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.phone_in_talk_rounded,
                        color: AppColors.emergencyRed,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        strings.emergencyCallSheetTitle,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  strings.emergencyCallSheetNotice,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xl),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.emergencyRed,
                  ),
                  onPressed: () async {
                    Navigator.of(context).pop();
                    final uri = Uri(scheme: 'tel', path: '999');
                    var launched = false;
                    try {
                      launched = await launchUrl(uri);
                    } on Object catch (error) {
                      if (kDebugMode) {
                        debugPrint('[TriageResult] Emergency dialer launch failed: $error');
                      }
                      launched = false;
                    }
                    if (!launched && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(strings.emergencyDialerLaunchedNotice),
                          backgroundColor: AppColors.emergencyRed,
                        ),
                      );
                    }
                  },
                  child: Text(
                    strings.emergencyCallConfirm,
                    style: const TextStyle(color: AppColors.surfaceWhite),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(strings.emergencyCallDismiss),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final activeLanguage = ref.watch(languageProvider);
    final triageState = ref.watch(triageProvider);

    // If result was not pre-computed, evaluate on the fly safely
    final result = triageState.result ??
        const TriageEngine().evaluate(
          forWhom: triageState.forWhom,
          symptoms: triageState.selectedSymptoms,
          answers: triageState.followUpAnswers,
        );

    final isBangla = activeLanguage == AppLanguage.bn;
    final reasonText = isBangla ? result.reasonBn : result.reasonEn;

    return Scaffold(
      appBar: const OutpostAppBar(showBackButton: true),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.xs),
              const Center(child: OfflineStatusBanner(compact: true)),
              const SizedBox(height: AppSpacing.base),

              // Urgency Badge Header Card (Figma 07, 08, 09) — never downgraded
              TriageBadge(level: result.level),

              // Online-only Retrieval-Constrained AI Plain-Language Explanation
              if (_loadingAiExplanation || _aiExplanation != null) ...[
                const SizedBox(height: AppSpacing.md),
                _AiExplanationCard(
                  loading: _loadingAiExplanation,
                  explanation: _aiExplanation,
                  strings: strings,
                ),
              ],

              const SizedBox(height: AppSpacing.lg),

              // Clinical Rationale Section
              Text(
                strings.reasonHeading,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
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
                  reasonText,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                        height: 1.4,
                      ),
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // WHO Guideline Citation Card (tap to expand full passage)
              Text(
                strings.guidelineSourceHeading,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: AppSpacing.cardBorderRadius,
                  border: Border.all(color: AppColors.outlineBorder),
                ),
                child: Theme(
                  data: Theme.of(context).copyWith(
                    dividerColor: Colors.transparent,
                  ),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 2,
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.md,
                    ),
                    leading: const Icon(
                      Icons.menu_book_rounded,
                      size: 22,
                      color: AppColors.primaryTeal,
                    ),
                    title: Text(
                      result.guidelineSource,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                    ),
                    subtitle: Text(
                      result.sectionCitation,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          result.guidelinePassage ?? reasonText,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textPrimary,
                                    height: 1.4,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // Smart Triage Timeline (All 3 levels: Do right now / Monitor / Escalate)
              _SmartTriageTimelineCard(
                level: result.level,
                strings: strings,
              ),

              const SizedBox(height: AppSpacing.md),

              // Explainable Safety Transparency Panel
              _SafetyTransparencyCard(
                result: result,
                symptoms: triageState.selectedSymptoms,
                dangerSigns: triageState.followUpAnswers.dangerSigns,
                isBangla: isBangla,
                strings: strings,
              ),

              // Safe Home Care Guidance (if Home Care)
              if (result.level == TriageLevel.homeCare) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  strings.selfCareStepsHeading,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.homeCareGreenLight,
                    borderRadius: AppSpacing.cardBorderRadius,
                    border: Border.all(
                      color: AppColors.homeCareGreen.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ...(isBangla
                              ? result.selfCareSteps
                              : (result.selfCareStepsEn.isNotEmpty
                                  ? result.selfCareStepsEn
                                  : result.selfCareSteps))
                          .map(
                        (step) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '• ',
                                style: TextStyle(
                                  color: AppColors.homeCareGreen,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  step,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: AppColors.textPrimary,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 16),
                      Text(
                        strings.warningSignsWatchHeading,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.homeCareGreen,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        strings.homeCareWarningWatchText,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textPrimary,
                            ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.lg),

              // Emergency 999 Button (Prominent for Emergency, also accessible for others)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.emergencyRed,
                ),
                onPressed: () => _showEmergencyCallSheet(context, strings),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.phone_in_talk_rounded,
                      color: AppColors.surfaceWhite,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      strings.btnCallEmergency,
                      style: const TextStyle(
                        color: AppColors.surfaceWhite,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.sm),

              // Find Nearest Clinic Button
              OutlinedButton(
                onPressed: () {
                  Navigator.of(context).pushNamed(AppRoutes.nearestFacility);
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.local_hospital_outlined,
                      color: AppColors.primaryTeal,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(strings.btnFindFacility),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.sm),

              // Reset / Start New Check Button
              TextButton(
                onPressed: () {
                  ref.read(triageProvider.notifier).reset();
                  Navigator.of(context).pushNamedAndRemoveUntil(
                    AppRoutes.splash,
                    (route) => false,
                  );
                },
                child: Text(
                  strings.startNewCheck,
                  style: const TextStyle(
                    color: AppColors.primaryTeal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.xs),

              // Safety Disclaimer per rules.md
              Text(
                strings.triageDisclaimer,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: AppSpacing.base),
            ],
          ),
        ),
      ),
    );
  }
}

/// Card rendering the online retrieval-constrained WHO plain-language explanation.
class _AiExplanationCard extends StatelessWidget {
  const _AiExplanationCard({
    required this.loading,
    required this.explanation,
    required this.strings,
  });

  final bool loading;
  final AiExplanation? explanation;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: AppSpacing.cardBorderRadius,
        border: Border.all(
          color: AppColors.primaryTeal.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: AppColors.primaryTeal,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  strings.aiExplanationHeading,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.primaryTeal,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (loading)
            Row(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primaryTeal,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    strings.aiExplanationLoading,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ),
              ],
            )
          else if (explanation != null)
            Text(
              explanation!.explanation,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
            ),
        ],
      ),
    );
  }
}

/// Structured 3-step action timeline rendered for every triage level.
class _SmartTriageTimelineCard extends StatelessWidget {
  const _SmartTriageTimelineCard({
    required this.level,
    required this.strings,
  });

  final TriageLevel level;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final (doNow, monitor, escalate, accentColor) = switch (level) {
      TriageLevel.emergency => (
          strings.emergencyDoNowText,
          strings.emergencyMonitorText,
          strings.emergencyEscalateText,
          AppColors.emergencyRed,
        ),
      TriageLevel.seeClinicianToday => (
          strings.clinicianDoNowText,
          strings.clinicianMonitorText,
          strings.clinicianEscalateText,
          AppColors.clinicianTodayAmber,
        ),
      TriageLevel.homeCare => (
          strings.homeCareDoNowText,
          strings.homeCareMonitorText,
          strings.homeCareEscalateText,
          AppColors.homeCareGreen,
        ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.timelineHeading,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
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
          child: Column(
            children: [
              _TimelineStepRow(
                icon: Icons.bolt_rounded,
                color: accentColor,
                label: strings.timelineDoNowLabel,
                body: doNow,
                showConnector: true,
              ),
              _TimelineStepRow(
                icon: Icons.visibility_outlined,
                color: AppColors.primaryTeal,
                label: strings.timelineMonitorLabel,
                body: monitor,
                showConnector: true,
              ),
              _TimelineStepRow(
                icon: Icons.warning_amber_rounded,
                color: AppColors.emergencyRed,
                label: strings.timelineEscalateLabel,
                body: escalate,
                showConnector: false,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TimelineStepRow extends StatelessWidget {
  const _TimelineStepRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.body,
    required this.showConnector,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String body;
  final bool showConnector;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: color),
              ),
              if (showConnector)
                Expanded(
                  child: Container(
                    width: 1.5,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    color: AppColors.outlineBorder,
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: showConnector ? AppSpacing.md : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    body,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textPrimary,
                          height: 1.35,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Collapsible deterministic safety audit card explaining why this result fired.
class _SafetyTransparencyCard extends StatelessWidget {
  const _SafetyTransparencyCard({
    required this.result,
    required this.symptoms,
    required this.dangerSigns,
    required this.isBangla,
    required this.strings,
  });

  final TriageResult result;
  final Set<String> symptoms;
  final Set<String> dangerSigns;
  final bool isBangla;
  final AppStrings strings;

  String _localizeDangerSign(String id) {
    if (id == FollowUpFlow.unsureDangerSignKey) {
      return strings.dangerSignUnsureOption;
    }
    for (final rule in RedFlagEngine.rules) {
      if (rule.id == id) {
        return isBangla ? rule.titleBn : rule.titleEn;
      }
    }
    return id.replaceAll('_', ' ');
  }

  @override
  Widget build(BuildContext context) {
    final symptomsText = symptoms.isEmpty
        ? strings.transparencyNoneReported
        : symptoms.map(strings.symptomLabel).join(', ');
    final dangerText = dangerSigns.isEmpty
        ? strings.transparencyNoneReported
        : dangerSigns.map(_localizeDangerSign).join(', ');
    final ruleStatus = result.level == TriageLevel.emergency
        ? strings.transparencyRuleLocked
        : strings.transparencyRuleNoRedFlag;
    final escalationStatus = result.needsClinicianReview
        ? strings.transparencyEscalatedYes
        : strings.transparencyEscalatedNo;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.cardBorderRadius,
        border: Border.all(color: AppColors.outlineBorder),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          leading: const Icon(
            Icons.verified_user_outlined,
            color: AppColors.primaryTeal,
            size: 20,
          ),
          title: Text(
            strings.transparencyTitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
          ),
          children: [
            _AuditRow(
              label: strings.transparencySymptomsLabel,
              value: symptomsText,
            ),
            const SizedBox(height: AppSpacing.xs),
            _AuditRow(
              label: strings.transparencyDangerSignsLabel,
              value: dangerText,
            ),
            const SizedBox(height: AppSpacing.xs),
            _AuditRow(
              label: strings.transparencyRuleEngineLabel,
              value: ruleStatus,
            ),
            const SizedBox(height: AppSpacing.xs),
            _AuditRow(
              label: strings.transparencyEscalationLabel,
              value: escalationStatus,
            ),
          ],
        ),
      ),
    );
  }
}

class _AuditRow extends StatelessWidget {
  const _AuditRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          flex: 3,
          child: Text(
            value,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textPrimary,
                ),
          ),
        ),
      ],
    );
  }
}
