/*
 * ArchoeraCX method registry.
 * SPDX-License-Identifier: AGPL-3.0-only
 */

#include "method_registry.h"

#include "appearance/core_appearance.h"
#include "core_module_bridge.h"
#include "foundation/core_result.h"
#include "foundation/core_tasks.h"
#include "instance/core_instance.h"
#include "system/core_actions.h"
#include "system/core_status.h"
#include "window/core_window.h"

namespace archoera {
namespace {

constexpr std::string_view kCsModule = "archoera_cs";

/*
 * Stable public method table. C++ owns system.*; every other row is forwarded
 * to a named module. The module still validates parameters and owns all
 * business semantics.
 */
constexpr MethodRoute kRoutes[] = {
    {"system.ping", &handle_system_ping, {}},
    {"system.pingAsync", &handle_system_ping_async, {}},
    {"system.info", &handle_system_info, {}},
    {"system.modules", &handle_system_modules, {}},
    {"system.appearance", &handle_system_appearance, {}},
    {"system.openUrl", &handle_system_open_url, {}},
    {"system.openPath", &handle_system_open_path, {}},
    {"system.revealPath", &handle_system_reveal_path, {}},
    {"system.notify", &handle_system_notify, {}},
    {"system.focusMode", &handle_system_focus_mode, {}},
    {"system.trash", &handle_system_trash, {}},
    {"system.status", &handle_system_status, {}},
    {"system.status.watch", &handle_system_status_watch, {}},
    {"system.status.unwatch", &handle_system_status_unwatch, {}},
    {"system.gpu", &handle_system_gpu, {}},
    {"system.elevation", &handle_system_elevation, {}},

    {"system.window.state", &handle_system_window_state, {}},
    {"system.window.watch", &handle_system_window_watch, {}},
    {"system.window.unwatch", &handle_system_window_unwatch, {}},
    {"system.window.show", &handle_system_window_show, {}},
    {"system.window.hide", &handle_system_window_hide, {}},
    {"system.window.minimize", &handle_system_window_minimize, {}},
    {"system.window.restore", &handle_system_window_restore, {}},
    {"system.window.activate", &handle_system_window_activate, {}},
    {"system.window.setMaximized", &handle_system_window_set_maximized, {}},
    {"system.window.setFullscreen", &handle_system_window_set_fullscreen, {}},
    {"system.window.setSize", &handle_system_window_set_size, {}},
    {"system.window.setMinSize", &handle_system_window_set_min_size, {}},
    {"system.window.center", &handle_system_window_center, {}},
    {"system.window.setPosition", &handle_system_window_set_position, {}},
    {"system.window.setDecor", &handle_system_window_set_decor, {}},
    {"system.window.startDrag", &handle_system_window_start_drag, {}},
    {"system.window.startResize", &handle_system_window_start_resize, {}},
    {"system.window.requestClose", &handle_system_window_request_close, {}},

    {"platform.singleInstance", &handle_platform_single_instance, {}},

    {"java.scan", &handle_module_method, kCsModule},
    {"java.select", &handle_module_method, kCsModule},
    {"java.runtime.plan", &handle_module_method, kCsModule},
    {"java.distributions", &handle_module_method, kCsModule},
    {"java.distributions.majors", &handle_module_method, kCsModule},
    {"java.distributions.versions", &handle_module_method, kCsModule},
    {"java.distributions.advisories", &handle_module_method, kCsModule},
    {"java.distributions.install", &handle_module_method, kCsModule},
    {"version.list", &handle_module_method, kCsModule},
    {"version.plan", &handle_module_method, kCsModule},
    {"version.commit", &handle_module_method, kCsModule},
    {"launch.start", &handle_module_method, kCsModule},
    {"launch.stop", &handle_module_method, kCsModule},
    {"launch.prepare", &handle_module_method, kCsModule},
    {"launch.memory", &handle_module_method, kCsModule},
    {"launch.wait", &handle_module_method, kCsModule},
    {"launch.logs", &handle_module_method, kCsModule},
    {"launch.log.read", &handle_module_method, kCsModule},
    {"launch.log.tail", &handle_module_method, kCsModule},
    {"launch.logs.clear", &handle_module_method, kCsModule},
    {"diagnostics.analyze", &handle_module_method, kCsModule},
    {"diagnostics.latest", &handle_module_method, kCsModule},
    {"loader.verify", &handle_module_method, kCsModule},
    {"loader.repair", &handle_module_method, kCsModule},
    {"loader.check", &handle_module_method, kCsModule},
    {"loader.versions", &handle_module_method, kCsModule},
    {"loader.plan", &handle_module_method, kCsModule},
    {"loader.commit", &handle_module_method, kCsModule},
    {"loader.installJava", &handle_module_method, kCsModule},
    {"loader.installerPlan", &handle_module_method, kCsModule},

    {"resource.search", &handle_module_method, kCsModule},
    {"resource.versions", &handle_module_method, kCsModule},
    {"resource.project", &handle_module_method, kCsModule},
    {"resource.plan", &handle_module_method, kCsModule},
    {"download.execute", &handle_module_method, kCsModule},
    {"download.policy", &handle_module_method, kCsModule},
    {"region.policy", &handle_module_method, kCsModule},
    {"update.check", &handle_module_method, kCsModule},
    {"maintenance.cleanPartials", &handle_module_method, kCsModule},
    {"maintenance.planUnusedDependencies", &handle_module_method, kCsModule},
    {"maintenance.deleteUnusedDependencies", &handle_module_method, kCsModule},
    {"modpack.inspect", &handle_module_method, kCsModule},
    {"modpack.install", &handle_module_method, kCsModule},
    {"modpack.installLocal", &handle_module_method, kCsModule},
    {"loader.autoRepair", &handle_module_method, kCsModule},
    {"pack.platform.providers", &handle_module_method, kCsModule},
    {"pack.platform.search", &handle_module_method, kCsModule},
    {"pack.platform.versions", &handle_module_method, kCsModule},
    {"pack.platform.install", &handle_module_method, kCsModule},

    {"system.memory", &handle_module_method, kCsModule},
    {"system.identity", &handle_module_method, kCsModule},
    {"wiki.feed", &handle_module_method, kCsModule},
    {"settings.get", &handle_module_method, kCsModule},
    {"settings.set", &handle_module_method, kCsModule},
    {"settings.setRuntimeOptions", &handle_module_method, kCsModule},

    {"instance.list", &handle_module_method, kCsModule},
    {"instance.create", &handle_module_method, kCsModule},
    {"instance.update", &handle_module_method, kCsModule},
    {"instance.duplicate", &handle_module_method, kCsModule},
    {"instance.delete", &handle_module_method, kCsModule},
    {"instance.sync", &handle_module_method, kCsModule},
    {"instance.mods.list", &handle_module_method, kCsModule},
    {"instance.mods.setEnabled", &handle_module_method, kCsModule},
    {"instance.mods.remove", &handle_module_method, kCsModule},
    {"instance.trashPlan", &handle_module_method, kCsModule},
    {"instance.backup.create", &handle_module_method, kCsModule},
    {"instance.backup.restore", &handle_module_method, kCsModule},
    {"instance.backup.discard", &handle_module_method, kCsModule},

    {"stats.get", &handle_module_method, kCsModule},

    {"account.list", &handle_module_method, kCsModule},
    {"account.current", &handle_module_method, kCsModule},
    {"account.select", &handle_module_method, kCsModule},
    {"account.login.microsoft.start", &handle_module_method, kCsModule},
    {"account.login.microsoft.poll", &handle_module_method, kCsModule},
    {"account.login.microsoft.cancel", &handle_module_method, kCsModule},
    {"account.login.offline", &handle_module_method, kCsModule},
    {"account.login.authlib", &handle_module_method, kCsModule},
    {"account.refresh", &handle_module_method, kCsModule},
    {"account.remove", &handle_module_method, kCsModule},
};

std::span<const MethodRoute> route_span() noexcept {
  return {kRoutes, sizeof(kRoutes) / sizeof(kRoutes[0])};
}

}  // namespace

const MethodRoute* find_method_route(std::string_view method) noexcept {
  for (const auto& route : kRoutes) {
    if (route.name == method) {
      return &route;
    }
  }
  return nullptr;
}

std::span<const MethodRoute> method_routes() noexcept {
  return route_span();
}

}  // namespace archoera
