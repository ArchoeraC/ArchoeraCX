using Archoera.Domain;
using Archoera.Domain.Downloads;

namespace Archoera.Application.Downloads;

/// <summary>One install split into a core plan and an optional asset plan.</summary>
/// <param name="Core">
/// Libraries, client jar, logging and loader files. Its root is the loader
/// root (shared game folder or the instance itself).
/// </param>
/// <param name="Assets">
/// The <c>assets/</c> tree rooted at the asset root, or <c>null</c> when assets
/// live in the same root as the core plan.
/// </param>
public sealed record DownloadPlanSplit(DownloadPlan Core, DownloadPlan? Assets)
{
    /// <summary>Plans in execution order: core first, assets second.</summary>
    public IReadOnlyList<DownloadPlan> Plans =>
        Assets is null ? [Core] : [Core, Assets];
}

/// <summary>
/// Separates <c>assets/</c> from a merged game plan. The executor accepts one
/// root per plan, while the user may want shared assets combined with
/// per-instance loader libraries (or the reverse). Splitting keeps both
/// choices independent without teaching Rust about a second root.
/// </summary>
public static class DownloadPlanSplitter
{
    /// <summary>Destination prefix owned by the asset root.</summary>
    public const string AssetsPrefix = "assets/";

    /// <summary>
    /// Moves every <c>assets/</c> file into a plan rooted at
    /// <paramref name="assetsRoot"/>. Returns the original plan when the roots
    /// match or the plan has no asset files.
    /// </summary>
    public static DownloadPlanSplit SplitAssets(DownloadPlan plan, string assetsRoot)
    {
        ArgumentNullException.ThrowIfNull(plan);
        ArgumentException.ThrowIfNullOrWhiteSpace(assetsRoot);

        var coreRoot = Path.TrimEndingDirectorySeparator(Path.GetFullPath(plan.Root));
        var normalizedAssetsRoot = Path.TrimEndingDirectorySeparator(
            Path.GetFullPath(assetsRoot));
        if (string.Equals(coreRoot, normalizedAssetsRoot, PathSemantics.Comparison))
        {
            return new DownloadPlanSplit(plan, null);
        }

        var assets = plan.Files
            .Where(file => IsAsset(file.Dest))
            .ToArray();
        if (assets.Length == 0)
        {
            return new DownloadPlanSplit(plan, null);
        }

        var coreFiles = plan.Files
            .Where(file => !IsAsset(file.Dest))
            .ToArray();
        return new DownloadPlanSplit(
            Build(plan, coreRoot, coreFiles, includePostActions: true),
            Build(plan, normalizedAssetsRoot, assets, includePostActions: false));
    }

    /// <summary>True when the destination belongs to the asset cache.</summary>
    public static bool IsAsset(string dest)
        => dest.StartsWith(AssetsPrefix, StringComparison.OrdinalIgnoreCase);

    private static DownloadPlan Build(
        DownloadPlan source,
        string root,
        IReadOnlyList<PlanFile> files,
        bool includePostActions)
    {
        var builder = new DownloadPlanBuilder(root)
            .WithConcurrency(source.Concurrency)
            .WithPriority(source.Priority)
            .WithBandwidthLimit(source.BandwidthLimit)
            .WithOptions(source.Options);
        foreach (var file in files)
        {
            builder.AddFile(file);
        }

        if (includePostActions)
        {
            foreach (var action in source.Post)
            {
                builder.AddPostAction(action);
            }
        }

        return builder.Build();
    }
}
