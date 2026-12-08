import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../state/language_provider.dart';
import '../state/sync_provider.dart';

/// Live connectivity status indicator pill for offline-first operation.
///
/// Reflects `syncProvider.isOnline` in real time so users and judges see
/// whether the device is operating offline (local safety rules) or online
/// (ready to sync with the clinician portal).
class OfflineStatusBanner extends ConsumerWidget {
  /// Creates an [OfflineStatusBanner].
  const OfflineStatusBanner({
    super.key,
    this.compact = false,
  });

  /// Whether to render as a compact badge or a full-width centered pill.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final isOnline = ref.watch(syncProvider.select((s) => s.isOnline));

    final bgColor =
        isOnline ? AppColors.homeCareGreenLight : AppColors.primaryLight;
    final fgColor = isOnline ? AppColors.homeCareGreen : AppColors.primaryTeal;
    final icon = isOnline ? Icons.cloud_done_rounded : Icons.cloud_off_rounded;
    final label =
        isOnline ? strings.onlineStatusBanner : strings.offlineStatusBanner;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.sm : AppSpacing.md,
        vertical: compact ? 4.0 : 6.0,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppSpacing.badgeBorderRadius,
        border: Border.all(
          color: fgColor.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 15,
            color: fgColor,
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: fgColor,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
