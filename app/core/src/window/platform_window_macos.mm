/*
 * macOS window backend (AppKit).
 * SPDX-License-Identifier: AGPL-3.0-only
 *
 * AppKit is not thread-safe: every write is marshalled to the main queue and
 * the state snapshot is cached in atomics for ABI-thread reads. Close
 * interception uses an NSWindowDelegate proxy (the real delegate is kept
 * alive) and a terminate: swizzle for ⌘Q.
 *
 * Ported from ArchoeraMvsync's platform bridge (AGPL-3.0-or-later).
 */

#include "platform_window.h"

#import <AppKit/AppKit.h>
#import <objc/runtime.h>

#include <atomic>
#include <cmath>
#include <cstdint>

namespace archoera {
namespace {

std::atomic<bool> g_watching{false};
std::atomic<bool> g_minimized{false};
std::atomic<bool> g_focused{false};
std::atomic<bool> g_maximized{false};
std::atomic<bool> g_fullscreen{false};
std::atomic<bool> g_hidden{false};
std::atomic<bool> g_geometry_known{false};
std::atomic<int32_t> g_x{0};
std::atomic<int32_t> g_y{0};
std::atomic<int32_t> g_width{0};
std::atomic<int32_t> g_height{0};

WindowCallbacks g_callbacks;
std::atomic<bool> g_callbacks_set{false};

NSWindow* g_event_window = nil;
id g_original_delegate = nil;
id g_close_delegate = nil;
IMP g_original_terminate = nullptr;

NSWindow* mainWindow() {
  NSWindow* window = [NSApp mainWindow];
  if (window == nil) window = [NSApp keyWindow];
  if (window == nil) {
    for (NSWindow* candidate in [NSApp orderedWindows]) {
      if (candidate.isVisible) {
        window = candidate;
        break;
      }
    }
  }
  return window;
}

CGFloat primaryScreenHeight() {
  NSScreen* screen = [[NSScreen screens] firstObject];
  if (screen == nil) screen = [NSScreen mainScreen];
  return screen != nil ? screen.frame.size.height : 0;
}

WindowState snapshot() {
  WindowState state;
  state.minimized = g_minimized.load(std::memory_order_acquire);
  state.focused = g_focused.load(std::memory_order_acquire);
  state.maximized = g_maximized.load(std::memory_order_acquire);
  state.fullscreen = g_fullscreen.load(std::memory_order_acquire);
  state.hidden = g_hidden.load(std::memory_order_acquire);
  state.geometry_known = g_geometry_known.load(std::memory_order_acquire);
  state.x = g_x.load(std::memory_order_acquire);
  state.y = g_y.load(std::memory_order_acquire);
  state.width = g_width.load(std::memory_order_acquire);
  state.height = g_height.load(std::memory_order_acquire);
  return state;
}

void emit() {
  if (!g_callbacks_set.load(std::memory_order_acquire)) return;
  const WindowCallbacks callbacks = g_callbacks;
  if (callbacks.state != nullptr) callbacks.state(callbacks.user, snapshot());
}

void emitClose(const WindowCloseReason reason) {
  if (!g_callbacks_set.load(std::memory_order_acquire)) return;
  const WindowCallbacks callbacks = g_callbacks;
  if (callbacks.close != nullptr) callbacks.close(callbacks.user, reason);
}

/// Reads AppKit state on the main thread and updates the atomics.
void refreshState() {
  NSWindow* window = mainWindow();
  if (window == nil) return;
  const NSRect frame = window.frame;
  const CGFloat screen_height = primaryScreenHeight();
  g_hidden.store(window.isVisible == NO, std::memory_order_release);
  g_minimized.store(window.isMiniaturized, std::memory_order_release);
  g_focused.store(window.isKeyWindow, std::memory_order_release);
  g_maximized.store(window.isZoomed, std::memory_order_release);
  g_fullscreen.store(
      (window.styleMask & NSWindowStyleMaskFullScreen) != 0,
      std::memory_order_release);
  g_x.store(static_cast<int32_t>(std::lround(frame.origin.x)),
            std::memory_order_release);
  g_y.store(static_cast<int32_t>(std::lround(
                screen_height - frame.origin.y - frame.size.height)),
            std::memory_order_release);
  g_width.store(static_cast<int32_t>(std::lround(frame.size.width)),
                std::memory_order_release);
  g_height.store(static_cast<int32_t>(std::lround(frame.size.height)),
                 std::memory_order_release);
  g_geometry_known.store(true, std::memory_order_release);
}

void refreshOnMain() {
  if (NSThread.isMainThread) {
    refreshState();
    emit();
    return;
  }
  dispatch_async(dispatch_get_main_queue(), ^{
    refreshState();
    emit();
  });
}

}  // namespace
}  // namespace archoera

