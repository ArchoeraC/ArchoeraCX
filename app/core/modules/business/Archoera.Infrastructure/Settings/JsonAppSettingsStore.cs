using System.Text.Json;
using Archoera.Domain.Settings;

namespace Archoera.Infrastructure.Settings;

/// <summary>
/// Small atomic JSON settings store. It is intentionally not SQLite yet:
/// instance roots are a bootstrap setting, while the instance database will
/// own per-instance metadata later.
/// </summary>
public sealed class JsonAppSettingsStore
{
    private readonly string _dataRoot;
    private readonly string _settingsPath;

    public JsonAppSettingsStore(string? dataRoot = null)
    {
        _dataRoot = AppDataPaths.Normalize(dataRoot ?? AppDataPaths.ResolveDataRoot());
        _settingsPath = AppDataPaths.SettingsPath(_dataRoot);
    }

    public string DataRoot => _dataRoot;
    public string SettingsPathValue => _settingsPath;

    public async Task<AppSettings> LoadAsync(CancellationToken cancellationToken = default)
    {
        var fallback = Defaults();
        if (!File.Exists(_settingsPath))
        {
            return fallback;
        }

        try
        {
            await using var stream = new FileStream(
                _settingsPath,
                FileMode.Open,
                FileAccess.Read,
                FileShare.Read,
                bufferSize: 4096,
                useAsync: true);
            using var document = await JsonDocument
                .ParseAsync(stream, cancellationToken: cancellationToken)
                .ConfigureAwait(false);

            if (document.RootElement.ValueKind != JsonValueKind.Object)
            {
                return fallback;
            }

            var root = document.RootElement;
            var roots = ReadRoots(root);
            if (roots.Count == 0)
            {
                var legacy = ReadString(root, "instancesRoot");
                if (!string.IsNullOrWhiteSpace(legacy) && Path.IsPathFullyQualified(legacy))
                {
                    roots.Add(legacy);
                }
            }

            if (roots.Count == 0)
            {
                roots.Add(fallback.InstancesRoot);
            }

            IReadOnlyList<string> normalized;
            try
            {
                normalized = NormalizeRoots(roots);
            }
            catch (ArgumentException)
            {
                normalized = [fallback.InstancesRoot];
            }

            var javaPath = ReadString(root, "javaPath");
            if (!string.IsNullOrWhiteSpace(javaPath) &&
                !Path.IsPathFullyQualified(javaPath))
            {
                javaPath = null;
            }

            var javaAuto = !root.TryGetProperty("javaAuto", out var autoElement) ||
                           autoElement.ValueKind is not (JsonValueKind.True or JsonValueKind.False) ||
                           autoElement.GetBoolean();
            var memoryMin = ReadInt(root, "memoryMinMb") ?? fallback.MemoryMinMb;
            var memoryMax = ReadInt(root, "memoryMaxMb") ?? fallback.MemoryMaxMb;
            if (memoryMin < 128) memoryMin = fallback.MemoryMinMb;
            if (memoryMax < memoryMin) memoryMax = Math.Max(memoryMin, fallback.MemoryMaxMb);
            // Schema 10 had no automatic sizing. Keep a heap the user actually
            // changed on manual so the upgrade does not silently ignore it.
            var schemaVersion = ReadInt(root, "schemaVersion") ?? 0;
            var memoryMode = ReadString(root, "memoryMode") is { } mode &&
                             mode is AppSettings.MemoryModes.Auto or AppSettings.MemoryModes.Manual
                ? mode
                : schemaVersion < 11 &&
                  (memoryMin != fallback.MemoryMinMb || memoryMax != fallback.MemoryMaxMb)
                    ? AppSettings.MemoryModes.Manual
                    : fallback.MemoryMode;
            var gameOptimization =
                !root.TryGetProperty("gameOptimization", out var optimizeElement) ||
                optimizeElement.ValueKind is not (JsonValueKind.True or JsonValueKind.False) ||
                optimizeElement.GetBoolean();
            var jvmArgs = ReadString(root, "jvmArgs");
            var gcMode = ReadString(root, "gcMode") is { } gc && IsGcMode(gc)
                ? gc
                : fallback.GcMode;
            var gameArgs = ReadString(root, "gameArgs");
            var wrapperCommand = TryNormalizeWrapper(ReadString(root, "wrapperCommand"));
            var environment = RuntimeOptionsJson.TryReadEnvironment(root, "environment");
            var preLoadCommand = TryNormalizeCommand(
                ReadString(root, "preLoadCommand"),
                "preLoadCommand");
            var preLaunchCommand = TryNormalizeCommand(
                ReadString(root, "preLaunchCommand"),
                "preLaunchCommand");
            var postExitCommand = TryNormalizeCommand(
                ReadString(root, "postExitCommand"),
                "postExitCommand");
            var downloadSource = ReadString(root, "downloadSource") is { } source &&
                                 source is "auto" or "official" or "mirror"
                ? source
                : fallback.DownloadSource;
            var downloadConcurrency = ReadInt(root, "downloadConcurrency") ?? fallback.DownloadConcurrency;
            if (downloadConcurrency is < 1 or > 64) downloadConcurrency = fallback.DownloadConcurrency;
            var downloadPerHost = ReadInt(root, "downloadPerHost") ?? fallback.DownloadPerHost;
            if (downloadPerHost is < 0 or > 64) downloadPerHost = fallback.DownloadPerHost;
            var windowWidth = ReadInt(root, "windowWidth") ?? fallback.WindowWidth;
            var windowHeight = ReadInt(root, "windowHeight") ?? fallback.WindowHeight;
            if (windowWidth is < 640 or > 7680) windowWidth = fallback.WindowWidth;
            if (windowHeight is < 480 or > 4320) windowHeight = fallback.WindowHeight;
            var fullscreen = root.TryGetProperty("fullscreen", out var fullscreenElement) &&
                             fullscreenElement.ValueKind is JsonValueKind.True or JsonValueKind.False &&
                             fullscreenElement.GetBoolean();
            // Schema 15 added the window/performance switches. Older documents
            // simply inherit the defaults; fullscreen wins if a hand-edited
            // file somehow contains both window modes.
            var maximized = ReadBool(root, "maximized") && !fullscreen;
            var enableGameMode = ReadBool(root, "enableGameMode");
            var enableMangoHud = ReadBool(root, "enableMangoHud");
            var useZink = ReadBool(root, "useZink");
            var developerMode = ReadBool(root, "developerMode");
            var nativeGlfwPath = NativeLibraryPaths.TryNormalize(
                ReadString(root, "nativeGlfwPath"));
            var nativeOpenAlPath = NativeLibraryPaths.TryNormalize(
                ReadString(root, "nativeOpenALPath"));
            var nativeSdlPath = NativeLibraryPaths.TryNormalize(
                ReadString(root, "nativeSdlPath"));
            var downloadChunkSizeKb = ReadInt(root, "downloadChunkSizeKb") ?? fallback.DownloadChunkSizeKb;
            if (downloadChunkSizeKb is < 128 or > 8192) downloadChunkSizeKb = fallback.DownloadChunkSizeKb;
            var downloadRangeThresholdKb =
                ReadInt(root, "downloadRangeThresholdKb") ?? fallback.DownloadRangeThresholdKb;
            if (downloadRangeThresholdKb is < 0 or > 65536)
                downloadRangeThresholdKb = fallback.DownloadRangeThresholdKb;
            var logRetentionFiles = ReadInt(root, "logRetentionFiles") ?? fallback.LogRetentionFiles;
            if (logRetentionFiles is < 2 or > 50) logRetentionFiles = fallback.LogRetentionFiles;
            var logRetentionMb = ReadInt(root, "logRetentionMb") ?? fallback.LogRetentionMegabytes;
            if (logRetentionMb is < 8 or > 512) logRetentionMb = fallback.LogRetentionMegabytes;
            var shareLoaderFiles =
                !root.TryGetProperty("shareLoaderFiles", out var shareElement) ||
                shareElement.ValueKind is not (JsonValueKind.True or JsonValueKind.False) ||
                shareElement.GetBoolean();
            // Schema 18 adds the independent asset cache switch. Missing fields
            // (all older documents) keep the shared default; assets were never
            // meant to follow the loader-library switch.
            var shareGameAssets =
                !root.TryGetProperty("shareGameAssets", out var assetsElement) ||
                assetsElement.ValueKind is not (JsonValueKind.True or JsonValueKind.False) ||
                assetsElement.GetBoolean();
            // Schema 16 adds the loader install default. Older documents keep
            // the previous behavior (pure Java on).
            var preferPureJavaLoaderInstall =
                !root.TryGetProperty("preferPureJavaLoaderInstall", out var pureJavaElement) ||
                pureJavaElement.ValueKind is not (JsonValueKind.True or JsonValueKind.False) ||
                pureJavaElement.GetBoolean();
            // Schema 17 adds automatic pre-update backups. A missing field (all
            // older documents) keeps the safe default: on.
            var backupBeforeUpdate =
                !root.TryGetProperty("backupBeforeUpdate", out var backupElement) ||
                backupElement.ValueKind is not (JsonValueKind.True or JsonValueKind.False) ||
                backupElement.GetBoolean();
            var downloadProxy = ReadString(root, "downloadProxy")?.Trim();
            if (!string.IsNullOrEmpty(downloadProxy) &&
                (!Uri.TryCreate(downloadProxy, UriKind.Absolute, out var proxyUri) ||
                 proxyUri.Scheme is not ("http" or "https" or "socks4" or "socks4a"
                     or "socks5" or "socks5h") ||
                 string.IsNullOrEmpty(proxyUri.Host)))
            {
                downloadProxy = null;
            }

            // Schema 6 stored the old default of 6; raise it to the new default
            // so existing installs also use the wider per-host budget.
            if (schemaVersion < 7 && downloadPerHost == 6)
            {
                downloadPerHost = fallback.DownloadPerHost;
            }

            // Schema 11 and older used 16 per-host streams and chunked files
            // above 1 MiB at 512 KiB. On a 5k-file install that becomes a
            // handshake/request storm on lossy links, so migrate only untouched
            // defaults; explicit user choices keep their values.
            if (schemaVersion < 12)
            {
                if (downloadPerHost == 16) downloadPerHost = fallback.DownloadPerHost;
                if (downloadChunkSizeKb == 512) downloadChunkSizeKb = fallback.DownloadChunkSizeKb;
                if (downloadRangeThresholdKb == 1024)
                    downloadRangeThresholdKb = fallback.DownloadRangeThresholdKb;
            }

            return fallback with
            {
                InstancesRoot = normalized[0],
                InstancesRoots = normalized,
                JavaPath = string.IsNullOrWhiteSpace(javaPath) ? null : Path.GetFullPath(javaPath),
                JavaAuto = javaAuto,
                MemoryMinMb = memoryMin,
                MemoryMaxMb = memoryMax,
                JvmArgs = string.IsNullOrWhiteSpace(jvmArgs) ? null : jvmArgs,
                GcMode = gcMode,
                GameArgs = string.IsNullOrWhiteSpace(gameArgs) ? null : gameArgs,
                DownloadSource = downloadSource,
                DownloadConcurrency = downloadConcurrency,
                DownloadPerHost = downloadPerHost,
                DownloadProxy = string.IsNullOrEmpty(downloadProxy) ? null : downloadProxy,
                WindowWidth = windowWidth,
                WindowHeight = windowHeight,
                Fullscreen = fullscreen,
                DownloadChunkSizeKb = downloadChunkSizeKb,
                DownloadRangeThresholdKb = downloadRangeThresholdKb,
                LogRetentionFiles = logRetentionFiles,
                LogRetentionMegabytes = logRetentionMb,
                ShareLoaderFiles = shareLoaderFiles,
                ShareGameAssets = shareGameAssets,
                PreferPureJavaLoaderInstall = preferPureJavaLoaderInstall,
                BackupBeforeUpdate = backupBeforeUpdate,
                MemoryMode = memoryMode,
                GameOptimization = gameOptimization,
                WrapperCommand = wrapperCommand,
                Environment = environment,
                PreLoadCommand = preLoadCommand,
                PreLaunchCommand = preLaunchCommand,
                PostExitCommand = postExitCommand,
                Maximized = maximized,
                EnableGameMode = enableGameMode,
                EnableMangoHud = enableMangoHud,
                UseZink = useZink,
                DeveloperMode = developerMode,
                NativeGlfwPath = nativeGlfwPath,
                NativeOpenALPath = nativeOpenAlPath,
                NativeSdlPath = nativeSdlPath,
            };
        }
        catch (Exception exception) when (
            exception is IOException or JsonException or UnauthorizedAccessException)
        {
            return fallback;
        }
    }

