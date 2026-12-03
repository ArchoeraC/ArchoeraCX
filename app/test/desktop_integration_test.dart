import 'package:archoera_cx/app/desktop_integration.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('quit stops the window watcher before leaving', () async {
    var stopped = false;
    final exits = <int>[];

    await finishQuit(
      stopWindow: () async => stopped = true,
      quitProcess: exits.add,
    );

    // Native close interception is removed before the process ends; the OS
    // reclaims the runner window, avoiding the GTK teardown race.
    expect(stopped, isTrue);
    expect(exits, [0]);
  });

  test('quit still exits when the watcher cannot be stopped', () async {
    final exits = <int>[];

    await finishQuit(
      stopWindow: () async => throw StateError('native core gone'),
      quitProcess: exits.add,
    );

    expect(exits, [0]);
  });
}
