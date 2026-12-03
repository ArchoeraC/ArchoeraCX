/*
 * Linux window backend: GTK 3 loaded at runtime.
 * SPDX-License-Identifier: AGPL-3.0-only
 *
 * The Flutter Linux runner owns a GtkApplicationWindow, so this backend uses
 * dlopen instead of a compile-time GTK dependency. Every control call is
 * marshalled onto the GTK main loop with g_idle_add; state is cached in
 * atomics so the ABI thread can read a snapshot without touching GTK.
 *
 * Ported from ArchoeraMvsync's platform bridge (AGPL-3.0-or-later).
 */

#include "platform_window.h"

#include <dlfcn.h>

#include <atomic>
#include <cstdint>
#include <cstring>

namespace archoera {
namespace {

constexpr int kGdkStateIconified = 1 << 1;
constexpr int kGdkHintMinSize = 1 << 1;

void* g_gtk = nullptr;
void* g_gdk = nullptr;
void* g_glib = nullptr;
void* g_gio = nullptr;
void* g_gobject = nullptr;
bool g_loaded = false;

unsigned (*g_idle_add)(int (*)(void*), void*) = nullptr;
unsigned (*g_timeout_add)(unsigned, int (*)(void*), void*) = nullptr;
int (*g_source_remove)(unsigned) = nullptr;
unsigned long (*g_signal_connect_data)(void* instance,
                                       const char* signal,
                                       void* handler,
                                       void* data,
                                       void* destroy,
                                       int flags) = nullptr;
void (*g_signal_handler_disconnect)(void* instance, unsigned long id) = nullptr;
void* (*g_application_get_default)() = nullptr;
void* (*gtk_application_get_windows)(void*) = nullptr;
int (*gtk_widget_get_visible)(void*) = nullptr;
int (*gtk_window_is_active)(void*) = nullptr;
int (*gtk_window_is_maximized)(void*) = nullptr;
int (*gtk_window_is_fullscreen)(void*) = nullptr;
void* (*gtk_widget_get_window)(void*) = nullptr;
int (*gdk_window_get_state)(void*) = nullptr;
void (*gtk_window_present)(void*) = nullptr;
unsigned (*gdk_event_get_time)(void*) = nullptr;

void (*gtk_window_resize)(void*, int, int) = nullptr;
void (*gtk_window_move)(void*, int, int) = nullptr;
void (*gtk_window_get_position)(void*, int*, int*) = nullptr;
void (*gtk_window_get_size)(void*, int*, int*) = nullptr;
void (*gtk_window_iconify)(void*) = nullptr;
void (*gtk_window_deiconify)(void*) = nullptr;
void (*gtk_window_maximize)(void*) = nullptr;
void (*gtk_window_unmaximize)(void*) = nullptr;
void (*gtk_window_fullscreen)(void*) = nullptr;
void (*gtk_window_unfullscreen)(void*) = nullptr;
void (*gtk_window_set_decorated)(void*, int) = nullptr;
void (*gtk_window_show)(void*) = nullptr;
void (*gtk_window_hide)(void*) = nullptr;
void (*gtk_window_set_geometry_hints)(void*, void*, void*, int) = nullptr;
void (*gtk_window_begin_move_drag)(void*, int, int, int, unsigned) = nullptr;
void (*gtk_window_begin_resize_drag)(void*, int, int, int, int, unsigned) =
    nullptr;
unsigned (*gtk_get_current_event_time)() = nullptr;
void* (*gdk_display_get_default)() = nullptr;
void* (*gdk_display_get_default_seat)(void*) = nullptr;
void* (*gdk_seat_get_pointer)(void*) = nullptr;
void (*gdk_device_get_position)(void*, void**, int*, int*) = nullptr;
void* (*gdk_screen_get_default)() = nullptr;
int (*gdk_screen_get_monitor_at_window)(void*, void*) = nullptr;
void (*gdk_screen_get_monitor_workarea)(void*, int, void*) = nullptr;
int (*gdk_screen_get_n_monitors)(void*) = nullptr;
void (*gdk_screen_get_monitor_geometry)(void*, int, void*) = nullptr;

struct GdkGeometryLocal {
  int32_t min_width;
  int32_t min_height;
  int32_t max_width;
  int32_t max_height;
  int32_t base_width;
  int32_t base_height;
  int32_t width_inc;
  int32_t height_inc;
  double min_aspect;
  double max_aspect;
  int32_t win_gravity;
};

struct GdkRectangleLocal {
  int32_t x;
  int32_t y;
  int32_t width;
  int32_t height;
};

struct GListLocal {
  void* data;
  GListLocal* next;
  GListLocal* prev;
};

void* g_window = nullptr;
std::atomic<bool> g_have_window{false};
unsigned g_timer = 0;
unsigned g_retry = 0;
unsigned long g_handlers[10] = {};
int g_handler_count = 0;
std::atomic<bool> g_enabled{false};
std::atomic<bool> g_minimized{false};
std::atomic<bool> g_focused{true};
std::atomic<bool> g_maximized{false};
std::atomic<bool> g_fullscreen{false};
std::atomic<bool> g_hidden{false};
std::atomic<int32_t> g_x{0};
std::atomic<int32_t> g_y{0};
std::atomic<int32_t> g_width{0};
std::atomic<int32_t> g_height{0};
std::atomic<unsigned> g_last_event_time{0};

WindowCallbacks g_callbacks;
std::atomic<bool> g_callbacks_set{false};

template <typename T>
T symbol(void* handle, const char* name) {
  return reinterpret_cast<T>(dlsym(handle, name));
}

bool load() {
  if (g_loaded) return true;
  g_gtk = dlopen("libgtk-3.so.0", RTLD_NOW);
  if (g_gtk == nullptr) g_gtk = dlopen(nullptr, RTLD_NOW);
  g_gdk = dlopen("libgdk-3.so.0", RTLD_NOW);
  if (g_gdk == nullptr) g_gdk = g_gtk;
  g_glib = dlopen("libglib-2.0.so.0", RTLD_NOW);
  if (g_glib == nullptr) g_glib = g_gtk;
  g_gio = dlopen("libgio-2.0.so.0", RTLD_NOW);
  if (g_gio == nullptr) g_gio = dlopen(nullptr, RTLD_NOW);
  if (g_gio == nullptr) g_gio = g_gtk;
  g_gobject = dlopen("libgobject-2.0.so.0", RTLD_NOW);
  if (g_gobject == nullptr) g_gobject = g_gtk;
  if (g_gtk == nullptr || g_glib == nullptr) return false;

  g_idle_add = symbol<decltype(g_idle_add)>(g_glib, "g_idle_add");
  g_timeout_add = symbol<decltype(g_timeout_add)>(g_glib, "g_timeout_add");
  g_source_remove = symbol<decltype(g_source_remove)>(g_glib, "g_source_remove");
  g_signal_connect_data = symbol<decltype(g_signal_connect_data)>(
      g_gobject, "g_signal_connect_data");
  g_signal_handler_disconnect = symbol<decltype(g_signal_handler_disconnect)>(
      g_gobject, "g_signal_handler_disconnect");
  g_application_get_default = symbol<decltype(g_application_get_default)>(
      g_gio, "g_application_get_default");
  gtk_application_get_windows = symbol<decltype(gtk_application_get_windows)>(
      g_gtk, "gtk_application_get_windows");
  gtk_widget_get_visible = symbol<decltype(gtk_widget_get_visible)>(
      g_gtk, "gtk_widget_get_visible");
  gtk_window_is_active =
      symbol<decltype(gtk_window_is_active)>(g_gtk, "gtk_window_is_active");
  gtk_window_is_maximized = symbol<decltype(gtk_window_is_maximized)>(
      g_gtk, "gtk_window_is_maximized");
  gtk_window_is_fullscreen = symbol<decltype(gtk_window_is_fullscreen)>(
      g_gtk, "gtk_window_is_fullscreen");
  gtk_widget_get_window =
      symbol<decltype(gtk_widget_get_window)>(g_gtk, "gtk_widget_get_window");
  gdk_window_get_state =
      symbol<decltype(gdk_window_get_state)>(g_gdk, "gdk_window_get_state");
  gtk_window_present =
      symbol<decltype(gtk_window_present)>(g_gtk, "gtk_window_present");
  gdk_event_get_time =
      symbol<decltype(gdk_event_get_time)>(g_gdk, "gdk_event_get_time");
  gtk_window_resize =
      symbol<decltype(gtk_window_resize)>(g_gtk, "gtk_window_resize");
  gtk_window_move = symbol<decltype(gtk_window_move)>(g_gtk, "gtk_window_move");
  gtk_window_get_position = symbol<decltype(gtk_window_get_position)>(
      g_gtk, "gtk_window_get_position");
  gtk_window_get_size =
      symbol<decltype(gtk_window_get_size)>(g_gtk, "gtk_window_get_size");
  gtk_window_iconify =
      symbol<decltype(gtk_window_iconify)>(g_gtk, "gtk_window_iconify");
  gtk_window_deiconify =
      symbol<decltype(gtk_window_deiconify)>(g_gtk, "gtk_window_deiconify");
  gtk_window_maximize =
      symbol<decltype(gtk_window_maximize)>(g_gtk, "gtk_window_maximize");
  gtk_window_unmaximize =
      symbol<decltype(gtk_window_unmaximize)>(g_gtk, "gtk_window_unmaximize");
  gtk_window_fullscreen =
      symbol<decltype(gtk_window_fullscreen)>(g_gtk, "gtk_window_fullscreen");
  gtk_window_unfullscreen = symbol<decltype(gtk_window_unfullscreen)>(
      g_gtk, "gtk_window_unfullscreen");
  gtk_window_set_decorated = symbol<decltype(gtk_window_set_decorated)>(
      g_gtk, "gtk_window_set_decorated");
  gtk_window_show = symbol<decltype(gtk_window_show)>(g_gtk, "gtk_window_show");
  gtk_window_hide = symbol<decltype(gtk_window_hide)>(g_gtk, "gtk_window_hide");
  gtk_window_set_geometry_hints = symbol<decltype(gtk_window_set_geometry_hints)>(
      g_gtk, "gtk_window_set_geometry_hints");
  gtk_window_begin_move_drag = symbol<decltype(gtk_window_begin_move_drag)>(
      g_gtk, "gtk_window_begin_move_drag");
  gtk_window_begin_resize_drag = symbol<decltype(gtk_window_begin_resize_drag)>(
      g_gtk, "gtk_window_begin_resize_drag");
  gtk_get_current_event_time = symbol<decltype(gtk_get_current_event_time)>(
      g_gtk, "gtk_get_current_event_time");
  gdk_display_get_default = symbol<decltype(gdk_display_get_default)>(
      g_gdk, "gdk_display_get_default");
  gdk_display_get_default_seat = symbol<decltype(gdk_display_get_default_seat)>(
      g_gdk, "gdk_display_get_default_seat");
  gdk_seat_get_pointer =
      symbol<decltype(gdk_seat_get_pointer)>(g_gdk, "gdk_seat_get_pointer");
  gdk_device_get_position = symbol<decltype(gdk_device_get_position)>(
      g_gdk, "gdk_device_get_position");
  gdk_screen_get_default = symbol<decltype(gdk_screen_get_default)>(
      g_gdk, "gdk_screen_get_default");
  gdk_screen_get_monitor_at_window =
      symbol<decltype(gdk_screen_get_monitor_at_window)>(
          g_gdk, "gdk_screen_get_monitor_at_window");
  gdk_screen_get_monitor_workarea =
      symbol<decltype(gdk_screen_get_monitor_workarea)>(
          g_gdk, "gdk_screen_get_monitor_workarea");
  gdk_screen_get_n_monitors = symbol<decltype(gdk_screen_get_n_monitors)>(
      g_gdk, "gdk_screen_get_n_monitors");
  gdk_screen_get_monitor_geometry =
      symbol<decltype(gdk_screen_get_monitor_geometry)>(
          g_gdk, "gdk_screen_get_monitor_geometry");

  g_loaded = g_idle_add != nullptr && g_timeout_add != nullptr &&
             g_source_remove != nullptr &&
             g_application_get_default != nullptr &&
             gtk_application_get_windows != nullptr &&
             gtk_widget_get_visible != nullptr &&
             gtk_window_is_active != nullptr &&
             gtk_widget_get_window != nullptr &&
             gdk_window_get_state != nullptr;
  return g_loaded;
}

void* find_window() {
  if (g_application_get_default == nullptr ||
      gtk_application_get_windows == nullptr) {
    return nullptr;
  }
  void* app = g_application_get_default();
  if (app == nullptr) return nullptr;
  auto* it = static_cast<GListLocal*>(gtk_application_get_windows(app));
  while (it != nullptr) {
    if (it->data != nullptr && gtk_widget_get_visible(it->data) != 0) {
      return it->data;
    }
    it = it->next;
  }
  return nullptr;
}

WindowState snapshot() {
  WindowState state;
  state.minimized = g_minimized.load(std::memory_order_acquire);
  state.focused = g_focused.load(std::memory_order_acquire);
  state.maximized = g_maximized.load(std::memory_order_acquire);
  state.fullscreen = g_fullscreen.load(std::memory_order_acquire);
  state.hidden = g_hidden.load(std::memory_order_acquire);
  const int32_t width = g_width.load(std::memory_order_acquire);
  const int32_t height = g_height.load(std::memory_order_acquire);
  state.geometry_known = g_have_window.load(std::memory_order_acquire) &&
                         width > 0 && height > 0;
  state.x = g_x.load(std::memory_order_acquire);
  state.y = g_y.load(std::memory_order_acquire);
  state.width = width;
  state.height = height;
  return state;
}

void emit() {
  if (!g_callbacks_set.load(std::memory_order_acquire)) return;
  const WindowCallbacks callbacks = g_callbacks;
  if (callbacks.state == nullptr) return;
  callbacks.state(callbacks.user, snapshot());
}

void emit_close() {
  if (!g_callbacks_set.load(std::memory_order_acquire)) return;
  const WindowCallbacks callbacks = g_callbacks;
  if (callbacks.close == nullptr) return;
  callbacks.close(callbacks.user, WindowCloseReason::close);
}

int poll(void*) {
  void* window = g_window;
  if (window == nullptr) return 1;  // G_SOURCE_CONTINUE
  const bool active = gtk_window_is_active(window) != 0;
  bool minimized = false;
  void* gdk_window = gtk_widget_get_window(window);
  if (gdk_window != nullptr) {
    minimized = (gdk_window_get_state(gdk_window) & kGdkStateIconified) != 0;
  }
  int32_t x = 0;
  int32_t y = 0;
  if (gtk_window_get_position != nullptr) {
    gtk_window_get_position(window, &x, &y);
  }
  int32_t width = 0;
  int32_t height = 0;
  if (gtk_window_get_size != nullptr) {
    gtk_window_get_size(window, &width, &height);
  }
  const bool hidden = gtk_widget_get_visible(window) == 0;
  const bool maximized =
      gtk_window_is_maximized != nullptr && gtk_window_is_maximized(window) != 0;
  const bool fullscreen = gtk_window_is_fullscreen != nullptr &&
                          gtk_window_is_fullscreen(window) != 0;

  const bool changed =
      active != g_focused.load(std::memory_order_acquire) ||
      minimized != g_minimized.load(std::memory_order_acquire) ||
      hidden != g_hidden.load(std::memory_order_acquire) ||
      maximized != g_maximized.load(std::memory_order_acquire) ||
      fullscreen != g_fullscreen.load(std::memory_order_acquire) ||
      x != g_x.load(std::memory_order_acquire) ||
      y != g_y.load(std::memory_order_acquire) ||
      (width > 0 && width != g_width.load(std::memory_order_acquire)) ||
      (height > 0 && height != g_height.load(std::memory_order_acquire));

  g_focused.store(active, std::memory_order_release);
  g_minimized.store(minimized, std::memory_order_release);
  g_hidden.store(hidden, std::memory_order_release);
  g_maximized.store(maximized, std::memory_order_release);
  g_fullscreen.store(fullscreen, std::memory_order_release);
  g_x.store(x, std::memory_order_release);
  g_y.store(y, std::memory_order_release);
  if (width > 0) g_width.store(width, std::memory_order_release);
  if (height > 0) g_height.store(height, std::memory_order_release);
  if (changed) emit();
  return 1;
}

int on_state_signal(void*, void*, void*) {
  poll(nullptr);
  return 0;
}

int on_visibility_signal(void*, void*) {
  poll(nullptr);
  return 0;
}

int on_delete_event(void*, void*, void*) {
  if (!g_enabled.load(std::memory_order_acquire)) return 0;  // FALSE
  emit_close();
  return 1;  // TRUE: keep the window alive, Dart decides
}

int on_button_press(void*, void* event, void*) {
  if (event != nullptr && gdk_event_get_time != nullptr) {
    g_last_event_time.store(gdk_event_get_time(event),
                            std::memory_order_release);
  }
  return 0;
}

void connect_signals() {
  if (g_window == nullptr || g_signal_connect_data == nullptr ||
      g_signal_handler_disconnect == nullptr || g_handler_count > 0) {
    return;
  }
  auto add = [](const char* name, void* handler) {
    if (g_handler_count >= 10) return;
    g_handlers[g_handler_count++] = g_signal_connect_data(
        g_window, name, handler, nullptr, nullptr, 0);
  };
  add("focus-in-event", reinterpret_cast<void*>(&on_state_signal));
  add("focus-out-event", reinterpret_cast<void*>(&on_state_signal));
  add("window-state-event", reinterpret_cast<void*>(&on_state_signal));
  add("configure-event", reinterpret_cast<void*>(&on_state_signal));
  add("show", reinterpret_cast<void*>(&on_visibility_signal));
  add("hide", reinterpret_cast<void*>(&on_visibility_signal));
  add("button-press-event", reinterpret_cast<void*>(&on_button_press));
  add("delete-event", reinterpret_cast<void*>(&on_delete_event));
}

void disconnect_signals() {
  if (g_window != nullptr && g_signal_handler_disconnect != nullptr) {
    for (int i = 0; i < g_handler_count; i++) {
      g_signal_handler_disconnect(g_window, g_handlers[i]);
    }
  }
  g_handler_count = 0;
}

int setup_on_main_thread(void*) {
  if (!g_enabled.load(std::memory_order_acquire)) return 0;
  g_retry = 0;
  if (g_window == nullptr) g_window = find_window();
  if (g_window == nullptr) {
    if (g_retry == 0) g_retry = g_timeout_add(500, setup_on_main_thread, nullptr);
    return 0;
  }
  g_have_window.store(true, std::memory_order_release);
  connect_signals();
  poll(nullptr);
  if (g_handler_count == 0 && g_timer == 0) {
    g_timer = g_timeout_add(500, poll, nullptr);
  }
  return 0;
}

enum class TaskOp {
  resize,
  min_size,
  center,
  move,
  iconify,
  deiconify,
  maximize,
  unmaximize,
  fullscreen,
  unfullscreen,
  decorated,
  show,
  hide,
  drag,
  resize_drag,
};

struct WindowTask {
  TaskOp op;
  int32_t a;
  int32_t b;
  // Startup decor / min-size can be queued before the runner window exists.
  // Retry briefly instead of silently dropping the command forever.
  int retries = 0;
};

void clamp_move_to_monitors(void* window, int* x, int* y) {
  if (gdk_screen_get_default == nullptr ||
      gdk_screen_get_n_monitors == nullptr ||
      gdk_screen_get_monitor_geometry == nullptr) {
    return;
  }
  void* screen = gdk_screen_get_default();
  if (screen == nullptr) return;
  const int count = gdk_screen_get_n_monitors(screen);
  if (count <= 0) return;

  GdkRectangleLocal want{*x, *y, 1, 1};
  if (gtk_window_get_size != nullptr) {
    gtk_window_get_size(window, &want.width, &want.height);
  }
  if (want.width <= 0 || want.height <= 0) return;

  bool visible = false;
  for (int i = 0; i < count && !visible; i++) {
    GdkRectangleLocal geometry{};
    gdk_screen_get_monitor_geometry(screen, i, &geometry);
    visible = want.x < geometry.x + geometry.width &&
              want.x + want.width > geometry.x &&
              want.y < geometry.y + geometry.height &&
              want.y + want.height > geometry.y;
  }
  if (visible) return;

  int best = 0;
  double best_distance = -1.0;
  for (int i = 0; i < count; i++) {
    GdkRectangleLocal geometry{};
    gdk_screen_get_monitor_geometry(screen, i, &geometry);
    const double dx = (want.x + want.width / 2.0) -
                      (geometry.x + geometry.width / 2.0);
    const double dy = (want.y + want.height / 2.0) -
                      (geometry.y + geometry.height / 2.0);
    const double distance = dx * dx + dy * dy;
    if (best_distance < 0.0 || distance < best_distance) {
      best_distance = distance;
      best = i;
    }
  }
  GdkRectangleLocal geometry{};
  gdk_screen_get_monitor_geometry(screen, best, &geometry);
  int nx = want.x;
  int ny = want.y;
  if (nx + want.width > geometry.x + geometry.width) {
    nx = geometry.x + geometry.width - want.width;
  }
  if (nx < geometry.x) nx = geometry.x;
  if (ny + want.height > geometry.y + geometry.height) {
    ny = geometry.y + geometry.height - want.height;
  }
  if (ny < geometry.y) ny = geometry.y;
  *x = nx;
  *y = ny;
}

void* resolve_window() {
  if (g_window != nullptr) return g_window;
  g_window = find_window();
  if (g_window != nullptr) g_have_window.store(true, std::memory_order_release);
  return g_window;
}

bool pointer_root_position(int* x, int* y) {
  if (gdk_display_get_default == nullptr ||
      gdk_display_get_default_seat == nullptr ||
      gdk_seat_get_pointer == nullptr || gdk_device_get_position == nullptr) {
    return false;
  }
  void* display = gdk_display_get_default();
  if (display == nullptr) return false;
  void* seat = gdk_display_get_default_seat(display);
  if (seat == nullptr) return false;
  void* pointer = gdk_seat_get_pointer(seat);
  if (pointer == nullptr) return false;
  int px = 0;
  int py = 0;
  gdk_device_get_position(pointer, nullptr, &px, &py);
  *x = px;
  *y = py;
  return true;
}

unsigned event_time() {
  const unsigned stored = g_last_event_time.load(std::memory_order_acquire);
  if (stored != 0) return stored;
  return gtk_get_current_event_time != nullptr ? gtk_get_current_event_time()
                                               : 0u;
}

int poll_once(void*) {
  poll(nullptr);
  return 0;  // G_SOURCE_REMOVE
}

/// Maximize / unmaximize state is finalized by the WM after the GTK call
/// returns. Poll once on the next few frames so a missing window-state signal
/// cannot leave the buttons showing the previous state.
void refresh_after_state_change() {
  if (g_timeout_add != nullptr) g_timeout_add(180, poll_once, nullptr);
}

int apply_task(void* data) {
  auto* task = static_cast<WindowTask*>(data);
  void* window = resolve_window();
  if (window == nullptr) {
    // Flutter's runner may not have exposed the GtkWindow yet when main()
    // applies the saved decoration. Move ownership to a fresh timeout and
    // remove the current idle source (returning the new source id would keep
    // this source alive too, and both would free the same task).
    if (task->retries++ < 40 && g_timeout_add != nullptr &&
        g_timeout_add(50, apply_task, task) != 0) {
      return 0;  // G_SOURCE_REMOVE; the timeout now owns the task.
    }
    delete task;
    return 0;
  }
  {
    switch (task->op) {
      case TaskOp::resize:
        if (gtk_window_resize != nullptr) {
          gtk_window_resize(window, task->a, task->b);
        }
        break;
      case TaskOp::min_size:
        if (gtk_window_set_geometry_hints != nullptr) {
          GdkGeometryLocal geometry{};
          geometry.min_width = task->a;
          geometry.min_height = task->b;
          gtk_window_set_geometry_hints(window, nullptr, &geometry,
                                        kGdkHintMinSize);
        }
        break;
      case TaskOp::center: {
        int width = 0;
        int height = 0;
        if (gtk_window_get_size != nullptr) {
          gtk_window_get_size(window, &width, &height);
        }
        GdkRectangleLocal area{};
        if (gdk_screen_get_default != nullptr &&
            gdk_screen_get_monitor_workarea != nullptr) {
          void* screen = gdk_screen_get_default();
          int monitor = 0;
          if (screen != nullptr && gdk_screen_get_monitor_at_window != nullptr &&
              gtk_widget_get_window != nullptr) {
            void* gdk_window = gtk_widget_get_window(window);
            if (gdk_window != nullptr) {
              monitor = gdk_screen_get_monitor_at_window(screen, gdk_window);
            }
          }
          if (screen != nullptr) {
            gdk_screen_get_monitor_workarea(screen, monitor, &area);
          }
        }
        const bool has_area = area.width > 0 && area.height > 0;
        const int nx = has_area ? area.x + (area.width - width) / 2 : 0;
        const int ny = has_area ? area.y + (area.height - height) / 2 : 0;
        if (gtk_window_move != nullptr) gtk_window_move(window, nx, ny);
        g_x.store(nx, std::memory_order_release);
        g_y.store(ny, std::memory_order_release);
        break;
      }
      case TaskOp::move: {
        int nx = task->a;
        int ny = task->b;
        clamp_move_to_monitors(window, &nx, &ny);
        if (gtk_window_move != nullptr) gtk_window_move(window, nx, ny);
        break;
      }
      case TaskOp::iconify:
        if (gtk_window_iconify != nullptr) gtk_window_iconify(window);
        break;
      case TaskOp::deiconify:
        if (gtk_window_deiconify != nullptr) gtk_window_deiconify(window);
        if (gtk_window_present != nullptr) gtk_window_present(window);
        break;
      case TaskOp::maximize:
        if (gtk_window_maximize != nullptr) gtk_window_maximize(window);
        refresh_after_state_change();
        break;
      case TaskOp::unmaximize:
        if (gtk_window_unmaximize != nullptr) gtk_window_unmaximize(window);
        refresh_after_state_change();
        break;
      case TaskOp::fullscreen:
        if (gtk_window_fullscreen != nullptr) gtk_window_fullscreen(window);
        break;
      case TaskOp::unfullscreen:
        if (gtk_window_unfullscreen != nullptr) gtk_window_unfullscreen(window);
        break;
      case TaskOp::decorated:
        if (gtk_window_set_decorated != nullptr) {
          gtk_window_set_decorated(window, task->a);
        }
        break;
      case TaskOp::show:
        if (gtk_window_show != nullptr) gtk_window_show(window);
        if (gtk_window_present != nullptr) gtk_window_present(window);
        break;
      case TaskOp::hide:
        if (gtk_window_hide != nullptr) gtk_window_hide(window);
        break;
      case TaskOp::drag: {
        int px = 0;
        int py = 0;
        if (!pointer_root_position(&px, &py)) {
          int width = 0;
          int height = 0;
          if (gtk_window_get_size != nullptr) {
            gtk_window_get_size(window, &width, &height);
          }
          px = g_x.load(std::memory_order_acquire) + width / 2;
          py = g_y.load(std::memory_order_acquire) + height / 2;
        }
        if (gtk_window_begin_move_drag != nullptr) {
          gtk_window_begin_move_drag(window, 1, px, py, event_time());
        }
        break;
      }
      case TaskOp::resize_drag: {
        int px = 0;
        int py = 0;
        if (!pointer_root_position(&px, &py)) {
          int width = 0;
          int height = 0;
          if (gtk_window_get_size != nullptr) {
            gtk_window_get_size(window, &width, &height);
          }
          px = g_x.load(std::memory_order_acquire) + width / 2;
          py = g_y.load(std::memory_order_acquire) + height / 2;
        }
        if (gtk_window_begin_resize_drag != nullptr) {
          gtk_window_begin_resize_drag(window, task->a, 1, px, py,
                                       event_time());
        }
        break;
      }
    }
  }
  delete task;
  return 0;
}

bool schedule(TaskOp op, int32_t a = 0, int32_t b = 0) {
  if (g_idle_add == nullptr) return false;
  auto* task = new WindowTask{op, a, b};
  const unsigned id = g_idle_add(apply_task, task);
  if (id == 0) {
    delete task;
    return false;
  }
  return true;
}

class GtkWindow final : public PlatformWindow {
 public:
  bool available() const override { return load(); }
  bool watching() const override {
    return g_enabled.load(std::memory_order_acquire);
  }
  WindowState state() const override { return snapshot(); }

