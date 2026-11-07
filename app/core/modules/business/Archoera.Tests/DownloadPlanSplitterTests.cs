using Archoera.Application.Downloads;
using Archoera.Domain.Downloads;

namespace Archoera.Tests;

public sealed class DownloadPlanSplitterTests
{
    private static readonly DownloadHash Hash =
        DownloadHash.Create(DownloadHashAlgorithm.Sha1, new string('a', 40));

    [Fact]
    public void Asset_files_move_to_their_own_root()
    {
        var plan = new DownloadPlanBuilder("/tmp/archoera-game")
            .AddFile(
                "https://resources.example.invalid/aa/hash",
                "assets/objects/aa/hash",
                Hash,
                10)
            .AddFile(
                "https://piston-meta.example.invalid/1.json",
                "assets/indexes/1.json",
                Hash,
                20,
                mirrors: ["https://mirror.example.invalid/1.json"])
            .AddFile(
                "https://maven.example.invalid/a.jar",
                "libraries/a.jar",
                Hash,
                30)
            .AddFile(
                "https://piston-data.example.invalid/client.jar",
                "versions/1.21.4/1.21.4.jar",
                Hash,
                40)
            .Build();

        var split = DownloadPlanSplitter.SplitAssets(
            plan,
            "/tmp/archoera-instance");

        Assert.NotNull(split.Assets);
        Assert.Equal(
            Path.GetFullPath("/tmp/archoera-game"),
            split.Core.Root);
        Assert.Equal(
            Path.GetFullPath("/tmp/archoera-instance"),
            split.Assets!.Root);
        Assert.Equal(70, split.Core.TotalBytes);
        Assert.Equal(30, split.Assets.TotalBytes);
        Assert.Equal(
            ["libraries/a.jar", "versions/1.21.4/1.21.4.jar"],
            split.Core.Files.Select(file => file.Dest).Order().ToArray());
        Assert.Equal(
            ["assets/indexes/1.json", "assets/objects/aa/hash"],
            split.Assets.Files.Select(file => file.Dest).Order().ToArray());
        Assert.Equal(2, split.Plans.Count);
        Assert.Equal(
            ["https://mirror.example.invalid/1.json"],
            split.Assets.Files
                .Single(file => file.Dest == "assets/indexes/1.json")
                .Mirrors);
    }

    [Fact]
    public void Matching_roots_keep_the_original_plan()
    {
        var plan = new DownloadPlanBuilder("/tmp/archoera-game")
            .AddFile("https://example.invalid/a", "assets/objects/aa/a", Hash, 1)
            .Build();

        var split = DownloadPlanSplitter.SplitAssets(plan, "/tmp/archoera-game");

        Assert.Null(split.Assets);
        Assert.Same(plan, split.Core);
        Assert.Single(split.Plans);
    }

    [Fact]
    public void Plans_without_assets_are_not_split()
    {
        var plan = new DownloadPlanBuilder("/tmp/archoera-game")
            .AddFile("https://example.invalid/a.jar", "libraries/a.jar", Hash, 1)
            .Build();

        var split = DownloadPlanSplitter.SplitAssets(
            plan,
            "/tmp/archoera-instance");

        Assert.Null(split.Assets);
        Assert.Same(plan, split.Core);
    }
}
