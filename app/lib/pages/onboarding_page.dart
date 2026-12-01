import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/desktop_integration.dart';
import '../l10n/generated/app_localizations.dart';
import '../stores/onboarding.dart';
import '../stores/settings.dart';
import '../theme/icons/app_icons.dart';
import '../theme/tokens.dart';
import '../widgets/common/app_panel.dart';
import '../widgets/common/safe_url.dart';

/// Official Minecraft EULA. The launcher must not bundle the agreement text
/// itself (it is Mojang's copy); it links to the canonical page instead.
const _eulaUrl = 'https://www.minecraft.net/en-us/eula';

/// First-run surface: accept the Minecraft EULA and confirm where instances
/// are stored before the shell or any native task is reachable.
///
/// The route only appears while [needsOnboarding] returns true. Completing it
/// records the consent version and saves the chosen instances root through the
/// C# settings module, so the rest of the app starts from a user decision
/// instead of a silent default.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key, this.onQuit, this.onComplete});

  /// Test seams. Production leaves both null: quitting goes through the shared
  /// window-close path and completing navigates to the dashboard.
  final Future<void> Function()? onQuit;
  final VoidCallback? onComplete;

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  bool _accepted = false;
  bool _saving = false;
  String? _pickedRoot;
  bool _showError = false;

  Future<void> _chooseRoot(AppLocalizations l10n) async {
    final selected = await getDirectoryPath(
      confirmButtonText: l10n.settingsChooseFolder,
    );
    if (selected == null || !mounted) return;
    setState(() {
      _pickedRoot = selected;
      _showError = false;
    });
  }

  Future<void> _quit() async {
    if (_saving) return;
    final quit = widget.onQuit;
    if (quit != null) {
      await quit();
      return;
    }
    await quitApplication();
  }

  Future<void> _continue() async {
    if (!_accepted || _saving) return;
    setState(() {
      _saving = true;
      _showError = false;
    });
    try {
      final current = ref.read(appSettingsProvider).value;
      final settings = current ?? (await ref.read(appSettingsProvider.future))!;
      final target = _pickedRoot?.trim();
      if (target != null &&
          target.isNotEmpty &&
          target != settings.instancesRoot) {
        await ref.read(appSettingsProvider.notifier).setInstancesRoot(target);
      }
      await markOnboardingComplete();
      if (!mounted) return;
      final complete = widget.onComplete;
      if (complete != null) {
        complete();
      } else {
        context.go('/');
      }
    } catch (_) {
      if (mounted) setState(() => _showError = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final settings = ref.watch(appSettingsProvider).value;
    final root = _pickedRoot ?? settings?.instancesRoot ?? '';

    return Scaffold(
      backgroundColor: tokens.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: AppPanel(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Image.asset(
                          'assets/branding/archoera_icon_256.png',
                          width: 48,
                          height: 48,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            l10n.onboardingTitle,
                            style: theme.textTheme.headlineSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      l10n.onboardingIntro,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _SectionTitle(
                      icon: AppIcons.check,
                      title: l10n.onboardingEulaTitle,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.onboardingEulaBody,
                      style: theme.textTheme.bodyMedium,
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => unawaited(launchWebUrl(_eulaUrl)),
                        icon: Icon(
                          AppIcons.externalLink,
                          size: 16,
                          color: tokens.accent,
                        ),
                        label: Text(l10n.onboardingEulaOpen),
                      ),
                    ),
                    InkWell(
                      onTap: _saving
                          ? null
                          : () => setState(() => _accepted = !_accepted),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xxs,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Checkbox(
                              key: const Key('onboardingEulaCheckbox'),
                              value: _accepted,
                              onChanged: _saving
                                  ? null
                                  : (value) => setState(
                                      () => _accepted = value ?? false,
                                    ),
                            ),
                            const SizedBox(width: AppSpacing.xxs),
                            Expanded(
                              child: Text(
                                l10n.onboardingEulaAccept,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _SectionTitle(
                      icon: AppIcons.folder,
                      title: l10n.onboardingStorageTitle,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.onboardingStorageBody,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: tokens.surface2,
                        border: Border.all(color: tokens.border),
                      ),
                      child: Text(
                        root.isEmpty ? '—' : root,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: root.isEmpty
                              ? tokens.textSecondary
                              : tokens.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton.icon(
                      key: const Key('onboardingChooseRoot'),
                      onPressed: _saving ? null : () => _chooseRoot(l10n),
                      icon: Icon(AppIcons.folder, size: 16),
                      label: Text(l10n.settingsChooseFolder),
                    ),
                    if (_showError) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.onboardingSaveFailed,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tokens.danger,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      children: [
                        OutlinedButton(
                          key: const Key('onboardingQuit'),
                          onPressed: _saving ? null : _quit,
                          child: Text(l10n.onboardingQuit),
                        ),
                        const Spacer(),
                        FilledButton(
                          key: const Key('onboardingContinue'),
                          onPressed: _accepted && !_saving ? _continue : null,
                          child: _saving
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(l10n.onboardingContinue),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      children: [
        Icon(icon, size: 18, color: tokens.accent),
        const SizedBox(width: AppSpacing.xs),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}
