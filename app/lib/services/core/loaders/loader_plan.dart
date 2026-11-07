/// Result of building a loader install plan (Forge/NeoForge).
class LoaderPlanResult {
  const LoaderPlanResult({
    required this.plan,
    this.plans = const [],
    required this.versionId,
    required this.versionJson,
    required this.requiresJava,
    this.javaRequiredSteps = const [],
    this.installerPath,
    this.installRoot = '',
    this.profilePath = '',
    this.shareLoaderFiles = true,
  });

  final Map<String, Object?> plan;

  /// Every plan that must run. Usually one; two when the asset cache and the
  /// loader files live under different roots. Falls back to [plan].
  final List<Map<String, Object?>> plans;
  final String versionId;
  final String versionJson;

  /// True when at least one client processor has no native implementation.
  /// Fabric/Quilt are always false; this is about the installer, not about
  /// launching the game (which always needs a Java runtime).
  final bool requiresJava;

  /// Processor steps without a native implementation, for example
  /// `1: net.neoforged.installertools.ConsoleTool`.
  final List<String> javaRequiredSteps;

  /// Instance-relative installer file written by the plan.
  final String? installerPath;

  /// Root that owns `libraries/` and the loader's download cache for this
  /// install: the shared game root, or the instance directory when the user
  /// turned sharing off. Commit and repair must target this root.
  final String installRoot;

  /// Absolute path of the instance-owned `<instance>.json`. The merged
  /// profile is written here, never to the shared `versions/` folder.
  final String profilePath;

  /// True when libraries and processor output are shared with other instances
  /// of the same loader build. The launch profile is always per-instance.
  final bool shareLoaderFiles;
}

/// Download plan for the Forge/NeoForge installer jar alone.
///
/// The installer has to exist locally before `loader.plan` can read its
/// profile; the UI downloads it through this plan and then calls
/// `loader.plan` with [installerPath].
class LoaderInstallerPlan {
  const LoaderInstallerPlan({required this.plan, required this.installerPath});

  final Map<String, Object?> plan;

  /// Absolute local path the download plan writes the installer to.
  final String installerPath;
}

class LoaderCommitResult {
  const LoaderCommitResult({
    required this.versionId,
    required this.versionPath,
  });

  final String versionId;
  final String versionPath;
}
