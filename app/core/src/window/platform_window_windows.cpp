/*
 * Windows window backend (Win32).
 * SPDX-License-Identifier: AGPL-3.0-only
 *
 * Subclasses the Flutter runner's top-level window to observe state and turn
 * WM_CLOSE into a close request instead of destroying the window. Geometry
 * cross the ABI in logical pixels (DIP); the backend converts with the
 * window's DPI before calling Win32.
 *
 * Ported from ArchoeraMvsync's platform bridge (AGPL-3.0-or-later).
 */

#include "platform_window.h"

#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

#include <atomic>
#include <cstdint>

namespace archoera {
namespace {

constexpr wchar_t kFlutterClass[] = L"FLUTTER_RUNNER_WIN32_WINDOW";
constexpr LONG_PTR kFrameStyleBits =
    WS_CAPTION | WS_THICKFRAME | WS_SYSMENU | WS_MINIMIZEBOX | WS_MAXIMIZEBOX;

HWND g_hwnd = nullptr;
WNDPROC g_original_proc = nullptr;
std::atomic<bool> g_watching{false};
std::atomic<int32_t> g_min_width{0};
std::atomic<int32_t> g_min_height{0};
std::atomic<bool> g_fullscreen{false};
LONG_PTR g_fullscreen_style = 0;
WINDOWPLACEMENT g_fullscreen_placement{};
RECT g_fullscreen_rect{};

WindowCallbacks g_callbacks;
std::atomic<bool> g_callbacks_set{false};

HWND findFlutterWindow() {
  HWND hwnd = ::FindWindowW(kFlutterClass, nullptr);
  if (hwnd == nullptr) return nullptr;
  DWORD pid = 0;
  ::GetWindowThreadProcessId(hwnd, &pid);
  if (pid != ::GetCurrentProcessId()) return nullptr;
  return hwnd;
}

HWND windowHandle() {
  if (g_hwnd != nullptr) return g_hwnd;
  return findFlutterWindow();
}

UINT windowDpi(HWND hwnd) {
  using GetDpiForWindowFn = UINT(WINAPI*)(HWND);
  static GetDpiForWindowFn fn = reinterpret_cast<GetDpiForWindowFn>(
      ::GetProcAddress(::GetModuleHandleW(L"user32.dll"), "GetDpiForWindow"));
  if (fn != nullptr && hwnd != nullptr) {
    const UINT value = fn(hwnd);
    if (value >= 48 && value <= 480) return value;
  }
  return 96;
}

int32_t dipToPx(const int32_t dip, const UINT dpi) {
  return ::MulDiv(static_cast<int>(dip), static_cast<int>(dpi), 96);
}

int32_t pxToDip(const int32_t px, const UINT dpi) {
  return ::MulDiv(static_cast<int>(px), 96, static_cast<int>(dpi));
}

WindowState readState() {
  WindowState state;
  const HWND hwnd = g_hwnd != nullptr ? g_hwnd : windowHandle();
  if (hwnd == nullptr) return state;
  state.minimized = ::IsIconic(hwnd) != 0;
  state.hidden = ::IsWindowVisible(hwnd) == 0;
  state.maximized = ::IsZoomed(hwnd) != 0;
  const LONG style = ::GetWindowLongW(hwnd, GWL_STYLE);
  RECT window_rect{};
  if ((style & (WS_CAPTION | WS_THICKFRAME)) == 0 &&
      ::GetWindowRect(hwnd, &window_rect) != 0) {
    MONITORINFO info{};
    info.cbSize = sizeof(info);
    const HMONITOR monitor =
        ::MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST);
    if (monitor != nullptr && ::GetMonitorInfoW(monitor, &info) != 0) {
      const RECT& area = info.rcMonitor;
      state.fullscreen = window_rect.left <= area.left + 1 &&
                         window_rect.top <= area.top + 1 &&
                         window_rect.right >= area.right - 1 &&
                         window_rect.bottom >= area.bottom - 1;
    }
  }
  if (!state.minimized && !state.hidden) {
    const HWND foreground = ::GetForegroundWindow();
    DWORD pid = 0;
    if (foreground != nullptr) {
      ::GetWindowThreadProcessId(foreground, &pid);
    }
    state.focused = foreground != nullptr && pid == ::GetCurrentProcessId();
  }
  if (::GetWindowRect(hwnd, &window_rect) != 0) {
    const UINT dpi = windowDpi(hwnd);
    state.geometry_known = true;
    state.x = pxToDip(window_rect.left, dpi);
    state.y = pxToDip(window_rect.top, dpi);
    state.width = pxToDip(window_rect.right - window_rect.left, dpi);
    state.height = pxToDip(window_rect.bottom - window_rect.top, dpi);
  }
  return state;
}

void emitState() {
  if (!g_callbacks_set.load(std::memory_order_acquire)) return;
  const WindowState state = readState();
  const WindowCallbacks callbacks = g_callbacks;
  if (callbacks.state != nullptr) callbacks.state(callbacks.user, state);
}

void emitClose() {
  const WindowCallbacks callbacks = g_callbacks;
  if (callbacks.close != nullptr) {
    callbacks.close(callbacks.user, WindowCloseReason::close);
  }
}

LRESULT CALLBACK windowProc(HWND hwnd, UINT message, WPARAM wparam,
                            LPARAM lparam) {
  switch (message) {
    case WM_GETMINMAXINFO: {
      auto* info = reinterpret_cast<MINMAXINFO*>(lparam);
      if (info != nullptr) {
        const int32_t min_width = g_min_width.load(std::memory_order_acquire);
        const int32_t min_height = g_min_height.load(std::memory_order_acquire);
        const UINT dpi = windowDpi(hwnd);
        if (min_width > 0) info->ptMinTrackSize.x = dipToPx(min_width, dpi);
        if (min_height > 0) info->ptMinTrackSize.y = dipToPx(min_height, dpi);
      }
      break;
    }
    case WM_CLOSE:
      if (g_watching.load(std::memory_order_acquire)) {
        emitClose();
        return 0;  // Keep the window alive; Dart decides hide vs quit.
      }
      break;
    case WM_SIZE:
    case WM_STYLECHANGED:
    case WM_ACTIVATE:
    case WM_ACTIVATEAPP:
    case WM_SHOWWINDOW:
      emitState();
      break;
    default:
      break;
  }
  return ::CallWindowProcW(g_original_proc, hwnd, message, wparam, lparam);
}

bool subclassWindow() {
  if (g_hwnd != nullptr) return true;
  HWND hwnd = findFlutterWindow();
  if (hwnd == nullptr) return false;
  const auto proc = reinterpret_cast<LONG_PTR>(&windowProc);
  const LONG_PTR original = ::SetWindowLongPtrW(hwnd, GWLP_WNDPROC, proc);
  if (original == 0) return false;
  g_original_proc = reinterpret_cast<WNDPROC>(original);
  g_hwnd = hwnd;
  return true;
}

void unsubclassWindow() {
  if (g_hwnd != nullptr && g_original_proc != nullptr) {
    ::SetWindowLongPtrW(g_hwnd, GWLP_WNDPROC,
                        reinterpret_cast<LONG_PTR>(g_original_proc));
  }
  g_hwnd = nullptr;
  g_original_proc = nullptr;
}

POINT clampOriginToWorkArea(HWND hwnd, POINT want) {
  MONITORINFO info{};
  info.cbSize = sizeof(info);
  const HMONITOR monitor =
      ::MonitorFromPoint(want, MONITOR_DEFAULTTONEAREST);
  if (monitor == nullptr || ::GetMonitorInfoW(monitor, &info) == 0) return want;
  const RECT work = info.rcWork;
  RECT window_rect{};
  int width = 0;
  int height = 0;
  if (::GetWindowRect(hwnd, &window_rect) != 0) {
    width = static_cast<int>(window_rect.right - window_rect.left);
    height = static_cast<int>(window_rect.bottom - window_rect.top);
  }
  RECT target{want.x, want.y, want.x + width, want.y + height};
  RECT intersection{};
  if (::IntersectRect(&intersection, &target, &work) != 0 &&
      !::IsRectEmpty(&intersection)) {
    return want;
  }
  POINT out = want;
  const int max_x = static_cast<int>(work.right) - width;
  const int max_y = static_cast<int>(work.bottom) - height;
  if (out.x > max_x) out.x = max_x > work.left ? max_x : work.left;
  if (out.x < work.left) out.x = work.left;
  if (out.y > max_y) out.y = max_y > work.top ? max_y : work.top;
  if (out.y < work.top) out.y = work.top;
  return out;
}

class Win32Window final : public PlatformWindow {
 public:
  bool available() const override { return true; }

