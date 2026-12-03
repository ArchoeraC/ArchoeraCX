import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/core/window/window.dart';
import '../stores/appearance.dart';
import '../stores/providers.dart';
import '../stores/window.dart';
import '../theme/tokens.dart';
import '../widgets/layout/window_controls.dart';
import '../widgets/layout/window_frame.dart';
import '../utils/window_resize.dart';

/// Applies the persisted decoration mode to the native window and installs the
/// resize hot zones when the shell owns the frame.
class DesktopWindowFrame extends ConsumerStatefulWidget {
  const DesktopWindowFrame({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<DesktopWindowFrame> createState() => _DesktopWindowFrameState();
}

class _DesktopWindowFrameState extends ConsumerState<DesktopWindowFrame> {
  WindowDecorMode? _applied;
  bool _configured = false;

  void _schedule(VoidCallback action) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      action();
    });
  }

  Set<WindowResizeEdge>? _edges(WindowDecorMode mode) {
    if (Platform.isLinux) return null;
    if (Platform.isWindows) {
      if (mode == WindowDecorMode.caption) {
        return const {
          WindowResizeEdge.topLeft,
          WindowResizeEdge.top,
          WindowResizeEdge.topRight,
        };
      }
      return null;
    }
    // macOS keeps its native edge resize even without a title bar.
    return const <WindowResizeEdge>{};
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(
      appearanceProvider.select((appearance) => appearance.windowDecor),
    );
    final available = ref.watch(windowControlAvailableProvider);

    if (available && !_configured) {
      _configured = true;
      _schedule(() {
        ref
            .read(coreClientProvider)
            ?.setWindowMinSize(windowMinWidth, windowMinHeight);
      });
    }
    if (available && _applied != mode) {
      _applied = mode;
      _schedule(() => ref.read(coreClientProvider)?.setWindowDecor(mode));
    }

    if (!available || mode == WindowDecorMode.system) return widget.child;
    final edges = _edges(mode);
    if (mode == WindowDecorMode.caption) {
      // Caption keeps the native frame but replaces the title bar with a
      // separate 32 px strip, matching Mvsync instead of shrinking the shell's
      // own top bar.
      return WindowResizeArea(
        enableResizeEdges: edges,
        child: Column(
          children: [
            _CaptionBar(showControls: !Platform.isMacOS),
            Expanded(child: widget.child),
          ],
        ),
      );
    }
    return WindowResizeArea(enableResizeEdges: edges, child: widget.child);
  }
}

/// Compact title strip used by `WindowDecorMode.caption`.
///
/// macOS keeps its native traffic lights, so only the drag area is drawn
/// there; Windows and Linux get the custom button group on the right.
class _CaptionBar extends StatelessWidget {
  const _CaptionBar({required this.showControls});

  final bool showControls;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return SizedBox(
      height: Platform.isMacOS ? 28 : 32,
      child: ColoredBox(
        color: tokens.bg,
        child: Row(
          children: [
            Expanded(child: WindowMoveArea(child: const SizedBox.expand())),
            if (showControls)
              const Padding(
                padding: EdgeInsets.only(right: 6),
                child: Center(child: WindowControls(compact: true)),
              ),
          ],
        ),
      ),
    );
  }
}
