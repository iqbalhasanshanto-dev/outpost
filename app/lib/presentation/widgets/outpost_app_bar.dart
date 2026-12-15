import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_routes.dart';
import '../../core/constants/triage_enums.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../state/language_provider.dart';

/// Reusable application bar with quiet neutral chrome.
///
/// Features the brand wordmark "outpost", an optional back button, quick
/// Case History and Settings shortcut buttons, and a "বাংলা / EN" toggle.
class OutpostAppBar extends ConsumerWidget implements PreferredSizeWidget {
  /// Creates an [OutpostAppBar].
  const OutpostAppBar({
    super.key,
    this.showBackButton = true,
    this.showHistoryButton = true,
    this.showSettingsButton = true,
    this.title,
  });

  /// Whether to display a navigation back arrow.
  final bool showBackButton;

  /// Whether to display the Case History shortcut icon.
  final bool showHistoryButton;

  /// Whether to display the Settings shortcut icon.
  final bool showSettingsButton;

  /// Optional custom title text overriding the default brand wordmark.
  final String? title;

  @override
  Size get preferredSize => const Size.fromHeight(56.0);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLanguage = ref.watch(languageProvider);
    final strings = ref.watch(stringsProvider);

    return SafeArea(
      bottom: false,
      child: Container(
        height: preferredSize.height,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.outlineBorder),
          ),
        ),
        child: Row(
          children: [
            if (showBackButton && Navigator.canPop(context)) ...[
              IconButton(
                icon:
                    const Icon(Icons.arrow_back, color: AppColors.textPrimary),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: AppSpacing.md),
            ],
            Expanded(
              child: Text(
                title ?? 'outpost',
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            if (showHistoryButton)
              IconButton(
                tooltip: strings.navHistory,
                icon: const Icon(
                  Icons.history_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                onPressed: () {
                  Navigator.of(context).pushNamed(AppRoutes.caseHistory);
                },
              ),
            if (showSettingsButton)
              IconButton(
                tooltip: strings.navSettings,
                icon: const Icon(
                  Icons.settings_outlined,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                onPressed: () {
                  Navigator.of(context).pushNamed(AppRoutes.settings);
                },
              ),
            const SizedBox(width: AppSpacing.xs),
            InkWell(
              borderRadius: AppSpacing.badgeBorderRadius,
              onTap: () {
                ref.read(languageProvider.notifier).toggleLanguage();
              },
              child: Container(
                width: 68.0,
                height: 32.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surfaceComponent,
                  borderRadius: AppSpacing.badgeBorderRadius,
                  border: Border.all(color: AppColors.outlineBorder),
                ),
                child: Text(
                  currentLanguage == AppLanguage.bn ? 'English' : 'বাংলা',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