    public Task<AppSettings> SaveInstancesRootAsync(
        string instancesRoot,
        CancellationToken cancellationToken = default)
        => SaveInstancesRootsAsync([instancesRoot], cancellationToken);

    public async Task<AppSettings> SaveInstancesRootsAsync(
        IReadOnlyList<string> instancesRoots,
        CancellationToken cancellationToken = default)
    {
        if (instancesRoots is null || instancesRoots.Count == 0)
        {
            throw new ArgumentException("at least one instances root is required", nameof(instancesRoots));
        }

        foreach (var root in instancesRoots)
        {
            if (string.IsNullOrWhiteSpace(root) || !Path.IsPathFullyQualified(root))
            {
                throw new ArgumentException("instances roots must be absolute", nameof(instancesRoots));
            }
        }

        var normalized = NormalizeRoots(instancesRoots);
        var current = await LoadAsync(cancellationToken).ConfigureAwait(false);
        return await SaveAsync(
                current with
                {
                    InstancesRoot = normalized[0],
                    InstancesRoots = normalized,
                },
                cancellationToken)
            .ConfigureAwait(false);
    }

    public async Task<AppSettings> SaveJavaAsync(
        string? javaPath,
        bool javaAuto,
        CancellationToken cancellationToken = default)
    {
        if (!string.IsNullOrWhiteSpace(javaPath))
        {
            if (!Path.IsPathFullyQualified(javaPath))
            {
                throw new ArgumentException("javaPath must be absolute", nameof(javaPath));
            }

            javaPath = Path.GetFullPath(javaPath);
        }

        var current = await LoadAsync(cancellationToken).ConfigureAwait(false);
        return await SaveAsync(
                current with { JavaPath = javaPath, JavaAuto = javaAuto },
                cancellationToken)
            .ConfigureAwait(false);
    }