// ── Close interception ────────────────────────────────────────────────
@interface ArchoeraCXWindowCloseDelegate : NSObject <NSWindowDelegate>
@end

@implementation ArchoeraCXWindowCloseDelegate

- (id)forwardingTargetForSelector:(SEL)selector {
  id target = archoera::g_original_delegate;
  if (target != nil && [target respondsToSelector:selector]) return target;
  return [super forwardingTargetForSelector:selector];
}

- (BOOL)respondsToSelector:(SEL)selector {
  if ([super respondsToSelector:selector]) return YES;
  id target = archoera::g_original_delegate;
  return target != nil && [target respondsToSelector:selector];
}

- (BOOL)windowShouldClose:(NSWindow*)sender {
  (void)sender;
  if (archoera::g_watching.load(std::memory_order_acquire)) {
    archoera::emitClose(archoera::WindowCloseReason::close);
    return NO;  // Dart decides hide-to-tray vs quit.
  }
  return YES;
}

@end

namespace archoera {
namespace {

void installCloseInterception() {
  dispatch_async(dispatch_get_main_queue(), ^{
    NSWindow* window = mainWindow();
    if (window == nil) return;
    if (g_close_delegate == nil) {
      g_close_delegate = [[ArchoeraCXWindowCloseDelegate alloc] init];
    }
    id current = window.delegate;
    if (current == g_close_delegate) {
      g_event_window = window;
      return;
    }
    g_original_delegate = current;
    g_event_window = window;
    window.delegate = g_close_delegate;
  });
}

void removeCloseInterception() {
  dispatch_async(dispatch_get_main_queue(), ^{
    if (g_event_window != nil && g_event_window.delegate == g_close_delegate) {
      g_event_window.delegate = g_original_delegate;
    }
    g_event_window = nil;
    g_original_delegate = nil;
    g_close_delegate = nil;
  });
}

void terminateHook(id self, SEL command) {
  if (!g_watching.load(std::memory_order_acquire) ||
      g_original_terminate == nullptr) {
    if (g_original_terminate != nullptr) {
      reinterpret_cast<void (*)(id, SEL)>(g_original_terminate)(self, command);
    }
    return;
  }
  emitClose(WindowCloseReason::quit);
}

void installTerminateHook() {
  if (g_original_terminate != nullptr) return;
  Method method =
      class_getInstanceMethod([NSApplication class], @selector(terminate:));
  if (method == nullptr) return;
  g_original_terminate = method_getImplementation(method);
  method_setImplementation(method,
                           reinterpret_cast<IMP>(&terminateHook));
}

void removeTerminateHook() {
  if (g_original_terminate == nullptr) return;
  Method method =
      class_getInstanceMethod([NSApplication class], @selector(terminate:));
  if (method != nullptr) {
    method_setImplementation(method, g_original_terminate);
  }
  g_original_terminate = nullptr;
}

}  // namespace
}  // namespace archoera

@interface ArchoeraCXWindowObserver : NSObject
@end

@implementation ArchoeraCXWindowObserver

- (void)onStateChanged:(NSNotification*)note {
  (void)note;
  archoera::refreshState();
  archoera::emit();
}

- (void)onBecomeKey:(NSNotification*)note {
  (void)note;
  archoera::g_focused.store(true, std::memory_order_release);
  archoera::refreshState();
  archoera::emit();
}

- (void)onResignKey:(NSNotification*)note {
  (void)note;
  archoera::g_focused.store(false, std::memory_order_release);
  archoera::refreshState();
  archoera::emit();
}

@end

namespace archoera {
namespace {

ArchoeraCXWindowObserver* g_observer = nil;

ArchoeraCXWindowObserver* observer() {
  if (g_observer == nil) g_observer = [[ArchoeraCXWindowObserver alloc] init];
  return g_observer;
}

void observe(NSNotificationName name, SEL selector) {
  [[NSNotificationCenter defaultCenter] addObserver:observer()
                                          selector:selector
                                              name:name
                                            object:nil];
}

void unobserve(NSNotificationName name) {
  [[NSNotificationCenter defaultCenter] removeObserver:observer() name:name
                                                object:nil];
}

class AppKitWindow final : public PlatformWindow {
 public:
  bool available() const override { return true; }

