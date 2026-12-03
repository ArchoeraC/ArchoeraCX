import 'dart:math' as math;

import 'package:archoera_cx/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color foreground, Color background) {
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
}

void main() {
  test('tertiary text meets AA on every neutral surface', () {
    for (final tokens in [AppTokens.light, AppTokens.dark]) {
      for (final surface in [
        tokens.bg,
        tokens.surface1,
        tokens.surface2,
        tokens.surface3,
      ]) {
        expect(
          _contrast(tokens.textTertiary, surface),
          greaterThanOrEqualTo(4.5),
          reason: 'helper text on ${surface.toARGB32().toRadixString(16)}',
        );
      }
    }
  });
  test('image mode swaps the hover plate for a light wash', () {
    final solid = AppTokens.dark.withAccent(
      AppTokens.brandAccent,
      brightness: Brightness.dark,
    );
    expect(solid.hoverFill, solid.surface2);
    expect(solid.pressedFill, isNull);

    final image = AppTokens.dark.withAccent(
      AppTokens.brandAccent,
      brightness: Brightness.dark,
      imageBackground: true,
    );
    // An 0.86-alpha surface2 reads as a solid block on the wallpaper, so rows
    // and tiles borrow the command bar's foreground wash instead.
    expect(image.hoverFill.a, closeTo(0.10, 0.001));
    expect(image.hoverFill, isNot(image.surface2));
    expect(image.pressedFill?.a, closeTo(0.16, 0.001));
  });
}