  bool start(const WindowCallbacks& callbacks) override {
    if (g_watching.load(std::memory_order_acquire)) return true;
    if (!subclassWindow()) return false;
    g_callbacks = callbacks;
    g_callbacks_set.store(true, std::memory_order_release);
    g_watching.store(true, std::memory_order_release);
    emitState();
    return true;
  }

  void stop() override {
    if (!g_watching.exchange(false, std::memory_order_acq_rel)) return;
    g_callbacks_set.store(false, std::memory_order_release);
    unsubclassWindow();
  }

  bool watching() const override {
    return g_watching.load(std::memory_order_acquire);
  }

  WindowState state() const override { return readState(); }

  bool show() override {
    HWND hwnd = windowHandle();
    if (hwnd == nullptr) return false;
    ::ShowWindow(hwnd, ::IsIconic(hwnd) ? SW_RESTORE : SW_SHOW);
    ::SetForegroundWindow(hwnd);
    return true;
  }

  bool hide() override {
    HWND hwnd = windowHandle();
    if (hwnd == nullptr) return false;
    ::ShowWindow(hwnd, SW_HIDE);
    return true;
  }

  bool minimize() override {
    HWND hwnd = windowHandle();
    if (hwnd == nullptr) return false;
    ::ShowWindow(hwnd, SW_MINIMIZE);
    return true;
  }

