import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/desktop_integration.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../stores/providers.dart';
import '../../stores/window.dart';
import '../../theme/icons/app_icons.dart';
import '../../theme/tokens.dart';

/// Minimize / maximize / close controls for the in-app title bar.
///
/// [compact] is used by the 32 px caption strip; the regular size is used when
/// the buttons sit inside the 64 px shell top bar (borderless mode).
/// [withDivider] mirrors the Mvsync layout: a hairline separates the page
/// action (task center) from the window buttons.
class WindowControls extends ConsumerWidget {
  const WindowControls({
    super.key,
    this.compact = false,
    this.withDivider = false,
  });

  final bool compact;
  final bool withDivider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final client = ref.watch(coreClientProvider);
    final state = ref.watch(windowStateProvider).value;
    final maximized =
        ref.watch(windowMaximizedProvider) ?? state?.maximized ?? false;
    if (client == null) return const SizedBox.shrink();

    final buttonSize = compact ? 30.0 : 36.0;
    final iconSize = compact ? 15.0 : 18.0;

    Widget button({
      required String tooltip,
      required IconData icon,
      required VoidCallback onPressed,
      Color? hoverColor,
    }) {
      return IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: Icon(icon, size: iconSize),
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        constraints: BoxConstraints.tightFor(
          width: buttonSize,
          height: buttonSize,
        ),
        style: IconButton.styleFrom(
          foregroundColor: tokens.textSecondary,
          hoverColor: hoverColor ?? tokens.hoverFill,
          shape: const CircleBorder(),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (withDivider) ...[
          const SizedBox(width: 6),
          Container(
            width: 1,
            height: 20,
            color: tokens.border.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 6),
        ],
        button(
          tooltip: l10n.windowMinimize,
          icon: AppIcons.windowMinimize,
          onPressed: () => unawaited(client.minimizeWindow()),
        ),
        const SizedBox(width: 2),
        button(
          tooltip: maximized ? l10n.windowRestore : l10n.windowMaximize,
          icon: maximized ? AppIcons.windowRestore : AppIcons.windowMaximize,
          onPressed: () => unawaited(
            ref
                .read(windowMaximizedProvider.notifier)
                .toggle(client.setWindowMaximized),
          ),
        ),
        const SizedBox(width: 2),
        button(
          tooltip: l10n.windowClose,
          icon: AppIcons.close,
          hoverColor: tokens.danger.withValues(alpha: 0.14),
          onPressed: () => unawaited(quitApplication()),
        ),
      ],
    );
  }
}
