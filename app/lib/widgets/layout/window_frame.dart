import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/core/window/window.dart';
import '../../stores/providers.dart';
import '../../stores/window.dart';
import '../../utils/window_resize.dart';

/// Draggable strip for the custom title bar. The native backend starts the
/// compositor's move loop, so the window keeps following the pointer even when
/// the Flutter frame is busy. Double-click toggles maximize like a title bar.
class WindowMoveArea extends ConsumerWidget {
  const WindowMoveArea({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (_) {
        final client = ref.read(coreClientProvider);
        if (client != null) unawaited(client.startWindowDrag());
      },
      onDoubleTap: () {
        final client = ref.read(coreClientProvider);
        if (client == null) return;
        unawaited(
          ref
              .read(windowMaximizedProvider.notifier)
              .toggle(client.setWindowMaximized),
        );
      },
      child: child,
    );
  }
}

/// Eight native resize hot zones around the window content.
///
/// `enableResizeEdges` selects a subset (caption mode keeps the native frame on
/// Windows, so only the top edge needs a Flutter hit area). When no edge is
/// passed every side is enabled.
class WindowResizeArea extends ConsumerWidget {
  const WindowResizeArea({
    super.key,
    required this.child,
    this.enableResizeEdges,
    this.resizeEdgeSize = 8,
  });

  final Widget child;
  final Set<WindowResizeEdge>? enableResizeEdges;
  final double resizeEdgeSize;

  bool _enabled(WindowResizeEdge edge) =>
      enableResizeEdges?.contains(edge) ?? true;

  Widget _handle(WindowResizeEdge edge, MouseCursor cursor) =>
      _ResizeHandle(edge: edge, cursor: cursor);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(windowControlAvailableProvider)) return child;
    final size = resizeEdgeSize;
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        if (_enabled(WindowResizeEdge.topLeft))
          Positioned(
            left: 0,
            top: 0,
            width: size,
            height: size,
            child: _handle(
              WindowResizeEdge.topLeft,
              SystemMouseCursors.resizeUpLeft,
            ),
          ),
        if (_enabled(WindowResizeEdge.topRight))
          Positioned(
            right: 0,
            top: 0,
            width: size,
            height: size,
            child: _handle(
              WindowResizeEdge.topRight,
              SystemMouseCursors.resizeUpRight,
            ),
          ),
        if (_enabled(WindowResizeEdge.bottomLeft))
          Positioned(
            left: 0,
            bottom: 0,
            width: size,
            height: size,
            child: _handle(
              WindowResizeEdge.bottomLeft,
              SystemMouseCursors.resizeDownLeft,
            ),
          ),
        if (_enabled(WindowResizeEdge.bottomRight))
          Positioned(
            right: 0,
            bottom: 0,
            width: size,
            height: size,
            child: _handle(
              WindowResizeEdge.bottomRight,
              SystemMouseCursors.resizeDownRight,
            ),
          ),
        if (_enabled(WindowResizeEdge.top))
          Positioned(
            left: size,
            right: size,
            top: 0,
            height: size,
            child: _handle(WindowResizeEdge.top, SystemMouseCursors.resizeUp),
          ),
        if (_enabled(WindowResizeEdge.bottom))
          Positioned(
            left: size,
            right: size,
            bottom: 0,
            height: size,
            child: _handle(
              WindowResizeEdge.bottom,
              SystemMouseCursors.resizeDown,
            ),
          ),
        if (_enabled(WindowResizeEdge.left))
          Positioned(
            left: 0,
            top: size,
            bottom: size,
            width: size,
            child: _handle(
              WindowResizeEdge.left,
              SystemMouseCursors.resizeLeft,
            ),
          ),
        if (_enabled(WindowResizeEdge.right))
          Positioned(
            right: 0,
            top: size,
            bottom: size,
            width: size,
            child: _handle(
              WindowResizeEdge.right,
              SystemMouseCursors.resizeRight,
            ),
          ),
      ],
    );
  }
}

/// One edge handle: prefer the native modal resize; fall back to applying
/// pointer deltas through `setSize` / `setPosition` when the platform cannot
/// start one (macOS).
class _ResizeHandle extends ConsumerStatefulWidget {
  const _ResizeHandle({required this.edge, required this.cursor});

  final WindowResizeEdge edge;
  final MouseCursor cursor;

  @override
  ConsumerState<_ResizeHandle> createState() => _ResizeHandleState();
}

class _ResizeHandleState extends ConsumerState<_ResizeHandle> {
  bool _native = false;
  WindowRect? _start;
  int _dx = 0;
  int _dy = 0;

  Future<void> _onStart(DragStartDetails _) async {
    _native = false;
    _start = null;
    _dx = 0;
    _dy = 0;
    final client = ref.read(coreClientProvider);
    if (client == null) return;
    if (await client.startWindowResize(widget.edge)) {
      if (mounted) _native = true;
      return;
    }
    final state = await client.getWindowState();
    if (!mounted || state == null || !state.geometryKnown) return;
    _start = WindowRect(
      x: state.x,
      y: state.y,
      width: state.width,
      height: state.height,
    );
  }

  void _onUpdate(DragUpdateDetails details) {
    final start = _start;
    if (_native || start == null) return;
    _dx += details.delta.dx.round();
    _dy += details.delta.dy.round();
    final rect = resizeWindowRect(
      edge: widget.edge,
      start: start,
      dx: _dx,
      dy: _dy,
    );
    final client = ref.read(coreClientProvider);
    if (client == null) return;
    unawaited(client.resizeWindow(rect.width, rect.height));
    if (rect.x != start.x || rect.y != start.y) {
      unawaited(client.moveWindow(rect.x, rect.y));
    }
  }

  void _onEnd() {
    _native = false;
    _start = null;
    _dx = 0;
    _dy = 0;
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: widget.cursor,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (details) => unawaited(_onStart(details)),
        onPanUpdate: _onUpdate,
        onPanEnd: (_) => _onEnd(),
        onPanCancel: _onEnd,
      ),
    );
  }
}