  bool restore() override {
    HWND hwnd = windowHandle();
    if (hwnd == nullptr) return false;
    if (::IsIconic(hwnd)) {
      ::ShowWindow(hwnd, SW_RESTORE);
    } else {
      ::ShowWindow(hwnd, SW_SHOW);
    }
    ::SetForegroundWindow(hwnd);
    return true;
  }

  bool activate() override {
    HWND hwnd = windowHandle();
    if (hwnd == nullptr) return false;
    if (::IsIconic(hwnd)) ::ShowWindow(hwnd, SW_RESTORE);
    ::SetForegroundWindow(hwnd);
    return true;
  }

  bool set_maximized(const bool maximized) override {
    HWND hwnd = windowHandle();
    if (hwnd == nullptr) return false;
    if (maximized) {
      if (!::IsZoomed(hwnd)) ::ShowWindow(hwnd, SW_MAXIMIZE);
    } else if (::IsZoomed(hwnd)) {
      ::ShowWindow(hwnd, SW_RESTORE);
    }
    return true;
  }

  bool set_fullscreen(const bool fullscreen) override {
    HWND hwnd = windowHandle();
    if (hwnd == nullptr) return false;
    if (fullscreen == g_fullscreen.load(std::memory_order_acquire)) return true;

    if (fullscreen) {
      g_fullscreen_style = ::GetWindowLongPtrW(hwnd, GWL_STYLE);
      g_fullscreen_placement = {};
      g_fullscreen_placement.length = sizeof(g_fullscreen_placement);
      const bool has_placement =
          ::GetWindowPlacement(hwnd, &g_fullscreen_placement) != 0;
      if (!has_placement) g_fullscreen_placement.length = 0;
      ::GetWindowRect(hwnd, &g_fullscreen_rect);
      const LONG_PTR style = g_fullscreen_style & ~kFrameStyleBits;
      ::SetWindowLongPtrW(hwnd, GWL_STYLE, style);
      MONITORINFO info{};
      info.cbSize = sizeof(info);
      const HMONITOR monitor =
          ::MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST);
      RECT target = g_fullscreen_rect;
      if (monitor != nullptr && ::GetMonitorInfoW(monitor, &info) != 0) {
        target = info.rcMonitor;
      }
      if (!::SetWindowPos(
              hwnd, HWND_TOP, target.left, target.top,
              static_cast<int>(target.right - target.left),
              static_cast<int>(target.bottom - target.top),
              SWP_FRAMECHANGED | SWP_NOOWNERZORDER | SWP_NOACTIVATE)) {
        ::SetWindowLongPtrW(hwnd, GWL_STYLE, g_fullscreen_style);
        ::SetWindowPos(hwnd, nullptr, 0, 0, 0, 0,
                       SWP_FRAMECHANGED | SWP_NOMOVE | SWP_NOSIZE |
                           SWP_NOZORDER | SWP_NOACTIVATE);
        return false;
      }
      g_fullscreen.store(true, std::memory_order_release);
    } else {
      if (g_fullscreen_style != 0) {
        ::SetWindowLongPtrW(hwnd, GWL_STYLE, g_fullscreen_style);
      }
      ::SetWindowPos(hwnd, nullptr, 0, 0, 0, 0,
                     SWP_FRAMECHANGED | SWP_NOMOVE | SWP_NOSIZE |
                         SWP_NOZORDER | SWP_NOACTIVATE);
      if (g_fullscreen_placement.length != 0) {
        ::SetWindowPlacement(hwnd, &g_fullscreen_placement);
      } else if (g_fullscreen_rect.right > g_fullscreen_rect.left) {
        ::SetWindowPos(hwnd, nullptr, g_fullscreen_rect.left,
                       g_fullscreen_rect.top,
                       static_cast<int>(g_fullscreen_rect.right -
                                       g_fullscreen_rect.left),
                       static_cast<int>(g_fullscreen_rect.bottom -
                                       g_fullscreen_rect.top),
                       SWP_NOZORDER | SWP_NOACTIVATE);
      }
      g_fullscreen.store(false, std::memory_order_release);
      g_fullscreen_style = 0;
    }
    emitState();
    return true;
  }

