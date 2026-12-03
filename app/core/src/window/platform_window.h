/*
 * Platform window control contract.
 * SPDX-License-Identifier: AGPL-3.0-only
 *
 * The C++ core owns the launcher window's lifecycle: decoration mode, show /
 * hide, minimize / maximize / fullscreen, geometry and native drag / resize.
 * Each platform backend implements the same interface; Dart drives it through
 * `system.window.*` methods and receives state / close-request domain events.
 *
 * The backend is a leaf: it never touches tasks or events itself. It calls the
 * callbacks supplied by core_window.cpp, which publishes immutable snapshots
 * onto the core event queue (safe from the GTK/Win32/AppKit thread).
 */

#pragma once

#include <cstdint>
#include <memory>

namespace archoera {

enum class WindowDecorMode : int32_t {
  system = 0,
  caption = 1,
  borderless = 2,
};

/// Matches GdkWindowEdge / Win32 hit-test order used by the backends.
enum class WindowResizeEdge : int32_t {
  topLeft = 0,
  top = 1,
  topRight = 2,
  left = 3,
  right = 4,
  bottomLeft = 5,
  bottom = 6,
  bottomRight = 7,
};

enum class WindowCloseReason : int32_t { close = 0, quit = 1 };

/// One immutable window snapshot. Geometry is in logical pixels and may be
/// unknown before the native window is created.
struct WindowState {
  bool minimized = false;
  bool focused = false;
  bool maximized = false;
  bool fullscreen = false;
  bool hidden = false;
  bool geometry_known = false;
  int32_t x = 0;
  int32_t y = 0;
  int32_t width = 0;
  int32_t height = 0;

  bool operator==(const WindowState& other) const {
    return minimized == other.minimized && focused == other.focused &&
           maximized == other.maximized && fullscreen == other.fullscreen &&
           hidden == other.hidden && geometry_known == other.geometry_known &&
           x == other.x && y == other.y && width == other.width &&
           height == other.height;
  }
};

struct WindowCallbacks {
  void (*state)(void* user, const WindowState& state) = nullptr;
  void (*close)(void* user, WindowCloseReason reason) = nullptr;
  void* user = nullptr;
};

class PlatformWindow {
 public:
  virtual ~PlatformWindow() = default;

  /// Whether this platform has a usable window backend. May be called before
  /// start(); a false value makes every control a silent no-op.
  virtual bool available() const = 0;

  /// Start observing the main window. Native close requests are intercepted
  /// from this point on and reported through [WindowCallbacks::close] instead
  /// of destroying the window. Idempotent.
  virtual bool start(const WindowCallbacks& callbacks) = 0;

  /// Stop observing and restore the native close/event behaviour. Idempotent.
  virtual void stop() = 0;

  virtual bool watching() const = 0;

  /// Latest snapshot. Safe from any thread; geometry fields are cached by the
  /// backend's UI-thread events.
  virtual WindowState state() const = 0;

  virtual bool show() = 0;
  virtual bool hide() = 0;
  virtual bool minimize() = 0;
  virtual bool restore() = 0;
  virtual bool activate() = 0;
  virtual bool set_maximized(bool maximized) = 0;
  virtual bool set_fullscreen(bool fullscreen) = 0;
  virtual bool set_size(int32_t width, int32_t height) = 0;
  virtual bool set_min_size(int32_t width, int32_t height) = 0;
  virtual bool center() = 0;
  virtual bool set_position(int32_t x, int32_t y) = 0;
  virtual bool set_decor(WindowDecorMode mode) = 0;
  virtual bool start_drag() = 0;
  virtual bool start_resize(WindowResizeEdge edge) = 0;
  virtual bool request_close() = 0;

  /// Diagnostic backend label, for example "gtk" or "win32".
  virtual const char* backend() const = 0;
};

/// Creates the backend for the current platform. Never returns null: missing
/// symbols / unsupported systems yield the stub backend with available() false.
std::unique_ptr<PlatformWindow> make_platform_window();

}  // namespace archoera
