import 'dart:convert';

import '../core_transport.dart';

/// How the launcher window is decorated.
///
/// `system` keeps the native title bar; `caption` hides the title bar while
/// keeping the native frame where the platform supports it; `borderless`
/// removes the frame and lets the in-app top bar drive the window. Borderless
/// is the default, matching Mvsync; an unknown stored value also falls back to
/// it instead of silently restoring the native title bar.
enum WindowDecorMode {
  system('system'),
  caption('caption'),
  borderless('borderless');

  const WindowDecorMode(this.wireName);

  final String wireName;

  static WindowDecorMode fromWire(String? value) => switch (value) {
    'system' => WindowDecorMode.system,
    'caption' => WindowDecorMode.caption,
    'borderless' => WindowDecorMode.borderless,
    _ => WindowDecorMode.borderless,
  };
}

/// Native resize hot-zone, in the same order as the platform backends.
enum WindowResizeEdge {
  topLeft('topLeft'),
  top('top'),
  topRight('topRight'),
  left('left'),
  right('right'),
  bottomLeft('bottomLeft'),
  bottom('bottom'),
  bottomRight('bottomRight');

  const WindowResizeEdge(this.wireName);

  final String wireName;
}

/// Immutable window snapshot pushed by `system.window` events.
class WindowState {
  const WindowState({
    this.minimized = false,
    this.focused = false,
    this.maximized = false,
    this.fullscreen = false,
    this.hidden = false,
    this.geometryKnown = false,
    this.x = 0,
    this.y = 0,
    this.width = 0,
    this.height = 0,
  });

  final bool minimized;
  final bool focused;
  final bool maximized;
  final bool fullscreen;
  final bool hidden;
  final bool geometryKnown;
  final int x;
  final int y;
  final int width;
  final int height;

  @override
  bool operator ==(Object other) {
    return other is WindowState &&
        other.minimized == minimized &&
        other.focused == focused &&
        other.maximized == maximized &&
        other.fullscreen == fullscreen &&
        other.hidden == hidden &&
        other.geometryKnown == geometryKnown &&
        other.x == x &&
        other.y == y &&
        other.width == width &&
        other.height == height;
  }

  @override
  int get hashCode => Object.hash(
    minimized,
    focused,
    maximized,
    fullscreen,
    hidden,
    geometryKnown,
    x,
    y,
    width,
    height,
  );

  static WindowState? tryParse(Object? value) {
    if (value is! Map) return null;
    int intOf(String key) => value[key] is int ? value[key] as int : 0;
    bool boolOf(String key) => value[key] == true;
    return WindowState(
      minimized: boolOf('minimized'),
      focused: boolOf('focused'),
      maximized: boolOf('maximized'),
      fullscreen: boolOf('fullscreen'),
      hidden: boolOf('hidden'),
      geometryKnown: boolOf('geometryKnown'),
      x: intOf('x'),
      y: intOf('y'),
      width: intOf('width'),
      height: intOf('height'),
    );
  }
}

/// Result of starting the native window watcher.
class WindowWatchStatus {
  const WindowWatchStatus({
    required this.available,
    required this.watching,
    this.backend = '',
  });

  final bool available;
  final bool watching;
  final String backend;
}

/// Window lifecycle binding for the native core.
///
/// Every control method is best-effort: an older core or a platform without a
/// window backend answers `applied: false` instead of throwing, so the shell
/// can keep its native appearance and hide custom controls.
mixin CoreClientWindow on CoreTransport {
  Future<WindowWatchStatus> startWindowEvents() async {
    const methodName = 'system.window.watch';
    final jsonText = await runAsync(methodName);
    final decoded = decodeEnvelope(jsonText, fallbackMethod: methodName);
    final data = asMap(decoded['data'], methodName);
    return WindowWatchStatus(
      available: data['available'] == true,
      watching: data['watching'] == true,
      backend: data['backend']?.toString() ?? '',
    );
  }

  Future<bool> stopWindowEvents() =>
      tryRunBool('system.window.unwatch', dataKey: 'watching');

  Future<WindowState?> getWindowState() async {
    const methodName = 'system.window.state';
    final jsonText = await runAsync(methodName);
    final decoded = decodeEnvelope(jsonText, fallbackMethod: methodName);
    return WindowState.tryParse(decoded['data']);
  }

  Future<bool> showWindow() =>
      tryRunBool('system.window.show', dataKey: 'applied');

  Future<bool> hideWindow() =>
      tryRunBool('system.window.hide', dataKey: 'applied');

  Future<bool> minimizeWindow() =>
      tryRunBool('system.window.minimize', dataKey: 'applied');

  Future<bool> restoreWindow() =>
      tryRunBool('system.window.restore', dataKey: 'applied');

  Future<bool> activateWindow() =>
      tryRunBool('system.window.activate', dataKey: 'applied');

  Future<bool> setWindowMaximized(bool maximized) => tryRunBool(
    'system.window.setMaximized',
    paramsJson: jsonEncode(<String, Object?>{'maximized': maximized}),
    dataKey: 'applied',
  );

  Future<bool> setWindowFullscreen(bool fullscreen) => tryRunBool(
    'system.window.setFullscreen',
    paramsJson: jsonEncode(<String, Object?>{'fullscreen': fullscreen}),
    dataKey: 'applied',
  );

  Future<bool> resizeWindow(int width, int height) => tryRunBool(
    'system.window.setSize',
    paramsJson: jsonEncode(<String, Object?>{'width': width, 'height': height}),
    dataKey: 'applied',
  );

  Future<bool> setWindowMinSize(int width, int height) => tryRunBool(
    'system.window.setMinSize',
    paramsJson: jsonEncode(<String, Object?>{'width': width, 'height': height}),
    dataKey: 'applied',
  );

  Future<bool> centerWindow() =>
      tryRunBool('system.window.center', dataKey: 'applied');

  Future<bool> moveWindow(int x, int y) => tryRunBool(
    'system.window.setPosition',
    paramsJson: jsonEncode(<String, Object?>{'x': x, 'y': y}),
    dataKey: 'applied',
  );

  Future<bool> setWindowDecor(WindowDecorMode mode) => tryRunBool(
    'system.window.setDecor',
    paramsJson: jsonEncode(<String, Object?>{'mode': mode.wireName}),
    dataKey: 'applied',
  );

  Future<bool> startWindowDrag() =>
      tryRunBool('system.window.startDrag', dataKey: 'applied');

  Future<bool> startWindowResize(WindowResizeEdge edge) => tryRunBool(
    'system.window.startResize',
    paramsJson: jsonEncode(<String, Object?>{'edge': edge.wireName}),
    dataKey: 'applied',
  );

  Future<bool> requestWindowClose() =>
      tryRunBool('system.window.requestClose', dataKey: 'applied');
}