  bool set_size(const int32_t width, const int32_t height) override {
    HWND hwnd = windowHandle();
    if (hwnd == nullptr) return false;
    const UINT dpi = windowDpi(hwnd);
    return ::SetWindowPos(hwnd, nullptr, 0, 0, dipToPx(width, dpi),
                          dipToPx(height, dpi),
                          SWP_NOMOVE | SWP_NOZORDER | SWP_NOACTIVATE) != 0;
  }

  bool set_min_size(const int32_t width, const int32_t height) override {
    HWND hwnd = windowHandle();
    if (hwnd == nullptr) return false;
    g_min_width.store(width, std::memory_order_release);
    g_min_height.store(height, std::memory_order_release);
    if (!::IsIconic(hwnd) && !::IsZoomed(hwnd) &&
        !g_fullscreen.load(std::memory_order_acquire)) {
      RECT window_rect{};
      if (::GetWindowRect(hwnd, &window_rect) != 0) {
        const UINT dpi = windowDpi(hwnd);
        const int current_width =
            static_cast<int>(window_rect.right - window_rect.left);
        const int current_height =
            static_cast<int>(window_rect.bottom - window_rect.top);
        const int min_width = width > 0 ? dipToPx(width, dpi) : 0;
        const int min_height = height > 0 ? dipToPx(height, dpi) : 0;
        const int new_width =
            min_width > current_width ? min_width : current_width;
        const int new_height =
            min_height > current_height ? min_height : current_height;
        if (new_width != current_width || new_height != current_height) {
          ::SetWindowPos(hwnd, nullptr, 0, 0, new_width, new_height,
                         SWP_NOMOVE | SWP_NOZORDER | SWP_NOACTIVATE);
        }
      }
    }
    return true;
  }