    public async Task<AppSettings> SaveAsync(
        AppSettings settings,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(settings);
        var normalized = NormalizeRoots(settings.Roots);
        // Defensive: the module validates these, but a direct caller must not
        // be able to persist a relative path that would later be ignored.
        var nativeGlfwPath = NativeLibraryPaths.TryNormalize(settings.NativeGlfwPath);
        var nativeOpenAlPath = NativeLibraryPaths.TryNormalize(settings.NativeOpenALPath);
        var nativeSdlPath = NativeLibraryPaths.TryNormalize(settings.NativeSdlPath);
        foreach (var root in normalized)
        {
            try
            {
                Directory.CreateDirectory(root);
            }
            catch (Exception exception) when (
                exception is IOException or UnauthorizedAccessException)
            {
                // Keep offline/removable roots configured; instance.sync reports it.
            }
        }

        Directory.CreateDirectory(_dataRoot);
        var temporary = _settingsPath + ".tmp";
        await using (var stream = new FileStream(
                         temporary,
                         FileMode.Create,
                         FileAccess.Write,
                         FileShare.None,
                         bufferSize: 4096,
                         useAsync: true))
        {
            await using var writer = new Utf8JsonWriter(stream, new JsonWriterOptions
            {
                Indented = true,
            });
            writer.WriteStartObject();
            writer.WriteNumber("schemaVersion", AppSettings.CurrentSchemaVersion);
            writer.WriteString("instancesRoot", normalized[0]);
            writer.WriteStartArray("instancesRoots");
            foreach (var root in normalized)
            {
                writer.WriteStringValue(root);
            }

            writer.WriteEndArray();
            if (!string.IsNullOrWhiteSpace(settings.JavaPath))
            {
                writer.WriteString("javaPath", settings.JavaPath);
            }
            writer.WriteBoolean("javaAuto", settings.JavaAuto);
            writer.WriteNumber("memoryMinMb", settings.MemoryMinMb);
            writer.WriteNumber("memoryMaxMb", settings.MemoryMaxMb);
            if (!string.IsNullOrWhiteSpace(settings.JvmArgs))
            {
                writer.WriteString("jvmArgs", settings.JvmArgs);
            }
            writer.WriteString("gcMode", settings.GcMode);
            if (!string.IsNullOrWhiteSpace(settings.GameArgs))
            {
                writer.WriteString("gameArgs", settings.GameArgs);
            }

            writer.WriteString("downloadSource", settings.DownloadSource);
            writer.WriteNumber("downloadConcurrency", settings.DownloadConcurrency);
            writer.WriteNumber("downloadPerHost", settings.DownloadPerHost);
            writer.WriteNumber("windowWidth", settings.WindowWidth);
            writer.WriteNumber("windowHeight", settings.WindowHeight);
            writer.WriteBoolean("fullscreen", settings.Fullscreen);
            // Fullscreen wins at the document level as well: writing both true
            // would only make the next load drop the maximized flag anyway.
            writer.WriteBoolean("maximized", settings.Maximized && !settings.Fullscreen);
            writer.WriteBoolean("enableGameMode", settings.EnableGameMode);
            writer.WriteBoolean("enableMangoHud", settings.EnableMangoHud);
            writer.WriteBoolean("useZink", settings.UseZink);
            writer.WriteBoolean("developerMode", settings.DeveloperMode);
            if (nativeGlfwPath is not null)
            {
                writer.WriteString("nativeGlfwPath", nativeGlfwPath);
            }

            if (nativeOpenAlPath is not null)
            {
                writer.WriteString("nativeOpenALPath", nativeOpenAlPath);
            }

            if (nativeSdlPath is not null)
            {
                writer.WriteString("nativeSdlPath", nativeSdlPath);
            }

            writer.WriteNumber("downloadChunkSizeKb", settings.DownloadChunkSizeKb);
            writer.WriteNumber("downloadRangeThresholdKb", settings.DownloadRangeThresholdKb);
            writer.WriteNumber("logRetentionFiles", settings.LogRetentionFiles);
            writer.WriteNumber("logRetentionMb", settings.LogRetentionMegabytes);
            writer.WriteBoolean("shareLoaderFiles", settings.ShareLoaderFiles);
            writer.WriteBoolean("shareGameAssets", settings.ShareGameAssets);
            writer.WriteBoolean(
                "preferPureJavaLoaderInstall",
                settings.PreferPureJavaLoaderInstall);
            writer.WriteBoolean("backupBeforeUpdate", settings.BackupBeforeUpdate);
            writer.WriteString("memoryMode", settings.MemoryMode);
            writer.WriteBoolean("gameOptimization", settings.GameOptimization);
            if (!string.IsNullOrWhiteSpace(settings.WrapperCommand))
            {
                writer.WriteString("wrapperCommand", settings.WrapperCommand);
            }

            WriteCommand(writer, "preLoadCommand", settings.PreLoadCommand);
            WriteCommand(writer, "preLaunchCommand", settings.PreLaunchCommand);
            WriteCommand(writer, "postExitCommand", settings.PostExitCommand);

            RuntimeOptionsJson.WriteEnvironment(writer, "environment", settings.Environment);
            if (!string.IsNullOrWhiteSpace(settings.DownloadProxy))
            {
                writer.WriteString("downloadProxy", settings.DownloadProxy);
            }
            writer.WriteString("updatedAt", DateTimeOffset.UtcNow.ToString("O"));
            writer.WriteEndObject();
            await writer.FlushAsync(cancellationToken).ConfigureAwait(false);
            await stream.FlushAsync(cancellationToken).ConfigureAwait(false);
        }

        File.Move(temporary, _settingsPath, overwrite: true);
        return settings with
        {
            InstancesRoot = normalized[0],
            InstancesRoots = normalized,
            Maximized = settings.Maximized && !settings.Fullscreen,
            NativeGlfwPath = nativeGlfwPath,
            NativeOpenALPath = nativeOpenAlPath,
            NativeSdlPath = nativeSdlPath,
        };
    }

