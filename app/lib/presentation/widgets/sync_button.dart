import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../state/language_provider.dart';
import '../state/sync_provider.dart';

/// Interactive "Sync Now" button wired to [syncProvider] for live store-and-forward sync.
///
/// Displays a compact loading indicator while syncing, triggers `syncNow(force: true)`
/// on tap, and presents localized feedback ("Saved locally, will sync" on network
/// failure or synced count on success).
class SyncButton extends ConsumerWidget {
  /// Creates a [SyncButton].
  const SyncButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final syncState = ref.watch(syncProvider);

    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        minimumSize: const Size(0, 38),
        foregroundColor: AppColors.primaryTeal,
        side: const BorderSide(color: AppColors.primaryTeal),
      ),
      onPressed: syncState.isSyncing
          ? null
          : () async {
              final result =
                  await ref.read(syncProvider.notifier).syncNow(force: true);
              if (!context.mounted) return;

              result.fold(
                onSuccess: (summary) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        strings.syncedCasesMessage(
                          summary.uploadedCount,
                          summary.decisionsUpdatedCount,
                        ),
                      ),
                      backgroundColor: AppColors.homeCareGreen,
                    ),
                  );
                },
                onFailure: (_) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(strings.savedWillSyncMessage),
                      backgroundColor: AppColors.clinicianTodayAmber,
                    ),
                  );
                },
              );
            },
      icon: syncState.isSyncing
          ? const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primaryTeal,
              ),
            )
          : const Icon(Icons.sync_rounded, size: 16),
      label: Text(
        syncState.isSyncing ? strings.syncingLabel : strings.syncNowLabel,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.primaryTeal,
            ),
      ),
    );
  }
}
