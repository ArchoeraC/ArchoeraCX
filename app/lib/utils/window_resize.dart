import '../services/core/window/window.dart';

/// Minimum launcher window size in logical pixels. Kept in one place so the
/// manual resize fallback and the native minimum-size hint agree.
const int windowMinWidth = 640;
const int windowMinHeight = 420;

/// Logical window rectangle with the top-left as origin.
class WindowRect {
  const WindowRect({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final int x;
  final int y;
  final int width;
  final int height;

  WindowRect copyWith({int? x, int? y, int? width, int? height}) => WindowRect(
    x: x ?? this.x,
    y: y ?? this.y,
    width: width ?? this.width,
    height: height ?? this.height,
  );
}

/// Pure geometry for the fallback resize path (macOS and any backend that
/// cannot start a native modal resize). The opposite edge stays fixed when the
/// minimum size is reached.
WindowRect resizeWindowRect({
  required WindowResizeEdge edge,
  required WindowRect start,
  required int dx,
  required int dy,
  int minWidth = windowMinWidth,
  int minHeight = windowMinHeight,
}) {
  final left =
      edge == WindowResizeEdge.topLeft ||
      edge == WindowResizeEdge.left ||
      edge == WindowResizeEdge.bottomLeft;
  final right =
      edge == WindowResizeEdge.topRight ||
      edge == WindowResizeEdge.right ||
      edge == WindowResizeEdge.bottomRight;
  final top =
      edge == WindowResizeEdge.topLeft ||
      edge == WindowResizeEdge.top ||
      edge == WindowResizeEdge.topRight;
  final bottom =
      edge == WindowResizeEdge.bottomLeft ||
      edge == WindowResizeEdge.bottom ||
      edge == WindowResizeEdge.bottomRight;

  var x = start.x;
  var y = start.y;
  var width = start.width;
  var height = start.height;

  if (left) {
    final proposed = start.width - dx;
    if (proposed < minWidth) {
      width = minWidth;
      x = start.x + start.width - minWidth;
    } else {
      width = proposed;
      x = start.x + dx;
    }
  } else if (right) {
    width = start.width + dx;
    if (width < minWidth) width = minWidth;
  }

  if (top) {
    final proposed = start.height - dy;
    if (proposed < minHeight) {
      height = minHeight;
      y = start.y + start.height - minHeight;
    } else {
      height = proposed;
      y = start.y + dy;
    }
  } else if (bottom) {
    height = start.height + dy;
    if (height < minHeight) height = minHeight;
  }

  return WindowRect(x: x, y: y, width: width, height: height);
}
