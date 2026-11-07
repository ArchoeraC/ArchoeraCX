import 'package:shared_preferences/shared_preferences.dart';

/// Version of the first-run consent text.
///
/// Bump this whenever the EULA summary or the accepted terms change: a user
/// who accepted an older version is asked again instead of inheriting consent
/// for text they never saw.
const onboardingConsentVersion = '1';

const _eulaVersionKey = 'ui.eulaAcceptedVersion';
const _completeKey = 'ui.onboardingComplete';

/// True when the first-run flow still has to run.
///
/// This covers both a fresh install and a build whose consent text changed
/// since the last launch. A missing preference store keeps the gate closed:
/// consent cannot be recorded, so it must not be assumed.
Future<bool> needsOnboarding() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_completeKey) != true ||
        prefs.getString(_eulaVersionKey) != onboardingConsentVersion;
  } catch (_) {
    return true;
  }
}

/// Records the accepted consent version and that the first-run flow finished.
///
/// The two keys are written together so a partially completed flow (for
/// example a crash between the EULA step and the instance folder step) shows
/// the onboarding again instead of entering the shell without consent.
Future<void> markOnboardingComplete() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_eulaVersionKey, onboardingConsentVersion);
  await prefs.setBool(_completeKey, true);
}
