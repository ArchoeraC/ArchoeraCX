import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:tray_manager/tray_manager.dart' as tray;

import '../l10n/generated/app_localizations.dart';
import '../services/core/core_client.dart';
import '../services/core/core_event.dart';
import '../stores/locale.dart';
import '../stores/preferences.dart';

/// 32x32 PNG tray icon. Windows only accepts PNG (and ICO) for tray images,
/// so this asset must stay a PNG.
const _trayIconAsset = 'assets/branding/tray_icon.png';

/// Set once the integration has started, so repeated calls are cheap no-ops.
bool _setupStarted = false;

/// True once a tray icon exists and can bring the window back.
bool _trayReady = false;

/// Whether a hidden window can be restored through the tray icon.
///
/// Callers that hide the window on their own (for example the "hide after
/// launch" preference) must check this first, otherwise there would be no way
/// back to the launcher.
bool get isTrayAvailable => _trayReady;

/// Set before tearing the window down so the close request we trigger ourselves
/// is not intercepted again.
bool _quitRequested = false;

/// Native core used for window control. Without it the launcher keeps the
/// runner's native close behaviour and the tray can only quit.
CoreClient? _client;

/// Subscribes to native close requests (`system.window.close`).
StreamSubscription<CoreEvent>? _closeSubscription;

// The native wrappers free their handle when collected, so every object the
// tray still points at is kept reachable for the life of the process.
final List<Object> _trayResources = <Object>[];
final List<tray.ListenerId> _trayListenerIds = <tray.ListenerId>[];

/// Wires up the system tray and the "close to tray" window behaviour.
///
/// Safe to call more than once and never throws: a missing tray host (for
/// example GNOME without the AppIndicator extension, or a headless session)
/// leaves the launcher with its default behaviour, where closing the window
/// quits the application.
Future<void> setupDesktopIntegration(CoreClient? client) async {
  if (_setupStarted) return;
  _setupStarted = true;
  if (kIsWeb) return;
  _client = client;

  if (client != null) {
    await _startWindowWatcher(client);
  }

  await _setUpTray();
}

/// Starts native close interception and the close-request stream.
///
/// The watcher is idempotent; the settings preview may already have started
/// it. A core without a window backend simply keeps the runner's own close
/// path, so this failure only disables close-to-tray.
Future<void> _startWindowWatcher(CoreClient client) async {
  try {
    final status = await client.startWindowEvents();
    if (!status.watching) {
      _logFailure(
        'window close interception unavailable',
        status.backend,
        StackTrace.current,
      );
      return;
    }
    _closeSubscription = client.events
        .where(
          (event) =>
              event.type == CoreEventType.domain &&
              event.payload['kind'] == 'system.window.close',
        )
        .listen((_) => unawaited(_handleCloseRequest()));
  } catch (error, stackTrace) {
    _logFailure('window close interception unavailable', error, stackTrace);
  }
}

/// Creates the tray icon with an explicit context menu.
///
/// The menu is always declared: on Windows the tray icon shows no menu at all
/// unless [tray.TrayIcon.setContextMenu] is called, even for the right click.
Future<void> _setUpTray() async {
  try {
    if (!tray.TrayManager.instance.isSupported()) return;

    final trayIcon = tray.TrayIcon.create();
    if (trayIcon == null) return;

    final icon = tray.ImageAsset.fromAsset(_trayIconAsset);
    if (icon == null) {
      trayIcon.dispose();
      return;
    }

    final l10n = await _loadLocalizations();
    final menu = _createTrayMenu(l10n);
    if (menu == null) {
      icon.dispose();
      trayIcon.dispose();
      return;
    }

    trayIcon
      ..icon = icon
      ..setTooltip(l10n.appName)
      // Left click shows the window; only the right click opens the menu.
      ..setContextMenuTrigger(tray.ContextMenuTrigger.rightClicked)
      ..setContextMenu(menu)
      ..setVisible(true);

    _trayResources.addAll(<Object>[icon, menu, trayIcon]);
    _trayListenerIds.add(trayIcon.addListener(_onTrayEvent));
    _trayReady = true;
  } catch (error, stackTrace) {
    _logFailure('system tray unavailable', error, stackTrace);
  }
}

/// Builds "Show window / --- / Quit" for the tray.
///
/// Built once per launch with the language selected at startup; changing the
/// UI language later applies on the next launch, like the tray itself.
tray.Menu? _createTrayMenu(AppLocalizations l10n) {
  final menu = tray.Menu.create();
  if (menu == null) return null;

  final showItem = tray.MenuItem.createWithLabelAndType(
    l10n.trayShow,
    tray.MenuItemType.normal,
  );
  if (showItem == null) {
    menu.dispose();
    return null;
  }
  showItem.addListener((event) {
    if (event is tray.MenuItemClickedEvent) unawaited(activateMainWindow());
  });
  menu.addItem(showItem);

  menu.addSeparator();

  final quitItem = tray.MenuItem.createWithLabelAndType(
    l10n.trayQuit,
    tray.MenuItemType.normal,
  );
  if (quitItem == null) {
    menu.dispose();
    showItem.dispose();
    return null;
  }
  quitItem.addListener((event) {
    if (event is tray.MenuItemClickedEvent) unawaited(quitApplication());
  });
  menu.addItem(quitItem);

  _trayResources.addAll(<Object>[showItem, quitItem]);
  return menu;
}

