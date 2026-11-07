namespace Archoera.Infrastructure.Launch;

internal sealed record LaunchPaths(
    string InstanceRoot,
    string SharedRoot,
    string LibrariesRoot,
    string AssetsRoot,
    string NativesRoot)
{
    /// <summary>
    /// Root that owns <c>versions/</c>, <c>libraries/</c> and <c>assets/</c>
    /// before those directories exist. Instance directories placed under a
    /// <c>versions</c> parent (classic version isolation) share the parent game
    /// root; other instances own their files.
    /// </summary>
    public static string ResolveInstallRoot(string instanceRoot)
    {
        var root = Path.TrimEndingDirectorySeparator(Path.GetFullPath(instanceRoot));
        var parent = Directory.GetParent(root);
        if (parent is not null &&
            string.Equals(
                Path.GetFileName(parent.FullName),
                "versions",
                StringComparison.OrdinalIgnoreCase) &&
            parent.Parent is not null)
        {
            return parent.Parent.FullName;
        }

        return root;
    }

    /// <summary>
    /// Root that owns the loader's <c>libraries/</c>, processor output and
    /// shared client jar. The merged launch profile is per-instance and lives
    /// in the instance folder regardless of this choice.
    /// </summary>
    /// <param name="instanceRoot">The instance's game directory.</param>
    /// <param name="shareLoaderFiles">
    /// <c>true</c> installs into the shared game root so every instance of the
    /// same loader build reuses one copy; <c>false</c> keeps the files inside
    /// the instance (per-instance isolation); <c>null</c> follows whatever
    /// layout is already on disk, which is what repair needs when the user
    /// installed the loader with either choice.
    /// </param>
    public static string ResolveLoaderRoot(string instanceRoot, bool? shareLoaderFiles)
    {
        var root = Path.TrimEndingDirectorySeparator(Path.GetFullPath(instanceRoot));
        if (shareLoaderFiles is false) return root;

        var shared = ResolveInstallRoot(root);
        if (shareLoaderFiles is true) return shared;

        // Auto: an instance that owns libraries/ or versions/ keeps them.
        return HasOwnLoaderFiles(root) ? root : shared;
    }

    /// <summary>
    /// Independent roots for one install: the shared game root, the loader
    /// root and the asset root. Assets can be shared even when loader files are
    /// isolated (and the other way round); both choices must be resolved
    /// before the plan is split.
    /// </summary>
    /// <param name="instanceRoot">The instance's game directory.</param>
    /// <param name="shareLoaderFiles">Libraries/client jar follow the game root.</param>
    /// <param name="shareGameAssets">The <c>assets/</c> tree follows the game root.</param>
    public static (string GameRoot, string LoaderRoot, string AssetsRoot) ResolvePlanRoots(
        string instanceRoot,
        bool shareLoaderFiles,
        bool shareGameAssets)
    {
        var root = Path.TrimEndingDirectorySeparator(Path.GetFullPath(instanceRoot));
        var gameRoot = ResolveInstallRoot(root);
        var loaderRoot = shareLoaderFiles ? gameRoot : root;
        var assetsRoot = shareGameAssets ? gameRoot : root;
        return (gameRoot, loaderRoot, assetsRoot);
    }

    /// <summary>
    /// True when the instance directory already holds loader output of its own
    /// (per-instance isolation) instead of relying on the shared game root.
    /// </summary>
    public static bool HasOwnLoaderFiles(string instanceRoot)
    {
        var root = Path.TrimEndingDirectorySeparator(Path.GetFullPath(instanceRoot));
        return Directory.Exists(Path.Combine(root, "libraries")) ||
               Directory.Exists(Path.Combine(root, "versions"));
    }

    /// <summary>
    /// True when a <c>versions/</c> child looks like a game instance (mods,
    /// configs, saves) rather than a plain loader profile. The launch profile
    /// fallback must not borrow another instance's version JSON: custom pack
    /// names can contain the game and loader name too.
    /// </summary>
    public static bool LooksLikeInstanceDirectory(string directory)
    {
        foreach (var name in new[]
                 {
                     "mods", "config", "logs", "saves", "resourcepacks",
                     "shaderpacks", "options.txt", ".archoera",
                 })
        {
            var path = Path.Combine(directory, name);
            if (File.Exists(path) || Directory.Exists(path)) return true;
        }

        return false;
    }

    public static LaunchPaths Resolve(string instanceRoot)
    {
        var root = Path.TrimEndingDirectorySeparator(Path.GetFullPath(instanceRoot));
        var parent = Directory.GetParent(root);
        var shared = ResolveInstallRoot(root);

        // Keep the legacy PCL-style layout working: an instance folder whose
        // parent already owns libraries/ shares that game root even when the
        // parent is not literally named "versions".
        if (string.Equals(shared, root, StringComparison.Ordinal) &&
            parent is not null &&
            Directory.Exists(Path.Combine(parent.FullName, "libraries")))
        {
            shared = parent.FullName;
        }

        // Libraries and assets are independent: an isolated loader install can
        // still reuse the shared asset cache, and an isolated asset copy can
        // still use shared libraries. Whichever directory already exists wins,
        // so old layouts keep launching without consulting the current switch.
        var libraries = Directory.Exists(Path.Combine(root, "libraries"))
            ? root
            : shared;
        var assets = Directory.Exists(Path.Combine(root, "assets"))
            ? root
            : shared;

        var existingNatives = Path.Combine(root, "natives");
        var natives = Directory.Exists(existingNatives) &&
                      Directory.EnumerateFiles(existingNatives).Any()
            ? existingNatives
            : Path.Combine(root, ".archoera", "natives");

        return new LaunchPaths(
            root,
            shared,
            Path.Combine(libraries, "libraries"),
            Path.Combine(assets, "assets"),
            natives);
    }
}