    private AppSettings Defaults()
    {
        var instancesRoot = AppDataPaths.DefaultInstancesRoot(_dataRoot);
        return new AppSettings(
            instancesRoot,
            _dataRoot,
            _settingsPath,
            [instancesRoot]);
    }

    private static List<string> ReadRoots(JsonElement root)
    {
        var result = new List<string>();
        if (!root.TryGetProperty("instancesRoots", out var element) ||
            element.ValueKind != JsonValueKind.Array)
        {
            return result;
        }

        foreach (var item in element.EnumerateArray())
        {
            if (item.ValueKind == JsonValueKind.String &&
                !string.IsNullOrWhiteSpace(item.GetString()))
            {
                result.Add(item.GetString()!);
            }
        }

        return result;
    }

    private static IReadOnlyList<string> NormalizeRoots(IEnumerable<string> roots)
    {
        var seen = new HashSet<string>(
            OperatingSystem.IsWindows() || OperatingSystem.IsMacOS()
                ? StringComparer.OrdinalIgnoreCase
                : StringComparer.Ordinal);
        var result = new List<string>();
        foreach (var root in roots)
        {
            if (string.IsNullOrWhiteSpace(root) || !Path.IsPathFullyQualified(root))
            {
                continue;
            }

            var normalized = AppDataPaths.Normalize(root);
            if (seen.Add(normalized))
            {
                result.Add(normalized);
            }
        }

        return result.Count > 0
            ? result
            : throw new ArgumentException("at least one valid instances root is required", nameof(roots));
    }