  bool start(const WindowCallbacks& callbacks) override {
    if (!load()) return false;
    if (g_enabled.exchange(true, std::memory_order_acq_rel)) return true;
    g_callbacks = callbacks;
    g_callbacks_set.store(true, std::memory_order_release);
    if (g_idle_add != nullptr) g_idle_add(setup_on_main_thread, nullptr);
    return true;
  }

  void stop() override {
    if (!g_enabled.exchange(false, std::memory_order_acq_rel)) return;
    g_callbacks_set.store(false, std::memory_order_release);
    if (g_timer != 0 && g_source_remove != nullptr) {
      g_source_remove(g_timer);
    }
    g_timer = 0;
    if (g_retry != 0 && g_source_remove != nullptr) {
      g_source_remove(g_retry);
    }
    g_retry = 0;
    disconnect_signals();
  }

  bool show() override { return schedule(TaskOp::show); }
  bool hide() override { return schedule(TaskOp::hide); }
  bool minimize() override { return schedule(TaskOp::iconify); }
  bool restore() override { return schedule(TaskOp::deiconify); }
  bool activate() override {
    if (!load() || g_idle_add == nullptr) return false;
    g_idle_add(
        [](void*) {
          void* window = resolve_window();
          if (window != nullptr && gtk_window_present != nullptr) {
            gtk_window_present(window);
          }
          return 0;
        },
        nullptr);
    return true;
  }
  bool set_maximized(const bool maximized) override {
    return schedule(maximized ? TaskOp::maximize : TaskOp::unmaximize);
  }
  bool set_fullscreen(const bool fullscreen) override {
    return schedule(fullscreen ? TaskOp::fullscreen : TaskOp::unfullscreen);
  }
  bool set_size(const int32_t width, const int32_t height) override {
    return schedule(TaskOp::resize, width, height);
  }
  bool set_min_size(const int32_t width, const int32_t height) override {
    return schedule(TaskOp::min_size, width, height);
  }
  bool center() override { return schedule(TaskOp::center); }
  bool set_position(const int32_t x, const int32_t y) override {
    g_x.store(x, std::memory_order_release);
    g_y.store(y, std::memory_order_release);
    return schedule(TaskOp::move, x, y);
  }
  bool set_decor(const WindowDecorMode mode) override {
    return schedule(TaskOp::decorated, mode == WindowDecorMode::system ? 1 : 0);
  }
  bool start_drag() override { return schedule(TaskOp::drag); }
  bool start_resize(const WindowResizeEdge edge) override {
    return schedule(TaskOp::resize_drag, static_cast<int32_t>(edge));
  }
  bool request_close() override {
    emit_close();
    return true;
  }
  const char* backend() const override { return "gtk"; }
};

}  // namespace

std::unique_ptr<PlatformWindow> make_platform_window() {
  return std::make_unique<GtkWindow>();
}

}  // namespace archoera