  bool start(const WindowCallbacks& callbacks) override {
    if (g_watching.exchange(true, std::memory_order_acq_rel)) return true;
    g_callbacks = callbacks;
    g_callbacks_set.store(true, std::memory_order_release);
    NSNotificationCenter* center = [NSNotificationCenter defaultCenter];
    (void)center;
    observe(NSWindowDidMiniaturizeNotification,
            @selector(onStateChanged:));
    observe(NSWindowDidDeminiaturizeNotification,
            @selector(onStateChanged:));
    observe(NSWindowDidBecomeKeyNotification, @selector(onBecomeKey:));
    observe(NSWindowDidResignKeyNotification, @selector(onResignKey:));
    observe(NSWindowDidResizeNotification, @selector(onStateChanged:));
    observe(NSWindowDidMoveNotification, @selector(onStateChanged:));
    observe(NSWindowDidEnterFullScreenNotification,
            @selector(onStateChanged:));
    observe(NSWindowDidExitFullScreenNotification,
            @selector(onStateChanged:));
    observe(NSWindowDidChangeOcclusionStateNotification,
            @selector(onStateChanged:));
    installCloseInterception();
    installTerminateHook();
    refreshOnMain();
    return true;
  }

  void stop() override {
    if (!g_watching.exchange(false, std::memory_order_acq_rel)) return;
    g_callbacks_set.store(false, std::memory_order_release);
    unobserve(NSWindowDidMiniaturizeNotification);
    unobserve(NSWindowDidDeminiaturizeNotification);
    unobserve(NSWindowDidBecomeKeyNotification);
    unobserve(NSWindowDidResignKeyNotification);
    unobserve(NSWindowDidResizeNotification);
    unobserve(NSWindowDidMoveNotification);
    unobserve(NSWindowDidEnterFullScreenNotification);
    unobserve(NSWindowDidExitFullScreenNotification);
    unobserve(NSWindowDidChangeOcclusionStateNotification);
    removeCloseInterception();
    removeTerminateHook();
  }

  bool watching() const override {
    return g_watching.load(std::memory_order_acquire);
  }

  WindowState state() const override { return snapshot(); }

  bool show() override {
    dispatch_async(dispatch_get_main_queue(), ^{
      [NSApp unhide:nil];
      [NSApp activateIgnoringOtherApps:YES];
      NSWindow* window = mainWindow();
      if (window != nil) [window makeKeyAndOrderFront:nil];
    });
    return true;
  }

  bool hide() override {
    dispatch_async(dispatch_get_main_queue(), ^{
      NSWindow* window = mainWindow();
      if (window != nil) [window orderOut:nil];
    });
    return true;
  }

  bool minimize() override {
    dispatch_async(dispatch_get_main_queue(), ^{
      NSWindow* window = mainWindow();
      if (window != nil) [window miniaturize:nil];
    });
    return true;
  }

  bool restore() override {
    dispatch_async(dispatch_get_main_queue(), ^{
      NSWindow* window = mainWindow();
      if (window != nil) {
        [window deminiaturize:nil];
        [window makeKeyAndOrderFront:nil];
      }
    });
    return true;
  }

  bool activate() override { return show(); }

  bool set_maximized(const bool maximized) override {
    dispatch_async(dispatch_get_main_queue(), ^{
      NSWindow* window = mainWindow();
      if (window == nil) return;
      if (window.isZoomed != maximized) [window zoom:nil];
    });
    return true;
  }

  bool set_fullscreen(const bool fullscreen) override {
    dispatch_async(dispatch_get_main_queue(), ^{
      NSWindow* window = mainWindow();
      if (window == nil) return;
      const bool now =
          (window.styleMask & NSWindowStyleMaskFullScreen) != 0;
      if (now != fullscreen) [window toggleFullScreen:nil];
    });
    return true;
  }

  bool set_size(const int32_t width, const int32_t height) override {
    dispatch_async(dispatch_get_main_queue(), ^{
      NSWindow* window = mainWindow();
      if (window != nil) [window setContentSize:NSMakeSize(width, height)];
    });
    return true;
  }

  bool set_min_size(const int32_t width, const int32_t height) override {
    dispatch_async(dispatch_get_main_queue(), ^{
      NSWindow* window = mainWindow();
      if (window != nil) {
        [window setContentMinSize:NSMakeSize(width, height)];
      }
    });
    return true;
  }

