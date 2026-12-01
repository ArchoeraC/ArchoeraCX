import 'package:archoera_cx/l10n/generated/app_localizations.dart';
import 'package:archoera_cx/stores/providers.dart';
import 'package:archoera_cx/theme/app_theme.dart';
import 'package:archoera_cx/utils/app_paths.dart';
import 'package:archoera_cx/widgets/common/toast.dart';
import 'package:archoera_cx/widgets/instances/create_instance_dialog.dart';
import 'package:archoera_cx/widgets/instances/loader_picker_panel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('creates an instance from the dialog', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [coreClientProvider.overrideWithValue(null)],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ToastOverlay(
            child: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => showCreateInstanceDialog(context),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Create instance'), findsOneWidget);

    // Downloads default to version isolation (versions/<name>).
    final isolation = tester.widget<CheckboxListTile>(
      find.byType(CheckboxListTile),
    );
    expect(isolation.value, isTrue);

    await tester.enterText(find.byType(TextField).first, 'My Test Instance');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Instance created.'), findsOneWidget);
    expect(find.text('Create instance'), findsNothing);

    // Let the global toast timer/exit animation finish before teardown.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('keeps unicode and symbols but rejects path separators', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [coreClientProvider.overrideWithValue(null)],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ToastOverlay(
            child: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => showCreateInstanceDialog(context),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final nameField = find.byType(TextField).first;
    await tester.enterText(nameField, 'A/B');
    await tester.pump();
    expect(find.textContaining('cannot contain'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Create'))
          .onPressed,
      isNull,
    );

    await tester.enterText(nameField, '1.21.4 · Fabric');
    await tester.pump();
    expect(
      find.textContaining(joinPath('versions', '1.21.4 · Fabric')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Create'))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('the whole dialog expands for loaders and shrinks for vanilla', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [coreClientProvider.overrideWithValue(null)],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ToastOverlay(
            child: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => showCreateInstanceDialog(context),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final wide = tester.getSize(find.byType(LoaderPickerPanel)).width;
    expect(find.text('Search versions'), findsOneWidget);

    await tester.ensureVisible(find.text('Vanilla'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vanilla'));
    await tester.pumpAndSettle();

    final narrow = tester.getSize(find.byType(LoaderPickerPanel)).width;
    expect(narrow, lessThan(wide));
    expect(find.text('Search versions'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
