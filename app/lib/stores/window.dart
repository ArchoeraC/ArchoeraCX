import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/core/core_event.dart';
import '../services/core/window/window.dart';
import 'providers.dart';

/// Starts the native window watcher once and reports whether the backend can
/// control the runner window. The watch call is idempotent, so the title bar,
/// the desktop integration and the settings preview may all depend on it.
final windowBackendProvider = FutureProvider<WindowWatchStatus?>((ref) async {
  final client = ref.watch(coreClientProvider);
  if (client == null) return null;
  try {
    return await client.startWindowEvents();
  } catch (_) {
    return null;
  }
});

/// Whether the shell may replace the native title bar and render its own
/// window buttons / resize hot zones.
final windowControlAvailableProvider = Provider<bool>((ref) {
  final status = ref.watch(windowBackendProvider).value;
  return status?.available ?? false;
});

/// Latest native window snapshot, kept live by `system.window` domain events.
///
/// Starts with a one-shot read so a fresh page has the current maximize /
/// hidden state before the first event arrives.
final windowStateProvider = StreamProvider<WindowState?>((ref) {
  final client = ref.watch(coreClientProvider);
  if (client == null) return Stream<WindowState?>.value(null);

  final controller = StreamController<WindowState?>();
  var closed = false;
  WindowState? latest;

  void emit(WindowState state) {
    latest = state;
    if (!closed) controller.add(state);
  }

  Future<void> load() async {
    try {
      final state = await client.getWindowState();
      if (state != null) emit(state);
    } catch (_) {
      // Older cores do not implement system.window; controls stay hidden.
    }
  }

  final subscription = client.events
      .where(
        (event) =>
            event.type == CoreEventType.domain &&
            event.payload['kind'] == 'system.window',
      )
      .listen((event) {
        final state = WindowState.tryParse(event.payload);
        if (state != null && state != latest) emit(state);
      });

  unawaited(load());

  ref.onDispose(() {
    closed = true;
    unawaited(subscription.cancel());
    unawaited(controller.close());
  });

  return controller.stream;
});

/// Maximize state shared by the caption buttons and the draggable title area.
///
/// The native snapshot can arrive a frame after `setMaximized`, and an
/// undecorated GTK window may not report `maximized` reliably. The controller
/// applies the requested state immediately (icon + next click direction) and
/// only lets native events correct it while no toggle is in flight.
class WindowMaximizedController extends Notifier<bool?> {
  bool _toggling = false;
  DateTime? _ignoreNativeUntil;

  bool get _ignoreNative =>
      _toggling || (_ignoreNativeUntil?.isAfter(DateTime.now()) ?? false);

  @override
  bool? build() {
    ref.listen(windowStateProvider, (previous, next) {
      if (_ignoreNative) return;
      final maximized = next.value?.maximized;
      if (maximized != null) state = maximized;
    });
    unawaited(_loadInitial());
    return null;
  }

  Future<void> _loadInitial() async {
    try {
      final snapshot = await ref.read(coreClientProvider)?.getWindowState();
      if (!ref.mounted || _toggling || state != null) return;
      if (snapshot != null) state = snapshot.maximized;
    } catch (_) {
      // The event stream remains the primary source.
    }
  }

  /// Flips the shared state immediately, then asks the native backend to apply
  /// it. Native snapshots arriving during the call describe the old state on
  /// some WMs, so they are ignored until the request settles.
  Future<void> toggle(Future<bool> Function(bool) setMaximized) async {
    final current =
        state ?? ref.read(windowStateProvider).value?.maximized ?? false;
    final next = !current;
    _toggling = true;
    state = next;
    try {
      final applied = await setMaximized(next);
      if (!applied) state = !next;
    } catch (_) {
      state = !next;
    } finally {
      _toggling = false;
      // A snapshot queued before the WM applied the request must not flip the
      // button back and force the user to click twice.
      _ignoreNativeUntil = DateTime.now().add(
        const Duration(milliseconds: 600),
      );
    }
  }
}

final windowMaximizedProvider =
    NotifierProvider<WindowMaximizedController, bool?>(
      WindowMaximizedController.new,
    );