  bool center() override {
    dispatch_async(dispatch_get_main_queue(), ^{
      NSWindow* window = mainWindow();
      if (window != nil) [window center];
    });
    return true;
  }

  bool set_position(const int32_t x, const int32_t y) override {
    dispatch_async(dispatch_get_main_queue(), ^{
      NSWindow* window = mainWindow();
      if (window == nil) return;
      const NSRect frame = window.frame;
      const CGFloat screen_height = primaryScreenHeight();
      const CGFloat origin_y = screen_height - y - frame.size.height;
      NSRect target = NSMakeRect(x, origin_y, frame.size.width,
                                 frame.size.height);
      BOOL visible = NO;
      for (NSScreen* screen in [NSScreen screens]) {
        if (NSIntersectsRect(target, screen.visibleFrame)) {
          visible = YES;
          break;
        }
      }
      if (!visible) {
        NSScreen* best = [NSScreen mainScreen];
        CGFloat best_distance = -1;
        for (NSScreen* screen in [NSScreen screens]) {
          const NSRect area = screen.visibleFrame;
          const CGFloat dx = NSMidX(target) - NSMidX(area);
          const CGFloat dy = NSMidY(target) - NSMidY(area);
          const CGFloat distance = dx * dx + dy * dy;
          if (best_distance < 0 || distance < best_distance) {
            best_distance = distance;
            best = screen;
          }
        }
        if (best != nil) {
          const NSRect area = best.visibleFrame;
          CGFloat ox = target.origin.x;
          CGFloat oy = target.origin.y;
          if (ox + target.size.width > NSMaxX(area)) {
            ox = NSMaxX(area) - target.size.width;
          }
          if (ox < NSMinX(area)) ox = NSMinX(area);
          if (oy + target.size.height > NSMaxY(area)) {
            oy = NSMaxY(area) - target.size.height;
          }
          if (oy < NSMinY(area)) oy = NSMinY(area);
          target.origin = NSMakePoint(ox, oy);
        }
      }
      [window setFrameOrigin:target.origin];
    });
    return true;
  }

  bool set_decor(const WindowDecorMode mode) override {
    dispatch_async(dispatch_get_main_queue(), ^{
      NSWindow* window = mainWindow();
      if (window == nil) return;
      if ((window.styleMask & NSWindowStyleMaskFullScreen) != 0) return;
      NSWindowStyleMask mask = window.styleMask;
      mask &= ~(NSWindowStyleMaskTitled |
                NSWindowStyleMaskFullSizeContentView |
                NSWindowStyleMaskResizable | NSWindowStyleMaskClosable |
                NSWindowStyleMaskMiniaturizable);
      switch (mode) {
        case WindowDecorMode::system:
          mask |= NSWindowStyleMaskTitled | NSWindowStyleMaskResizable |
                  NSWindowStyleMaskClosable |
                  NSWindowStyleMaskMiniaturizable;
          [window setStyleMask:mask];
          window.titlebarAppearsTransparent = NO;
          window.titleVisibility = NSWindowTitleVisible;
          break;
        case WindowDecorMode::caption:
          mask |= NSWindowStyleMaskTitled |
                  NSWindowStyleMaskFullSizeContentView |
                  NSWindowStyleMaskResizable | NSWindowStyleMaskClosable |
                  NSWindowStyleMaskMiniaturizable;
          [window setStyleMask:mask];
          window.titlebarAppearsTransparent = YES;
          window.titleVisibility = NSWindowTitleHidden;
          break;
        case WindowDecorMode::borderless:
          mask |= NSWindowStyleMaskBorderless | NSWindowStyleMaskResizable;
          [window setStyleMask:mask];
          window.movable = YES;
          break;
      }
    });
    return true;
  }

  bool start_drag() override {
    dispatch_async(dispatch_get_main_queue(), ^{
      NSWindow* window = mainWindow();
      if (window == nil) return;
      NSEvent* event = [NSApp currentEvent];
      if (event != nil) [window performWindowDragWithEvent:event];
    });
    return true;
  }

  /// AppKit has no public start-resize API; the Dart fallback applies pointer
  /// deltas through setSize / setPosition.
  bool start_resize(WindowResizeEdge) override { return false; }

  bool request_close() override {
    emitClose(WindowCloseReason::close);
    return true;
  }

  const char* backend() const override { return "appkit"; }
};

}  // namespace

std::unique_ptr<PlatformWindow> make_platform_window() {
  return std::make_unique<AppKitWindow>();
}

}  // namespace archoera
