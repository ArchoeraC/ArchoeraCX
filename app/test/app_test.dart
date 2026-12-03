import 'package:archoera_cx/app/app.dart';
import 'package:archoera_cx/app/shell.dart';
import 'package:archoera_cx/services/core/downloads/build_policy.dart';
import 'package:archoera_cx/services/core/downloads/download_policy.dart';
import 'package:archoera_cx/stores/instances.dart';
import 'package:archoera_cx/stores/providers.dart';
import 'package:archoera_cx/theme/icons/app_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders the ArchoeraCX app shell', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [coreClientProvider.overrideWithValue(null)],
        child: const ArchoeraApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.textContaining('ArchoeraCX'), findsWidgets);
    expect(find.text('Quick launch'), findsOneWidget);
    expect(find.text('Instances'), findsWidgets);
    expect(find.text('Download'), findsWidgets);
    expect(find.text('Settings'), findsWidgets);
  });

  testWidgets('the dashboard hero mark stays centered on the art panel', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          coreClientProvider.overrideWithValue(null),
          selectedInstanceProvider.overrideWithValue(null),
        ],
        child: const ArchoeraApp(),
      ),
    );
    await tester.pumpAndSettle();

    // The command bar also draws a small add glyph, so pick the hero mark by
    // its 76px size.
    final heroMarks = find
        .byIcon(AppIcons.add)
        .evaluate()
        .where((element) => (element.widget as Icon).size == 76)
        .toList();
    expect(heroMarks, hasLength(1));

    final markFinder = find.byWidget(heroMarks.single.widget);
    // find.ancestor lists ancestors nearest-first; the art panel is the
    // closest Stack above the mark.
    final art = tester.getRect(
      find.ancestor(of: markFinder, matching: find.byType(Stack)).first,
    );
    final mark = tester.getRect(markFinder);
    // The caption hangs at the bottom edge; it must not lift the mark above
    // the optical center of the art panel.
    expect((mark.center.dx - art.center.dx).abs(), lessThan(1.0));
    expect((mark.center.dy - art.center.dy).abs(), lessThan(1.0));
  });

  testWidgets('fits the shell on narrow windows', (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [coreClientProvider.overrideWithValue(null)],
        child: const ArchoeraApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-/download')));
    await tester.pumpAndSettle();
    expect(find.text('Game versions'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits the shell at 700px', (tester) async {
    tester.view.physicalSize = const Size(700, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [coreClientProvider.overrideWithValue(null)],
        child: const ArchoeraApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('nav-/download')));
    await tester.pumpAndSettle();
    expect(find.text('Game versions'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switches the UI language from settings', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [coreClientProvider.overrideWithValue(null)],
        child: const ArchoeraApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    // The language row sits below the appearance groups; scroll it into view
    // before opening the picker.
    final languageRow = find.text('Language');
    await tester.ensureVisible(languageRow);
    await tester.pumpAndSettle();
    await tester.tap(languageRow);
    await tester.pumpAndSettle();
    await tester.tap(find.text('简体中文'));
    await tester.pumpAndSettle();

    expect(find.text('设置'), findsWidgets);
    expect(find.text('外观'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pushes pages in and out around home', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [coreClientProvider.overrideWithValue(null)],
        child: const ArchoeraApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Download'));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-/')));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();

    expect(find.text('Quick launch'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('navigates between shell pages', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [coreClientProvider.overrideWithValue(null)],
        child: const ArchoeraApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('nav-/download')));
    await tester.pumpAndSettle();
    expect(find.text('Game versions'), findsOneWidget);
    // A page-level failure is an empty/error state with a recovery action, not
    // a bare red line.
    expect(find.text('Could not load versions.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('nav-/accounts')));
    await tester.pumpAndSettle();
    expect(find.text('Add account'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('nav-/settings')));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Network'), findsNothing);
    expect(find.text('Compliance'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('page snapshot keeps its aspect ratio', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [coreClientProvider.overrideWithValue(null)],
        child: const ArchoeraApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Download'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final images = tester
        .widgetList<RawImage>(find.byType(RawImage))
        .where((image) => image.fit == BoxFit.fitWidth)
        .toList();
    expect(images, isNotEmpty);
    expect(
      images.every((image) => image.alignment == Alignment.topCenter),
      isTrue,
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard shortcuts use the shell transition', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [coreClientProvider.overrideWithValue(null)],
        child: const ArchoeraApp(),
      ),
    );
    await tester.pumpAndSettle();

    // "View all" must animate like the command bar instead of swapping the
    // indexed stack instantly.
    await tester.tap(find.text('View all').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester
          .widgetList<RawImage>(find.byType(RawImage))
          .where((image) => image.fit == BoxFit.fitWidth),
      isNotEmpty,
    );
    await tester.pumpAndSettle();
    expect(find.text('Refresh'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-/')));
    await tester.pumpAndSettle();

    // The Modrinth shortcut follows the same animated path.
    await tester.tap(find.text('Browse content'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester
          .widgetList<RawImage>(find.byType(RawImage))
          .where((image) => image.fit == BoxFit.fitWidth),
      isNotEmpty,
    );
    await tester.pumpAndSettle();
    expect(find.text('Game versions'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('download content tab fits a narrow window', (tester) async {
    tester.view.physicalSize = const Size(800, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [coreClientProvider.overrideWithValue(null)],
        child: const ArchoeraApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-/download')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mods'));
    await tester.pumpAndSettle();

    expect(find.text('Mods'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opens the task center', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [coreClientProvider.overrideWithValue(null)],
        child: const ArchoeraApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(AppIcons.list));
    await tester.pumpAndSettle();

    expect(find.text('Tasks'), findsOneWidget);
    expect(find.text('No active tasks.'), findsOneWidget);

    // The panel is a right-hand sidebar: pinned to the top of the window and
    // anchored to its right edge instead of rising from the bottom.
    final header = tester.getTopLeft(find.text('Tasks'));
    expect(header.dy, lessThan(120));
    expect(header.dx, greaterThan(900));

    // Escape closes it like any desktop overlay.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Tasks'), findsNothing);

    expect(tester.takeException(), isNull);
  });

  testWidgets('download policy hides the download tab when disabled', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          coreClientProvider.overrideWithValue(null),
          downloadPolicyProvider.overrideWith(
            (ref) async => const DownloadPolicyState(
              enabled: false,
              reason: 'CONSENT_REQUIRED',
              configPath: '/tmp/archoera/compliance.json',
              noticeVersion: 1,
              missingFields: ['acceptRisk'],
            ),
          ),
        ],
        child: const ArchoeraApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('nav-/download')), findsNothing);
    expect(find.text('Download'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings exposes appearance controls and about info', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [coreClientProvider.overrideWithValue(null)],
        child: const ArchoeraApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Color mode'), findsOneWidget);
    expect(find.text('Accent color'), findsOneWidget);
    expect(find.text('Global tint'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);

    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();

    expect(find.text('ENVIRONMENT'), findsOneWidget);
    expect(find.text('Source code'), findsOneWidget);
    expect(find.text('Third-party licenses'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
