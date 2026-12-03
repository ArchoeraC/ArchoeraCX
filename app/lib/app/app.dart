import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/generated/app_localizations.dart';
import '../render/app_shaders.dart';
import '../stores/appearance.dart';
import '../stores/locale.dart';
import '../stores/providers.dart';
import '../theme/app_theme.dart';
import '../widgets/common/toast.dart';
import 'window_decor.dart';

class ArchoeraApp extends ConsumerWidget {
  const ArchoeraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final locale = ref.watch(localeProvider);
    final appearance = ref.watch(appearanceProvider);
    final systemAppearance = ref.watch(systemAppearanceProvider).value;

    final accent = appearance.accentMode == AccentMode.system
        ? systemAppearance?.accent
        : appearance.accentColor;
    final systemDark = systemAppearance?.dark;
    final imageBackground = appearance.hasImageBackground;
    // A photo behind translucent panels is only reliably readable with the
    // dark palette and a dim scrim. The same rule as the reference apps:
    // image style forces dark mode and global tint; the stored theme mode is
    // preserved and applies again when the image is removed.
    final themeMode = imageBackground
        ? ThemeMode.dark
        : appearance.themeMode == ThemeMode.system && systemDark != null
        ? (systemDark ? ThemeMode.dark : ThemeMode.light)
        : appearance.themeMode;
    final globalTint = appearance.globalTint || imageBackground;
    final density = switch (appearance.density) {
      UiDensity.compact => VisualDensity.compact,
      UiDensity.standard => VisualDensity.standard,
      UiDensity.comfortable => const VisualDensity(horizontal: 1, vertical: 1),
    };

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      theme: AppTheme.lightWith(
        accent: accent,
        globalTint: globalTint,
        reduceMotion: appearance.reduceMotion,
        density: density,
        imageBackground: imageBackground,
      ),
      darkTheme: AppTheme.darkWith(
        accent: accent,
        globalTint: globalTint,
        reduceMotion: appearance.reduceMotion,
        density: density,
        imageBackground: imageBackground,
      ),
      themeMode: themeMode,
      routerConfig: router,
      // Shader programs are shared by the background, the page transition and
      // interactive panels; loading them above the router keeps a single
      // compiled copy and lets every consumer degrade to its plain fallback.
      builder: (context, child) => AppShaderScope(
        child: DesktopWindowFrame(
          child: ToastOverlay(child: child ?? const SizedBox.shrink()),
        ),
      ),
      locale: locale,
      // material_ui ships its own GlobalMaterialLocalizations; the deprecated
      // flutter_localizations delegates implement the old MaterialLocalizations
      // type, which material_ui widgets cannot resolve (they fall back to an
      // English-only default). GlobalMaterialLocalizations.delegates covers the
      // Flutter, Material and Cupertino strings for every non-English locale.
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
    );
  }
}
