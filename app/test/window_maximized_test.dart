import 'package:archoera_cx/stores/providers.dart';
import 'package:archoera_cx/stores/window.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ProviderContainer container() {
    final value = ProviderContainer(
      overrides: [coreClientProvider.overrideWithValue(null)],
    );
    addTearDown(value.dispose);
    return value;
  }

  test('consecutive toggles alternate from the optimistic state', () async {
    final value = container();
    final controller = value.read(windowMaximizedProvider.notifier);
    final applied = <bool>[];

    Future<bool> setMaximized(bool maximized) async {
      applied.add(maximized);
      return true;
    }

    await controller.toggle(setMaximized);
    expect(applied, [true]);
    expect(value.read(windowMaximizedProvider), isTrue);

    // The first restore click must ask for false even if the native state
    // event describing the maximize has not arrived yet.
    await controller.toggle(setMaximized);
    expect(applied, [true, false]);
    expect(value.read(windowMaximizedProvider), isFalse);
  });

  test('a rejected native request reverts the optimistic state', () async {
    final value = container();
    final controller = value.read(windowMaximizedProvider.notifier);

    await controller.toggle((_) async => false);

    expect(value.read(windowMaximizedProvider), isFalse);
  });
}