    private static bool IsGcMode(string value)
        => value is "auto" or "g1gc" or "zgc" or "parallel" or "serial" or "shenandoah" or "epsilon";

    /// <summary>
    /// A hand-edited settings file must not prevent the launcher from loading:
    /// an invalid wrapper is dropped instead of throwing.
    /// </summary>
    private static string? TryNormalizeWrapper(string? value)
    {
        try
        {
            return RuntimeOptionsJson.NormalizeWrapper(value);
        }
        catch (ArgumentException)
        {
            return null;
        }
    }

    /// <summary>
    /// A hand-edited settings file must not prevent loading: an invalid
    /// launcher command is dropped (treated as "no command").
    /// </summary>
    private static string? TryNormalizeCommand(string? value, string fieldName)
    {
        try
        {
            return RuntimeOptionsJson.NormalizeCommand(value, fieldName);
        }
        catch (ArgumentException)
        {
            return null;
        }
    }

    private static void WriteCommand(Utf8JsonWriter writer, string name, string? command)
    {
        if (!string.IsNullOrWhiteSpace(command))
        {
            writer.WriteString(name, command);
        }
    }

    private static int? ReadInt(JsonElement root, string name)
        => root.TryGetProperty(name, out var element) &&
           element.ValueKind == JsonValueKind.Number &&
           element.TryGetInt32(out var value)
            ? value
            : null;

    private static string? ReadString(JsonElement root, string name)
        => root.TryGetProperty(name, out var element) &&
           element.ValueKind == JsonValueKind.String
            ? element.GetString()
            : null;

    /// <summary>Missing or mistyped booleans fall back to <c>false</c>.</summary>
    private static bool ReadBool(JsonElement root, string name)
        => root.TryGetProperty(name, out var element) &&
           element.ValueKind is JsonValueKind.True or JsonValueKind.False &&
           element.GetBoolean();
}
