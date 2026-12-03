/*
 * Core-owned window methods (`system.window.*`).
 * SPDX-License-Identifier: AGPL-3.0-only
 */

#include "core_window.h"

#include "foundation/core_internal.h"
#include "foundation/core_json.h"
#include "foundation/core_result.h"
#include "foundation/core_tasks.h"
#include "platform_window.h"

#include <string>
#include <utility>

namespace archoera {
namespace {

constexpr const char* kMsgWindowBool =
    "system.window requires a boolean value";
constexpr const char* kMsgWindowSize = "system.window size is out of range";
constexpr const char* kMsgWindowPosition =
    "system.window position is out of range";
constexpr const char* kMsgWindowDecor = "system.window unknown decor mode";
constexpr const char* kMsgWindowEdge = "system.window unknown resize edge";

constexpr int32_t kMaxWindowDimension = 16384;
constexpr int32_t kMaxWindowOrigin = 1000000;

std::string make_window_fields(const WindowState& state) {
  std::string json;
  json.append("\"minimized\":");
  json.append(state.minimized ? "true" : "false");
  json.append(",\"focused\":");
  json.append(state.focused ? "true" : "false");
  json.append(",\"maximized\":");
  json.append(state.maximized ? "true" : "false");
  json.append(",\"fullscreen\":");
  json.append(state.fullscreen ? "true" : "false");
  json.append(",\"hidden\":");
  json.append(state.hidden ? "true" : "false");
  json.append(",\"geometryKnown\":");
  json.append(state.geometry_known ? "true" : "false");
  json.append(",\"x\":");
  json.append(std::to_string(state.x));
  json.append(",\"y\":");
  json.append(std::to_string(state.y));
  json.append(",\"width\":");
  json.append(std::to_string(state.width));
  json.append(",\"height\":");
  json.append(std::to_string(state.height));
  return json;
}

std::string make_window_event(const WindowState& state) {
  std::string json = "{\"schemaVersion\":1,\"kind\":\"system.window\",";
  json.append(make_window_fields(state));
  json.append("}");
  return json;
}

std::string make_window_close_event(const WindowCloseReason reason) {
  std::string json =
      "{\"schemaVersion\":1,\"kind\":\"system.window.close\",\"reason\":\"";
  json.append(reason == WindowCloseReason::quit ? "quit" : "close");
  json.append("\"}");
  return json;
}

std::string make_window_result(const std::string& fields) {
  std::string json = "{\"ok\":true,\"data\":{";
  json.append(fields);
  json.append("},\"meta\":{\"schemaVersion\":1}}");
  return json;
}

std::string make_window_applied_result(const bool applied) {
  std::string fields = "\"applied\":";
  fields.append(applied ? "true" : "false");
  return make_window_result(fields);
}

void window_state_callback(void* user, const WindowState& state) {
  if (user == nullptr) return;
  try {
    publish_domain_event(static_cast<archoera_core*>(user),
                         make_window_event(state));
  } catch (...) {
    // A missed state snapshot must never escape the native UI thread.
  }
}

void window_close_callback(void* user, const WindowCloseReason reason) {
  if (user == nullptr) return;
  try {
    publish_domain_event(static_cast<archoera_core*>(user),
                         make_window_close_event(reason));
  } catch (...) {
    // Closing policy is retried by the next request; never unwind into GTK.
  }
}

/// Creates the backend once. The platform object itself is stateless until
/// start(), so creating it while another handler reads it is safe.
PlatformWindow* ensure_window(archoera_core& core) {
  std::lock_guard<std::mutex> lock(core.mutex);
  if (!core.window) {
    core.window = make_platform_window();
  }
  return core.window.get();
}

PlatformWindow* current_window(archoera_core& core) {
  std::lock_guard<std::mutex> lock(core.mutex);
  return core.window.get();
}

bool start_window(archoera_core& core, PlatformWindow& window) {
  WindowCallbacks callbacks;
  callbacks.state = &window_state_callback;
  callbacks.close = &window_close_callback;
  callbacks.user = &core;
  const bool started = window.start(callbacks);
  std::lock_guard<std::mutex> lock(core.mutex);
  core.window_started = started;
  return started;
}

WindowState read_window_state(archoera_core& core) {
  PlatformWindow* window = current_window(core);
  if (window == nullptr) return WindowState{};
  return window->state();
}

template <typename Apply>
archoera_status apply_to_window(archoera_core& core,
                                std::string& result,
                                Apply apply,
                                archoera_error*,
                                const bool require_available = true) {
  PlatformWindow* window = ensure_window(core);
  if (window == nullptr) {
    result = make_window_applied_result(false);
    return ARCHOERA_OK;
  }
  if (require_available && !window->available()) {
    result = make_window_applied_result(false);
    return ARCHOERA_OK;
  }
  result = make_window_applied_result(apply(*window));
  return ARCHOERA_OK;
}

bool parse_edge(const std::string& value, WindowResizeEdge* out) {
  if (out == nullptr) return false;
  if (value == "topLeft") {
    *out = WindowResizeEdge::topLeft;
  } else if (value == "top") {
    *out = WindowResizeEdge::top;
  } else if (value == "topRight") {
    *out = WindowResizeEdge::topRight;
  } else if (value == "left") {
    *out = WindowResizeEdge::left;
  } else if (value == "right") {
    *out = WindowResizeEdge::right;
  } else if (value == "bottomLeft") {
    *out = WindowResizeEdge::bottomLeft;
  } else if (value == "bottom") {
    *out = WindowResizeEdge::bottom;
  } else if (value == "bottomRight") {
    *out = WindowResizeEdge::bottomRight;
  } else {
    return false;
  }
  return true;
}

bool parse_decor(const std::string& value, WindowDecorMode* out) {
  if (out == nullptr) return false;
  if (value == "system") {
    *out = WindowDecorMode::system;
  } else if (value == "caption") {
    *out = WindowDecorMode::caption;
  } else if (value == "borderless") {
    *out = WindowDecorMode::borderless;
  } else {
    return false;
  }
  return true;
}

bool valid_dimension(const long long value) {
  return value > 0 && value <= kMaxWindowDimension;
}

}  // namespace

void stop_window(archoera_core& core) noexcept {
  PlatformWindow* window = nullptr;
  {
    std::lock_guard<std::mutex> lock(core.mutex);
    const bool was_started = core.window_started;
    core.window_started = false;
    if (!was_started) return;
    window = core.window.get();
  }
  if (window != nullptr) window->stop();
}

archoera_status handle_system_window_state(archoera_core& core,
                                           const MethodRoute&,
                                           std::string_view,
                                           std::string& result,
                                           uint64_t*,
                                           archoera_error*) {
  result = make_window_result(make_window_fields(read_window_state(core)));
  return ARCHOERA_OK;
}

archoera_status handle_system_window_watch(archoera_core& core,
                                           const MethodRoute&,
                                           std::string_view,
                                           std::string& result,
                                           uint64_t*,
                                           archoera_error*) {
  PlatformWindow* window = ensure_window(core);
  bool started = false;
  bool available = false;
  std::string backend;
  if (window != nullptr) {
    available = window->available();
    if (available) started = start_window(core, *window);
    backend = window->backend();
  }

  std::string fields = "\"available\":";
  fields.append(available ? "true" : "false");
  fields.append(",\"watching\":");
  fields.append(started ? "true" : "false");
  fields.append(",\"backend\":\"");
  append_json_escaped(fields, backend);
  fields.append("\"");
  result = make_window_result(fields);
  return ARCHOERA_OK;
}

archoera_status handle_system_window_unwatch(archoera_core& core,
                                             const MethodRoute&,
                                             std::string_view,
                                             std::string& result,
                                             uint64_t*,
                                             archoera_error*) {
  stop_window(core);
  result = make_window_result("\"watching\":false");
  return ARCHOERA_OK;
}

archoera_status handle_system_window_show(archoera_core& core,
                                          const MethodRoute&,
                                          std::string_view,
                                          std::string& result,
                                          uint64_t*,
                                          archoera_error* err) {
  return apply_to_window(
      core, result, [](PlatformWindow& w) { return w.show(); }, err);
}

archoera_status handle_system_window_hide(archoera_core& core,
                                          const MethodRoute&,
                                          std::string_view,
                                          std::string& result,
                                          uint64_t*,
                                          archoera_error* err) {
  return apply_to_window(
      core, result, [](PlatformWindow& w) { return w.hide(); }, err);
}

archoera_status handle_system_window_minimize(archoera_core& core,
                                              const MethodRoute&,
                                              std::string_view,
                                              std::string& result,
                                              uint64_t*,
                                              archoera_error* err) {
  return apply_to_window(
      core, result, [](PlatformWindow& w) { return w.minimize(); }, err);
}

archoera_status handle_system_window_restore(archoera_core& core,
                                             const MethodRoute&,
                                             std::string_view,
                                             std::string& result,
                                             uint64_t*,
                                             archoera_error* err) {
  return apply_to_window(
      core, result, [](PlatformWindow& w) { return w.restore(); }, err);
}

archoera_status handle_system_window_activate(archoera_core& core,
                                              const MethodRoute&,
                                              std::string_view,
                                              std::string& result,
                                              uint64_t*,
                                              archoera_error* err) {
  return apply_to_window(
      core, result, [](PlatformWindow& w) { return w.activate(); }, err);
}

archoera_status handle_system_window_set_maximized(archoera_core& core,
                                                   const MethodRoute&,
                                                   const std::string_view params,
                                                   std::string& result,
                                                   uint64_t*,
                                                   archoera_error* err) {
  bool maximized = false;
  if (!extract_json_bool(params, "maximized", &maximized)) {
    set_error(err, ARCHOERA_E_INVALID, kMsgWindowBool);
    return ARCHOERA_E_INVALID;
  }
  return apply_to_window(
      core, result,
      [maximized](PlatformWindow& w) { return w.set_maximized(maximized); },
      err);
}

archoera_status handle_system_window_set_fullscreen(archoera_core& core,
                                                    const MethodRoute&,
                                                    const std::string_view params,
                                                    std::string& result,
                                                    uint64_t*,
                                                    archoera_error* err) {
  bool fullscreen = false;
  if (!extract_json_bool(params, "fullscreen", &fullscreen)) {
    set_error(err, ARCHOERA_E_INVALID, kMsgWindowBool);
    return ARCHOERA_E_INVALID;
  }
  return apply_to_window(
      core, result,
      [fullscreen](PlatformWindow& w) { return w.set_fullscreen(fullscreen); },
      err);
}

archoera_status handle_system_window_set_size(archoera_core& core,
                                              const MethodRoute&,
                                              const std::string_view params,
                                              std::string& result,
                                              uint64_t*,
                                              archoera_error* err) {
  long long width = 0;
  long long height = 0;
  if (!extract_json_int(params, "width", &width) ||
      !extract_json_int(params, "height", &height) ||
      !valid_dimension(width) || !valid_dimension(height)) {
    set_error(err, ARCHOERA_E_INVALID, kMsgWindowSize);
    return ARCHOERA_E_INVALID;
  }
  const auto w = static_cast<int32_t>(width);
  const auto h = static_cast<int32_t>(height);
  return apply_to_window(
      core, result,
      [w, h](PlatformWindow& window) { return window.set_size(w, h); }, err);
}

archoera_status handle_system_window_set_min_size(archoera_core& core,
                                                  const MethodRoute&,
                                                  const std::string_view params,
                                                  std::string& result,
                                                  uint64_t*,
                                                  archoera_error* err) {
  long long width = 0;
  long long height = 0;
  if (!extract_json_int(params, "width", &width) ||
      !extract_json_int(params, "height", &height) || width < 0 ||
      height < 0 || width > kMaxWindowDimension ||
      height > kMaxWindowDimension) {
    set_error(err, ARCHOERA_E_INVALID, kMsgWindowSize);
    return ARCHOERA_E_INVALID;
  }
  const auto w = static_cast<int32_t>(width);
  const auto h = static_cast<int32_t>(height);
  return apply_to_window(
      core, result,
      [w, h](PlatformWindow& window) { return window.set_min_size(w, h); },
      err);
}

archoera_status handle_system_window_center(archoera_core& core,
                                            const MethodRoute&,
                                            std::string_view,
                                            std::string& result,
                                            uint64_t*,
                                            archoera_error* err) {
  return apply_to_window(
      core, result, [](PlatformWindow& w) { return w.center(); }, err);
}

archoera_status handle_system_window_set_position(archoera_core& core,
                                                  const MethodRoute&,
                                                  const std::string_view params,
                                                  std::string& result,
                                                  uint64_t*,
                                                  archoera_error* err) {
  long long x = 0;
  long long y = 0;
  if (!extract_json_int(params, "x", &x) ||
      !extract_json_int(params, "y", &y) || x < -kMaxWindowOrigin ||
      x > kMaxWindowOrigin || y < -kMaxWindowOrigin ||
      y > kMaxWindowOrigin) {
    set_error(err, ARCHOERA_E_INVALID, kMsgWindowPosition);
    return ARCHOERA_E_INVALID;
  }
  const auto px = static_cast<int32_t>(x);
  const auto py = static_cast<int32_t>(y);
  return apply_to_window(
      core, result,
      [px, py](PlatformWindow& window) {
        return window.set_position(px, py);
      },
      err);
}

archoera_status handle_system_window_set_decor(archoera_core& core,
                                               const MethodRoute&,
                                               const std::string_view params,
                                               std::string& result,
                                               uint64_t*,
                                               archoera_error* err) {
  std::string mode;
  WindowDecorMode decor = WindowDecorMode::system;
  if (!extract_json_string(params, "mode", &mode) ||
      !parse_decor(mode, &decor)) {
    set_error(err, ARCHOERA_E_INVALID, kMsgWindowDecor);
    return ARCHOERA_E_INVALID;
  }
  return apply_to_window(
      core, result,
      [decor](PlatformWindow& window) { return window.set_decor(decor); }, err);
}

archoera_status handle_system_window_start_drag(archoera_core& core,
                                                const MethodRoute&,
                                                std::string_view,
                                                std::string& result,
                                                uint64_t*,
                                                archoera_error* err) {
  return apply_to_window(
      core, result, [](PlatformWindow& w) { return w.start_drag(); }, err);
}

archoera_status handle_system_window_start_resize(archoera_core& core,
                                                  const MethodRoute&,
                                                  const std::string_view params,
                                                  std::string& result,
                                                  uint64_t*,
                                                  archoera_error* err) {
  std::string edge_value;
  WindowResizeEdge edge = WindowResizeEdge::topLeft;
  if (!extract_json_string(params, "edge", &edge_value) ||
      !parse_edge(edge_value, &edge)) {
    set_error(err, ARCHOERA_E_INVALID, kMsgWindowEdge);
    return ARCHOERA_E_INVALID;
  }
  return apply_to_window(
      core, result,
      [edge](PlatformWindow& window) { return window.start_resize(edge); },
      err);
}

archoera_status handle_system_window_request_close(archoera_core& core,
                                                   const MethodRoute&,
                                                   std::string_view,
                                                   std::string& result,
                                                   uint64_t*,
                                                   archoera_error* err) {
  return apply_to_window(
      core, result,
      [](PlatformWindow& w) { return w.request_close(); }, err);
}

}  // namespace archoera
