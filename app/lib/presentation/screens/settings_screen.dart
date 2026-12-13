import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/triage_enums.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../state/database_provider.dart';
import '../state/language_provider.dart';
import '../state/sync_provider.dart';
import '../widgets/offline_status_banner.dart';
import '../widgets/outpost_app_bar.dart';
import '../widgets/sync_button.dart';

/// Settings screen matching Figma frame `12 · Settings`.
///
/// Includes:
/// - Language switcher (`বাংলা` / `English`)
/// - Offline Data Status card (WHO guideline chunks + cached clinics + Ready offline badge)
/// - Backend API URL configuration for physical phone LAN judging demos
/// - Live Sync status summary + [SyncButton]
class SettingsScreen extends ConsumerStatefulWidget {
  /// Creates the [SettingsScreen].
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late TextEditingController _urlController;
  int _guidelineCount = 0;
  int _clinicCount = 0;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: ref.read(apiBaseUrlProvider),
    );
    _loadOfflineCounts();
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _loadOfflineCounts() async {
    await ref.read(guidelineRepositoryProvider).seedIfEmpty();
    await ref.read(facilityRepositoryProvider).seedIfEmpty();

    final db = ref.read(appDatabaseProvider);
    final chunks = await db.guidelineDao.countChunks();
    final facilitiesRes =
        await ref.read(facilityRepositoryProvider).getNearestFacilities();
    if (!mounted) return;
    setState(() {
      _guidelineCount = chunks;
      _clinicCount = facilitiesRes.valueOrNull?.length ?? 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final activeLanguage = ref.watch(languageProvider);
    final syncState = ref.watch(syncProvider);
    final casesAsync = ref.watch(caseHistoryProvider);

    ref.listen<String>(apiBaseUrlProvider, (prev, next) {
      if (_urlController.text != next) {
        _urlController.text = next;
      }
    });

    final pendingCount = casesAsync.maybeWhen(
      data: (cases) => cases
          .where(
            (c) =>
                c.syncStatus == SyncStatus.pending.key ||
                c.syncStatus == SyncStatus.failed.key,
          )
          .length,
      orElse: () => 0,
    );

    return Scaffold(
      appBar: OutpostAppBar(
        showBackButton: true,
        title: strings.settingsTitle,
        showSettingsButton: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.xs),
              const Center(child: OfflineStatusBanner(compact: true)),
              const SizedBox(height: AppSpacing.md),

              Text(
                strings.settingsSubtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // 1. Language Switcher
              Text(
                strings.languageSectionTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: _LanguageOptionTile(
                      label: AppLanguage.bn.nativeName,
                      selected: activeLanguage == AppLanguage.bn,
                      onTap: () => ref
                          .read(languageProvider.notifier)
                          .setLanguage(AppLanguage.bn),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _LanguageOptionTile(
                      label: AppLanguage.en.nativeName,
                      selected: activeLanguage == AppLanguage.en,
                      onTap: () => ref
                          .read(languageProvider.notifier)
                          .setLanguage(AppLanguage.en),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // 2. Offline Data Status Card
              Text(
                strings.offlineDataSectionTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: AppSpacing.cardBorderRadius,
                  border: Border.all(color: AppColors.outlineBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_user_outlined,
                          size: 20,
                          color: AppColors.homeCareGreen,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.homeCareGreenLight,
                            borderRadius: AppSpacing.badgeBorderRadius,
                          ),
                          child: Text(
                            strings.readyOfflineBadge,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: AppColors.homeCareGreen,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '• ${strings.guidelineChunksCountLabel(_guidelineCount)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '• ${strings.cachedClinicsCountLabel(_clinicCount)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // 3. Backend API URL Setting
              Text(
                strings.backendUrlSectionTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: AppSpacing.cardBorderRadius,
                  border: Border.all(color: AppColors.outlineBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _urlController,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        hintText: strings.backendUrlHint,
                        filled: true,
                        fillColor: AppColors.surfaceWhite,
                        border: OutlineInputBorder(
                          borderRadius: AppSpacing.badgeBorderRadius,
                          borderSide:
                              const BorderSide(color: AppColors.outlineBorder),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: () async {
                        final saved = await ref
                            .read(apiBaseUrlProvider.notifier)
                            .setBaseUrl(_urlController.text);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              saved
                                  ? strings.urlSavedNotice
                                  : 'Invalid URL — use http:// or https:// with a host.',
                            ),
                            backgroundColor: saved
                                ? AppColors.primaryTeal
                                : AppColors.emergencyRed,
                          ),
                        );
                      },
                      child: Text(strings.saveUrlButton),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // 4. Sync Status Summary + Sync Now
              Text(
                strings.syncSectionTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: AppSpacing.cardBorderRadius,
                  border: Border.all(color: AppColors.outlineBorder),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.pendingCasesLabel(pendingCount),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            syncState.isOnline
                                ? strings.onlineStatusBanner
                                : strings.offlineStatusBanner,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const SyncButton(),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageOptionTile extends StatelessWidget {
  const _LanguageOptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: AppSpacing.cardBorderRadius,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryTeal : AppColors.surfaceCard,
          borderRadius: AppSpacing.cardBorderRadius,
          border: Border.all(
            color: selected ? AppColors.primaryTeal : AppColors.outlineBorder,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color:
                      selected ? AppColors.surfaceWhite : AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
      ),
    );
  }
}
