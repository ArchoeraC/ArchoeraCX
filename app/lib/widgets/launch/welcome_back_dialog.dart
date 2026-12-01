import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../theme/tokens.dart';

/// The "welcome back" greeting shown after a launch when every instance has
/// been idle for [welcomeBackIdleDuration].
///
/// Kept as a widget (like the progress and failure dialogs) so the shell and
/// the tests can render the exact same surface.
class WelcomeBackDialog extends StatelessWidget {
  const WelcomeBackDialog({super.key, this.accountName});

  /// A Microsoft account wins over the current account; null shows the
  /// anonymous greeting.
  final String? accountName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = accountName;
    return AlertDialog(
      title: Text(l10n.welcomeBackTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.welcomeBackBody),
          const SizedBox(height: AppSpacing.sm),
          Text(
            name == null
                ? l10n.welcomeBackGreetingAnonymous
                : l10n.welcomeBackGreeting(name),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.welcomeBackContinue),
        ),
      ],
    );
  }
}