  bool center() override {
    HWND hwnd = windowHandle();
    if (hwnd == nullptr) return false;
    RECT window_rect{};
    if (::GetWindowRect(hwnd, &window_rect) == 0) return false;
    MONITORINFO info{};
    info.cbSize = sizeof(info);
    const HMONITOR monitor =
        ::MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST);
    if (monitor == nullptr || ::GetMonitorInfoW(monitor, &info) == 0) {
      return false;
    }
    const RECT& work = info.rcWork;
    const int width = static_cast<int>(window_rect.right - window_rect.left);
    const int height = static_cast<int>(window_rect.bottom - window_rect.top);
    const int x = work.left +
                  (static_cast<int>(work.right - work.left) - width) / 2;
    const int y = work.top +
                  (static_cast<int>(work.bottom - work.top) - height) / 2;
    return ::SetWindowPos(hwnd, nullptr, x, y, 0, 0,
                          SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE) != 0;
  }

  bool set_position(const int32_t x, const int32_t y) override {
    HWND hwnd = windowHandle();
    if (hwnd == nullptr) return false;
    const UINT dpi = windowDpi(hwnd);
    POINT want{dipToPx(x, dpi), dipToPx(y, dpi)};
    const POINT at = clampOriginToWorkArea(hwnd, want);
    return ::SetWindowPos(hwnd, nullptr, at.x, at.y, 0, 0,
                          SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE) != 0;
  }

  bool set_decor(const WindowDecorMode mode) override {
    HWND hwnd = windowHandle();
    if (hwnd == nullptr) return false;
    if (g_fullscreen.load(std::memory_order_acquire)) return true;
    LONG_PTR style = ::GetWindowLongPtrW(hwnd, GWL_STYLE);
    style &= ~(kFrameStyleBits | WS_POPUP);
    switch (mode) {
      case WindowDecorMode::system:
        style |= WS_CAPTION | WS_THICKFRAME | WS_SYSMENU | WS_MINIMIZEBOX |
                 WS_MAXIMIZEBOX;
        break;
      case WindowDecorMode::caption:
        style |= WS_THICKFRAME | WS_SYSMENU | WS_MINIMIZEBOX | WS_MAXIMIZEBOX;
        break;
      case WindowDecorMode::borderless:
        break;
    }
    ::SetWindowLongPtrW(hwnd, GWL_STYLE, style);
    ::SetWindowPos(hwnd, nullptr, 0, 0, 0, 0,
                   SWP_FRAMECHANGED | SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER |
                       SWP_NOACTIVATE);
    emitState();
    return true;
  }

  bool start_drag() override {
    HWND hwnd = windowHandle();
    if (hwnd == nullptr) return false;
    ::ReleaseCapture();
    ::SendMessageW(hwnd, WM_NCLBUTTONDOWN, HTCAPTION, 0);
    return true;
  }

  bool start_resize(const WindowResizeEdge edge) override {
    HWND hwnd = windowHandle();
    if (hwnd == nullptr) return false;
    int hit = HTBORDER;
    switch (edge) {
      case WindowResizeEdge::topLeft:
        hit = HTTOPLEFT;
        break;
      case WindowResizeEdge::top:
        hit = HTTOP;
        break;
      case WindowResizeEdge::topRight:
        hit = HTTOPRIGHT;
        break;
      case WindowResizeEdge::left:
        hit = HTLEFT;
        break;
      case WindowResizeEdge::right:
        hit = HTRIGHT;
        break;
      case WindowResizeEdge::bottomLeft:
        hit = HTBOTTOMLEFT;
        break;
      case WindowResizeEdge::bottom:
        hit = HTBOTTOM;
        break;
      case WindowResizeEdge::bottomRight:
        hit = HTBOTTOMRIGHT;
        break;
    }
    ::ReleaseCapture();
    ::SendMessageW(hwnd, WM_NCLBUTTONDOWN,
                   static_cast<WPARAM>(hit), 0);
    return true;
  }

  bool request_close() override {
    emitClose();
    return true;
  }

  const char* backend() const override { return "win32"; }
};

}  // namespace

std::unique_ptr<PlatformWindow> make_platform_window() {
  return std::make_unique<Win32Window>();
}

}  // namespace archoera
