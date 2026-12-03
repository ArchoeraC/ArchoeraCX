/*
 * Core-owned window methods (`system.window.*`).
 * SPDX-License-Identifier: AGPL-3.0-only
 *
 * Handlers validate while the caller is still on the ABI thread, then call the
 * platform backend. Native state changes are pushed as `system.window` domain
 * events; native close requests arrive as `system.window.close` and let Dart
 * choose between hiding to the tray and quitting.
 */

#pragma once

#include "host/method_registry.h"

struct archoera_core;

namespace archoera {

archoera_status handle_system_window_state(archoera_core& core,
                                           const MethodRoute& route,
                                           std::string_view params,
                                           std::string& result,
                                           uint64_t* out_task_id,
                                           archoera_error* err);

archoera_status handle_system_window_watch(archoera_core& core,
                                           const MethodRoute& route,
                                           std::string_view params,
                                           std::string& result,
                                           uint64_t* out_task_id,
                                           archoera_error* err);

archoera_status handle_system_window_unwatch(archoera_core& core,
                                             const MethodRoute& route,
                                             std::string_view params,
                                             std::string& result,
                                             uint64_t* out_task_id,
                                             archoera_error* err);

archoera_status handle_system_window_show(archoera_core& core,
                                          const MethodRoute& route,
                                          std::string_view params,
                                          std::string& result,
                                          uint64_t* out_task_id,
                                          archoera_error* err);

archoera_status handle_system_window_hide(archoera_core& core,
                                          const MethodRoute& route,
                                          std::string_view params,
                                          std::string& result,
                                          uint64_t* out_task_id,
                                          archoera_error* err);

archoera_status handle_system_window_minimize(archoera_core& core,
                                              const MethodRoute& route,
                                              std::string_view params,
                                              std::string& result,
                                              uint64_t* out_task_id,
                                              archoera_error* err);

archoera_status handle_system_window_restore(archoera_core& core,
                                             const MethodRoute& route,
                                             std::string_view params,
                                             std::string& result,
                                             uint64_t* out_task_id,
                                             archoera_error* err);

archoera_status handle_system_window_activate(archoera_core& core,
                                              const MethodRoute& route,
                                              std::string_view params,
                                              std::string& result,
                                              uint64_t* out_task_id,
                                              archoera_error* err);

archoera_status handle_system_window_set_maximized(archoera_core& core,
                                                   const MethodRoute& route,
                                                   std::string_view params,
                                                   std::string& result,
                                                   uint64_t* out_task_id,
                                                   archoera_error* err);

archoera_status handle_system_window_set_fullscreen(archoera_core& core,
                                                    const MethodRoute& route,
                                                    std::string_view params,
                                                    std::string& result,
                                                    uint64_t* out_task_id,
                                                    archoera_error* err);

archoera_status handle_system_window_set_size(archoera_core& core,
                                              const MethodRoute& route,
                                              std::string_view params,
                                              std::string& result,
                                              uint64_t* out_task_id,
                                              archoera_error* err);

archoera_status handle_system_window_set_min_size(archoera_core& core,
                                                  const MethodRoute& route,
                                                  std::string_view params,
                                                  std::string& result,
                                                  uint64_t* out_task_id,
                                                  archoera_error* err);

archoera_status handle_system_window_center(archoera_core& core,
                                            const MethodRoute& route,
                                            std::string_view params,
                                            std::string& result,
                                            uint64_t* out_task_id,
                                            archoera_error* err);

archoera_status handle_system_window_set_position(archoera_core& core,
                                                  const MethodRoute& route,
                                                  std::string_view params,
                                                  std::string& result,
                                                  uint64_t* out_task_id,
                                                  archoera_error* err);

archoera_status handle_system_window_set_decor(archoera_core& core,
                                               const MethodRoute& route,
                                               std::string_view params,
                                               std::string& result,
                                               uint64_t* out_task_id,
                                               archoera_error* err);

archoera_status handle_system_window_start_drag(archoera_core& core,
                                                const MethodRoute& route,
                                                std::string_view params,
                                                std::string& result,
                                                uint64_t* out_task_id,
                                                archoera_error* err);

archoera_status handle_system_window_start_resize(archoera_core& core,
                                                  const MethodRoute& route,
                                                  std::string_view params,
                                                  std::string& result,
                                                  uint64_t* out_task_id,
                                                  archoera_error* err);

archoera_status handle_system_window_request_close(archoera_core& core,
                                                   const MethodRoute& route,
                                                   std::string_view params,
                                                   std::string& result,
                                                   uint64_t* out_task_id,
                                                   archoera_error* err);

/// Stops the native watcher before the core is deleted. Safe to call twice.
void stop_window(archoera_core& core) noexcept;

}  // namespace archoera
