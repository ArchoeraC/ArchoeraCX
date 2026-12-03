/*
 * Window backend for platforms without a native implementation.
 * SPDX-License-Identifier: AGPL-3.0-only
 *
 * Every control reports unavailable; the engine simply keeps the runner's
 * native window (no decoration switch, no custom title bar).
 */

#include "platform_window.h"

#include <memory>

namespace archoera {
namespace {

class StubWindow final : public PlatformWindow {
 public:
  bool available() const override { return false; }
  bool start(const WindowCallbacks&) override { return false; }
  void stop() override {}
  bool watching() const override { return false; }
  WindowState state() const override { return WindowState{}; }
  bool show() override { return false; }
  bool hide() override { return false; }
  bool minimize() override { return false; }
  bool restore() override { return false; }
  bool activate() override { return false; }
  bool set_maximized(bool) override { return false; }
  bool set_fullscreen(bool) override { return false; }
  bool set_size(int32_t, int32_t) override { return false; }
  bool set_min_size(int32_t, int32_t) override { return false; }
  bool center() override { return false; }
  bool set_position(int32_t, int32_t) override { return false; }
  bool set_decor(WindowDecorMode) override { return false; }
  bool start_drag() override { return false; }
  bool start_resize(WindowResizeEdge) override { return false; }
  bool request_close() override { return false; }
  const char* backend() const override { return "stub"; }
};

}  // namespace

std::unique_ptr<PlatformWindow> make_platform_window() {
  return std::make_unique<StubWindow>();
}

}  // namespace archoera
