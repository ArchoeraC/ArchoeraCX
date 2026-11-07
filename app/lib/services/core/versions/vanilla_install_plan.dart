/// Plan returned by `version.plan`.
final class VanillaInstallPlan {
  const VanillaInstallPlan({
    required this.plan,
    this.plans = const [],
    required this.versionId,
    required this.versionJson,
    required this.installRoot,
    this.profilePath = '',
  });

  final Map<String, Object?> plan;

  /// Every plan that must run: the core plan and, when assets use a different
  /// root, the asset plan. Falls back to [plan] when the backend is older.
  final List<Map<String, Object?>> plans;
  final String versionId;
  final String versionJson;
  final String installRoot;

  /// Absolute `<instance>/<instance>.json` for the merged launch profile.
  final String profilePath;
}
