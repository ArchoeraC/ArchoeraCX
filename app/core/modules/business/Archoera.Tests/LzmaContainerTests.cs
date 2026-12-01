using System.IO.Compression;
using System.Text;
using Archoera.Infrastructure.Loaders.Native;

namespace Archoera.Tests;

public sealed class LzmaContainerTests
{
    [Fact]
    public void Decompresses_a_raw_lzma_alone_stream()
    {
        // Generated with `xz --format=lzma`; public test payload, not a real
        // binarypatcher artifact. This keeps a self-contained regression anchor
        // for the LZMA-alone 13-byte header + raw stream contract.
        const string payload =
            "ArchoeraCX LZMA golden fixture for binarypatcher .lzma payload.\n";
        var encoded = Convert.FromBase64String(
            "XQAAgAD//////////wAgnIhmp+MablKUUc9NW2fi5sQT7u+87EHEInCuoddk8ZmHi/4qUgTOH6V/GdCEvAf3oVMFw/DEHxiCdwZucLAsdH//96+wAA==");

        var decoded = LzmaContainer.Decompress(encoded);

        Assert.Equal(payload, Encoding.UTF8.GetString(decoded));
    }

    [Theory]
    [InlineData("ARCHOERACX_LZMA_PATCH_1201")]
    [InlineData("ARCHOERACX_LZMA_PATCH_1211")]
    public void Decompresses_a_real_binarypatcher_payload(string variable)
    {
        var path = Environment.GetEnvironmentVariable(variable);
        if (string.IsNullOrWhiteSpace(path) || !File.Exists(path))
        {
            return;
        }

        var payload = LzmaContainer.Decompress(File.ReadAllBytes(path));

        using var archive = new ZipArchive(new MemoryStream(payload), ZipArchiveMode.Read);
        var patches = archive.Entries
            .Where(entry => entry.FullName.EndsWith(".binpatch", StringComparison.Ordinal))
            .ToList();
        Assert.NotEmpty(patches);
    }
}
