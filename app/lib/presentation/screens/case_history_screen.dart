import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_routes.dart';
import '../../core/constants/triage_enums.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/db/app_database.dart';
import '../../l10n/app_strings.dart';
import '../state/database_provider.dart';
import '../state/language_provider.dart';
import '../state/sync_provider.dart';
import '../state/triage_provider.dart';
import '../widgets/case_detail_sheet.dart';
import '../widgets/offline_status_banner.dart';
import '../widgets/outpost_app_bar.dart';
import '../widgets/sync_button.dart';

/// Screen displaying locally saved offline triage cases and sync status.
///
/// Implements Figma frame `11 · Case history` and sync feedback (`14`):
/// - Displays live pending sync count, "Saved locally, will sync" status, and
///   an interactive [SyncButton].
/// - Lists saved Drift [Case] entries with urgency badge, timestamp, patient
///   category, rationale, WHO citation, clinician review notes, and sync status.
class CaseHistoryScreen extends ConsumerWidget {
  /// Creates the [CaseHistoryScreen].
  const CaseHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final casesAsync = ref.watch(caseHistoryProvider);
    final syncState = ref.watch(syncProvider);

    return Scaffold(
      appBar: OutpostAppBar(
        showBackButton: true,
        title: strings.historyTitle,
        showHistoryButton: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.xs),
              const Center(child: OfflineStatusBanner(compact: true)),
              const SizedBox(height: AppSpacing.md),

              Text(
                strings.historySubtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Sync summary banner + live Sync Now button
              casesAsync.when(
                data: (cases) {
                  final pendingCount = cases
                      .where(
                        (c) =>
                            c.syncStatus == SyncStatus.pending.key ||
                            c.syncStatus == SyncStatus.failed.key,
                      )
                      .length;
                  return _SyncSummaryCard(
                    pendingCount: pendingCount,
                    syncState: syncState,
                    strings: strings,
                  );
                },
                loading: () => _SyncSummaryCard(
                  pendingCount: 0,
                  syncState: syncState,
                  strings: strings,
                ),
                error: (_, _) => _SyncSummaryCard(
                  pendingCount: 0,
                  syncState: syncState,
                  strings: strings,
                ),
              ),

              const SizedBox(height: AppSpacing.base),

              // Saved offline cases list
              Expanded(
                child: casesAsync.when(
                  data: (cases) {
                    if (cases.isEmpty) {
                      return _EmptyHistoryView(
                        strings: strings,
                        onStartNewCheck: () {
                          ref.read(triageProvider.notifier).reset();
                          Navigator.of(context).pushNamedAndRemoveUntil(
                            AppRoutes.whoFor,
                            (route) => route.isFirst,
                          );
                        },
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                      itemCount: cases.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        return _CaseHistoryCard(
                          item: cases[index],
                          strings: strings,
                        );
                      },
                    );
                  },
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryTeal,
                    ),
                  ),
                  error: (_, _) => Center(
                    child: Text(
                      strings.historyErrorMessage,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.emergencyRed,
                          ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Top summary card showing pending sync count, offline queue message, and [SyncButton].
class _SyncSummaryCard extends StatelessWidget {
  const _SyncSummaryCard({
    required this.pendingCount,
    required this.syncState,
    required this.strings,
  });

  final int pendingCount;
  final SyncUiState syncState;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final showSavedWillSync =
        pendingCount > 0 && (!syncState.isOnline || syncState.lastSyncFailed);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: AppSpacing.cardBorderRadius,
        border: Border.all(color: AppColors.outlineBorder),
      ),
      child: Row(
        children: [
          Icon(
            syncState.isOnline
                ? Icons.cloud_upload_outlined
                : Icons.cloud_off_rounded,
            color: AppColors.primaryTeal,
            size: 24,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.pendingCasesLabel(pendingCount),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                if (showSavedWillSync) ...[
                  const SizedBox(height: 2),
                  Text(
                    syncState.lastSyncFailed &&
                            syncState.lastErrorMessage != null
                        ? '${strings.savedWillSyncMessage} (${syncState.lastErrorMessage})'
                        : strings.savedWillSyncMessage,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: syncState.lastSyncFailed
                              ? AppColors.emergencyRed
                              : AppColors.clinicianTodayAmber,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const SyncButton(),
        ],
      ),
    );
  }
}

/// Card representing a single locally saved triage [Case].
class _CaseHistoryCard extends StatelessWidget {
  const _CaseHistoryCard({
    required this.item,
    required this.strings,
  });

  final Case item;
  final AppStrings strings;

  TriageLevel _parseLevel(String raw) {
    return switch (raw) {
      'emergency' => TriageLevel.emergency,
      'seeClinicianToday' => TriageLevel.seeClinicianToday,
      _ => TriageLevel.homeCare,
    };
  }

  String _forWhomLabel(String raw) {
    return switch (raw) {
      'child' => strings.forChild,
      'pregnant' => strings.forPregnant,
      _ => strings.forMyself,
    };
  }

  String _formatTimestamp(DateTime dt) {
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final level = _parseLevel(item.level);
    final syncStatus = SyncStatus.fromKey(item.syncStatus);

    final (
      Color badgeColor,
      Color badgeBg,
      String levelLabel,
    ) = switch (level) {
      TriageLevel.emergency => (
          AppColors.emergencyRed,
          AppColors.emergencyRedLight,
          strings.triageEmergency,
        ),
      TriageLevel.seeClinicianToday => (
          AppColors.clinicianTodayAmber,
          AppColors.clinicianTodayAmberLight,
          strings.triageSeeClinicianToday,
        ),
      TriageLevel.homeCare => (
          AppColors.homeCareGreen,
          AppColors.homeCareGreenLight,
          strings.triageHomeCare,
        ),
    };

    final (Color syncColor, Color syncBg, String syncLabel) =
        switch (syncStatus) {
      SyncStatus.synced => (
          AppColors.homeCareGreen,
          AppColors.homeCareGreenLight,
          strings.syncStatusSynced,
        ),
      SyncStatus.failed => (
          AppColors.emergencyRed,
          AppColors.emergencyRedLight,
          strings.syncStatusFailed,
        ),
      SyncStatus.pending => (
          AppColors.clinicianTodayAmber,
          AppColors.clinicianTodayAmberLight,
          strings.syncStatusPending,
        ),
    };

    return InkWell(
      borderRadius: AppSpacing.cardBorderRadius,
      onTap: () => CaseDetailSheet.show(context, item),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: AppSpacing.cardBorderRadius,
          border: Border.all(color: AppColors.outlineBorder),
        ),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Urgency badge + Sync status badge
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: AppSpacing.badgeBorderRadius,
                ),
                child: Text(
                  levelLabel,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: badgeColor,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: syncBg,
                  borderRadius: AppSpacing.badgeBorderRadius,
                ),
                child: Text(
                  syncLabel,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: syncColor,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Patient category and timestamp
          Row(
            children: [
              Text(
                _forWhomLabel(item.forWhom),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.primaryTeal,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Text('•', style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(width: AppSpacing.sm),
              Text(
                _formatTimestamp(item.createdAt),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),

          // Clinical rationale
          Text(
            item.reason,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                ),
          ),

          // Synced clinician decision badge & note from the dashboard
          if (item.clinicianDecision != null &&
              item.clinicianDecision!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            _ClinicianReviewBanner(
              decision: item.clinicianDecision!,
              note: item.clinicianNote,
              strings: strings,
            ),
          ] else if (item.clinicianNote != null &&
              item.clinicianNote!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: AppSpacing.badgeBorderRadius,
              ),
              child: Text(
                '${strings.clinicianNotePrefix} ${item.clinicianNote}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
          ],

          const SizedBox(height: AppSpacing.xs),

          // Citation and optional Needs Review chip
          Row(
            children: [
              const Icon(
                Icons.menu_book_rounded,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  item.citation,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
              ),
              if (item.needsReview) ...[
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.clinicianTodayAmberLight,
                    borderRadius: AppSpacing.badgeBorderRadius,
                  ),
                  child: Text(
                    strings.needsReviewBadge,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.clinicianTodayAmber,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                  ),
                ),
              ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact badge + note banner shown when a clinician review has synced back.
class _ClinicianReviewBanner extends StatelessWidget {
  const _ClinicianReviewBanner({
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
    final color =
        isOverridden ? AppColors.clinicianTodayAmber : AppColors.homeCareGreen;
    final bg = isOverridden
        ? AppColors.clinicianTodayAmberLight
        : AppColors.homeCareGreenLight;
    final label = isOverridden
        ? strings.clinicianDecisionOverridden
        : strings.clinicianDecisionConfirmed;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppSpacing.badgeBorderRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isOverridden ? Icons.edit_note_rounded : Icons.verified_rounded,
                size: 14,
                color: color,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          if (note != null && note!.trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              '${strings.clinicianNotePrefix} $note',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Empty state displayed when no triage cases have been saved locally yet.
class _EmptyHistoryView extends StatelessWidget {
  const _EmptyHistoryView({
    required this.strings,
    required this.onStartNewCheck,
  });

  final AppStrings strings;
  final VoidCallback onStartNewCheck;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.base),
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.history_rounded,
                size: 36,
                color: AppColors.primaryTeal,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              strings.noCasesTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              strings.noCasesSubtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              onPressed: onStartNewCheck,
              child: Text(strings.startNewCheck),
            ),
          ],
        ),
      ),
    );
  }
}