/// Releases every native tray handle.
///
/// `nativeapi` keeps tray handles in process-wide tables that are torn down by
/// static destructors after `main` returns. Releasing the icon and its menu
/// explicitly on the quit path keeps those tables empty, which avoids the
/// intermittent segmentation fault in `TrayIcon::~Impl` during exit.
void shutdownDesktopIntegration() {
  if (!_setupStarted) return;
  _trayReady = false;

  for (final resource in _trayResources.reversed) {
    try {
      switch (resource) {
        case tray.TrayIcon icon:
          icon.dispose();
        case tray.Menu menu:
          menu.dispose();
        case tray.MenuItem item:
          item.dispose();
        case tray.Image image:
          image.dispose();
      }
    } catch (_) {
      // Native teardown must never make quitting fail.
    }
  }

  _trayResources.clear();
  _trayListenerIds.clear();
}

/// Resolves the tray menu language without a [BuildContext].
Future<AppLocalizations> _loadLocalizations() async =>
    AppLocalizations.delegate.load(await resolveStartupLocale());

void _onTrayEvent(tray.TrayIconEvent event) {
  // Linux panels own tray clicks and only open the menu, so this covers
  // Windows and macOS. The right click also shows the window; the menu itself
  // is opened by the native side through `contextMenuTrigger`.
  if (event is tray.TrayIconClickedEvent ||
      event is tray.TrayIconDoubleClickedEvent ||
      event is tray.TrayIconRightClickedEvent) {
    unawaited(activateMainWindow());
  }
}

/// Brings the existing window forward, restoring it from minimized or hidden
/// state. Shared by the tray and the single-instance activation event.
Future<void> activateMainWindow() async {
  if (_quitRequested) return;
  final client = _client;
  if (client == null) return;
  try {
    await client.restoreWindow();
    await client.showWindow();
    await client.activateWindow();
  } catch (error, stackTrace) {
    _logFailure('cannot show the main window', error, stackTrace);
  }
}

/// Hides the launcher window, for example while a launched game runs.
///
/// Callers must check [isTrayAvailable] first: without a tray icon a hidden
/// window could not be brought back.
Future<void> hideMainWindow() async {
  try {
    await _client?.hideWindow();
  } catch (error, stackTrace) {
    _logFailure('cannot hide the main window', error, stackTrace);
  }
}

/// Hides and exits a secondary process before it builds a widget tree.
///
/// The primary has already received the activation message. Exiting here
/// prevents a second visible window, tray icon and widget tree from being
/// created.
Future<void> exitSecondaryInstance() async {
  try {
    await _client?.hideWindow();
  } catch (_) {
    // The process must exit even when the window backend is unavailable.
  }
  exit(0);
}

/// Answers a native close request (title-bar button / Alt+F4 / ⌘Q).
///
/// The native side has already stopped the close from destroying the window;
/// this decides whether the process hides to the tray or exits.
Future<void> _handleCloseRequest() async {
  if (_quitRequested) return;

  var closeToTray = false;
  try {
    closeToTray = await readCloseToTrayPreference();
  } catch (_) {
    // A missing preference store keeps the default (quit).
  }

  if (closeToTray && _trayReady) {
    // Hiding keeps the engine, the task pump and every download alive.
    await hideMainWindow();
    return;
  }
  await quitApplication();
}

/// Ends the process after the window watcher is stopped.
///
/// Closing the GTK window triggers the embedder's known teardown race
/// (FlView / implicit view removal), so the clean path stops intercepting
/// native requests and exits; the OS reclaims the window and the runner.
@visibleForTesting
Future<void> finishQuit({
  required Future<void> Function() stopWindow,
  required void Function(int exitCode) quitProcess,
}) async {
  try {
    await stopWindow();
  } catch (_) {
    // The process must exit even if a native call is already gone.
  }
  await Future<void>.delayed(Duration.zero);
  quitProcess(0);
}

/// Closes the launcher through the same path the tray uses.
///
/// Shared by the tray menu, the title-bar close button and the
/// "quit after the game exits" monitor so every clean exit tears the window
/// down exactly once. Never throws; a failure leaves the launcher running.
Future<void> quitApplication() async {
  if (_quitRequested) return;
  _quitRequested = true;
  try {
    // Quit can be triggered from a tray menu callback; let that callback
    // unwind before freeing the menu it is currently dispatching.
    await Future<void>.delayed(Duration.zero);
    // Release the tray before the process ends; the native handle tables are
    // otherwise destroyed by static destructors that can crash during exit.
    shutdownDesktopIntegration();
    final subscription = _closeSubscription;
    _closeSubscription = null;
    await finishQuit(
      stopWindow: () async {
        await subscription?.cancel();
        await _client?.stopWindowEvents();
      },
      quitProcess: exit,
    );
  } catch (error, stackTrace) {
    _quitRequested = false;
    _logFailure('cannot close the application', error, stackTrace);
  }
}

void _logFailure(String message, Object error, StackTrace stackTrace) {
  if (!kDebugMode) return;
  debugPrint('desktop integration: $message: $error\n$stackTrace');
}
