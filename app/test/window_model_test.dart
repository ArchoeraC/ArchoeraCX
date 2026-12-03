import 'package:archoera_cx/services/core/window/window.dart';
import 'package:archoera_cx/theme/icons/app_icon_data.dart';
import 'package:archoera_cx/theme/icons/app_icons.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('decoration mode round-trips and falls back to system', () {
    for (final mode in WindowDecorMode.values) {
      expect(WindowDecorMode.fromWire(mode.wireName), mode);
    }
    expect(WindowDecorMode.fromWire('caption'), WindowDecorMode.caption);
    expect(WindowDecorMode.fromWire('borderless'), WindowDecorMode.borderless);
    expect(WindowDecorMode.fromWire('unknown'), WindowDecorMode.borderless);
    expect(WindowDecorMode.fromWire(null), WindowDecorMode.borderless);
  });

  test('window state parses a native snapshot', () {
    final state = WindowState.tryParse(<String, Object?>{
      'minimized': true,
      'focused': true,
      'maximized': false,
      'fullscreen': true,
      'hidden': false,
      'geometryKnown': true,
      'x': 12,
      'y': 34,
      'width': 1280,
      'height': 720,
    });
    expect(state, isNotNull);
    expect(state!.minimized, isTrue);
    expect(state.focused, isTrue);
    expect(state.maximized, isFalse);
    expect(state.fullscreen, isTrue);
    expect(state.hidden, isFalse);
    expect(state.geometryKnown, isTrue);
    expect(state.x, 12);
    expect(state.y, 34);
    expect(state.width, 1280);
    expect(state.height, 720);
  });

  test('window state rejects non-maps and defaults missing fields', () {
    expect(WindowState.tryParse(null), isNull);
    expect(WindowState.tryParse('state'), isNull);

    final state = WindowState.tryParse(<String, Object?>{'maximized': true});
    expect(state, const WindowState(maximized: true));
  });

  test('caption controls use plain, optically matched glyphs', () {
    expect(AppIcons.windowMinimize, AppIconData.minus);
    expect(AppIcons.windowMaximize, AppIconData.square);
    expect(AppIcons.windowRestore, AppIconData.copy);
  });

  test('window state equality includes geometry', () {
    const base = WindowState(width: 800, height: 600);
    expect(base, const WindowState(width: 800, height: 600));
    expect(base == const WindowState(width: 800, height: 601), isFalse);
    expect(base.hashCode, const WindowState(width: 800, height: 600).hashCode);
  });
}
