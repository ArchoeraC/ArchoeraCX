import 'package:archoera_cx/l10n/generated/app_localizations.dart';
import 'package:archoera_cx/pages/onboarding_page.dart';
import 'package:archoera_cx/stores/onboarding.dart';
import 'package:archoera_cx/stores/providers.dart';
import 'package:archoera_cx/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget harness({VoidCallback? onComplete, Future<void> Function()? onQuit}) {
  return ProviderScope(
    // The first-run page must stay usable without the native settings module;
    // the provider falls back to the portable data root.
    overrides: [coreClientProvider.overrideWithValue(null)],
    child: MaterialApp(
      theme: AppTheme.light,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: OnboardingPage(
        onComplete: onComplete,
        onQuit: onQuit ?? () async {},
      ),
    ),
  );
}

/// Pumps the page on a surface tall enough for the whole first-run card so the
/// action row is hit-testable without scrolling.
Future<void> pumpOnboarding(
  WidgetTester tester, {
  VoidCallback? onComplete,
  Future<void> Function()? onQuit,
}) async {
  tester.view.physicalSize = const Size(900, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(harness(onComplete: onComplete, onQuit: onQuit));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('a fresh install needs onboarding until consent is recorded', () async {
    expect(await needsOnboarding(), isTrue);

    await markOnboardingComplete();

    expect(await needsOnboarding(), isFalse);
  });

  test('an older consent version asks again', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'ui.onboardingComplete': true,
      'ui.eulaAcceptedVersion': '0',
    });

    expect(await needsOnboarding(), isTrue);
  });

  testWidgets('continue stays disabled until the EULA is accepted', (
    tester,
  ) async {
    await pumpOnboarding(tester);

    final continueButton = find.byKey(const Key('onboardingContinue'));
    expect(continueButton, findsOneWidget);
    expect(tester.widget<FilledButton>(continueButton).onPressed, isNull);

    await tester.tap(find.byKey(const Key('onboardingEulaCheckbox')));
    await tester.pump();

    expect(tester.widget<FilledButton>(continueButton).onPressed, isNotNull);
  });

  testWidgets('accepting records consent and continues', (tester) async {
    var completed = false;
    await pumpOnboarding(tester, onComplete: () => completed = true);

    await tester.tap(find.byKey(const Key('onboardingEulaCheckbox')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('onboardingContinue')));
    await tester.pumpAndSettle();

    expect(completed, isTrue);
    expect(await needsOnboarding(), isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('ui.eulaAcceptedVersion'), onboardingConsentVersion);
    expect(prefs.getBool('ui.onboardingComplete'), isTrue);
  });

  testWidgets('quit leaves without recording consent', (tester) async {
    var quit = false;
    await pumpOnboarding(tester, onQuit: () async => quit = true);

    await tester.tap(find.byKey(const Key('onboardingQuit')));
    await tester.pumpAndSettle();

    expect(quit, isTrue);
    expect(await needsOnboarding(), isTrue);
  });

  testWidgets('the default instances folder is shown before it is changed', (
    tester,
  ) async {
    await pumpOnboarding(tester);

    final choose = find.byKey(const Key('onboardingChooseRoot'));
    expect(choose, findsOneWidget);
    // The fallback settings provider resolves the platform data root, so the
    // page never offers an empty or relative destination.
    expect(find.text('—'), findsNothing);
  });
}
