using System.Text.Json;
using Archoera.Application.Json;
using Archoera.Application.Modules;
using Archoera.Domain.Settings;
using static Archoera.Infrastructure.Settings.SettingsModuleJson;

namespace Archoera.Infrastructure.Settings;

/// <summary>JSON facade for settings.get / settings.set / settings.setRuntimeOptions.</summary>
public sealed class SettingsModuleService : IModuleMethodHandler
{
    private const string GetMethod = "settings.get";
    private const string SetMethod = "settings.set";
    private const string SetRuntimeOptionsMethod = "settings.setRuntimeOptions";

    private static readonly string[] SupportedMethods =
        [GetMethod, SetMethod, SetRuntimeOptionsMethod];

    private readonly JsonAppSettingsStore _store;
    private readonly Dictionary<string, ModuleMethodDelegate> _handlers;

    public SettingsModuleService(JsonAppSettingsStore? store = null)
    {
        _store = store ?? new JsonAppSettingsStore();
        _handlers = new Dictionary<string, ModuleMethodDelegate>(StringComparer.Ordinal)
        {
            [GetMethod] = GetAsync,
            [SetMethod] = SetAsync,
            [SetRuntimeOptionsMethod] = SetRuntimeOptionsAsync,
        };
    }

    public IReadOnlyCollection<string> Methods => SupportedMethods;

    public async Task<byte[]> HandleAsync(
        string method,
        string? paramsJson,
        CancellationToken cancellationToken)
    {
        try
        {
            return _handlers.TryGetValue(method, out var handler)
                ? await handler(paramsJson, cancellationToken).ConfigureAwait(false)
                : Error("E_UNSUPPORTED", $"unsupported settings method '{method}'");
        }
        catch (OperationCanceledException)
        {
            throw;
        }
        catch (ArgumentException exception)
        {
            return Error("E_INVALID", exception.Message);
        }
        catch (Exception exception)
        {
            return Error("E_INTERNAL", exception.Message);
        }
    }

    private async Task<byte[]> GetAsync(
        string? paramsJson,
        CancellationToken cancellationToken)
    {
        var settings = await _store.LoadAsync(cancellationToken).ConfigureAwait(false);
        return SettingsModuleJson.BuildEnvelope(settings);
    }

    private async Task<byte[]> SetAsync(
        string? paramsJson,
        CancellationToken cancellationToken)
        => await SetAsync(paramsJson, cancellationToken, runtimeOnly: false)
            .ConfigureAwait(false);

    /// <summary>
    /// Runtime-option patch endpoint used by the settings panels. It shares the
    /// parser with <c>settings.set</c> but rejects instance-root changes so a
    /// runtime panel cannot accidentally move every instance.
    /// </summary>
    private async Task<byte[]> SetRuntimeOptionsAsync(
        string? paramsJson,
        CancellationToken cancellationToken)
        => await SetAsync(paramsJson, cancellationToken, runtimeOnly: true)
            .ConfigureAwait(false);

    private async Task<byte[]> SetAsync(
        string? paramsJson,
        CancellationToken cancellationToken,
        bool runtimeOnly)
    {
        if (string.IsNullOrWhiteSpace(paramsJson))
        {
            return Error("E_INVALID", "settings.set requires a JSON object");
        }

        IReadOnlyList<string>? instancesRoots = null;
        string? legacyRoot = null;
        string? javaPath = null;
        var javaPathPresent = false;
        bool? javaAuto = null;
        int? memoryMin = null;
        int? memoryMax = null;
        string? jvmArgs = null;
        var jvmArgsPresent = false;
        string? gcMode = null;
        string? gameArgs = null;
        var gameArgsPresent = false;
        string? downloadSource = null;
        int? downloadConcurrency = null;
        int? downloadPerHost = null;
        string? downloadProxy = null;
        var downloadProxyPresent = false;
        int? windowWidth = null;
        int? windowHeight = null;
        bool? fullscreen = null;
        bool? maximized = null;
        bool? enableGameMode = null;
        bool? enableMangoHud = null;
        bool? useZink = null;
        bool? developerMode = null;
        string? nativeGlfwPath = null;
        var nativeGlfwPathPresent = false;
        string? nativeOpenAlPath = null;
        var nativeOpenAlPathPresent = false;
        string? nativeSdlPath = null;
        var nativeSdlPathPresent = false;
        int? downloadChunkSizeKb = null;
        int? downloadRangeThresholdKb = null;
        int? logRetentionFiles = null;
        int? logRetentionMb = null;
        bool? shareLoaderFiles = null;
        bool? shareGameAssets = null;
        bool? preferPureJavaLoaderInstall = null;
        bool? backupBeforeUpdate = null;
        string? memoryMode = null;
        bool? gameOptimization = null;
        string? wrapperCommand = null;
        var wrapperCommandPresent = false;
        IReadOnlyDictionary<string, string>? environment = null;
        var environmentPresent = false;
        string? preLoadCommand = null;
        var preLoadCommandPresent = false;
        string? preLaunchCommand = null;
        var preLaunchCommandPresent = false;
        string? postExitCommand = null;
        var postExitCommandPresent = false;
        try
        {
            using var document = JsonDocument.Parse(paramsJson);
            var root = document.RootElement;
            if (root.ValueKind != JsonValueKind.Object)
            {
                return Error("E_INVALID", "settings.set requires a JSON object");
            }

            if (root.TryGetProperty("instancesRoots", out var rootsElement) &&
                rootsElement.ValueKind == JsonValueKind.Array)
            {
                var roots = new List<string>();
                foreach (var item in rootsElement.EnumerateArray())
                {
                    if (item.ValueKind == JsonValueKind.String &&
                        !string.IsNullOrWhiteSpace(item.GetString()))
                    {
                        roots.Add(item.GetString()!);
                    }
                }

                instancesRoots = roots;
            }

            if (root.TryGetProperty("instancesRoot", out var rootElement) &&
                rootElement.ValueKind == JsonValueKind.String)
            {
                legacyRoot = rootElement.GetString();
            }

            if (root.TryGetProperty("javaPath", out var javaElement))
            {
                javaPathPresent = true;
                javaPath = javaElement.ValueKind == JsonValueKind.Null
                    ? null
                    : javaElement.ValueKind == JsonValueKind.String
                        ? javaElement.GetString()
                        : throw new ArgumentException("javaPath must be a string or null");
            }

            if (root.TryGetProperty("javaAuto", out var autoElement))
            {
                javaAuto = autoElement.ValueKind is JsonValueKind.True or JsonValueKind.False
                    ? autoElement.GetBoolean()
                    : throw new ArgumentException("javaAuto must be a boolean");
            }

            if (root.TryGetProperty("memoryMinMb", out var minElement))
            {
                memoryMin = minElement.ValueKind == JsonValueKind.Number &&
                            minElement.TryGetInt32(out var min)
                    ? min
                    : throw new ArgumentException("memoryMinMb must be an integer");
            }

            if (root.TryGetProperty("memoryMaxMb", out var maxElement))
            {
                memoryMax = maxElement.ValueKind == JsonValueKind.Number &&
                            maxElement.TryGetInt32(out var max)
                    ? max
                    : throw new ArgumentException("memoryMaxMb must be an integer");
            }

            if (root.TryGetProperty("jvmArgs", out var jvmElement))
            {
                jvmArgsPresent = true;
                jvmArgs = jvmElement.ValueKind == JsonValueKind.Null
                    ? null
                    : jvmElement.ValueKind == JsonValueKind.String
                        ? jvmElement.GetString()
                        : throw new ArgumentException("jvmArgs must be a string or null");
            }

            if (root.TryGetProperty("gcMode", out var gcElement) &&
                gcElement.ValueKind == JsonValueKind.String)
            {
                gcMode = gcElement.GetString();
                if (gcMode is not ("auto" or "g1gc" or "zgc" or "parallel" or "serial" or "shenandoah" or "epsilon"))
                {
                    return Error("E_INVALID", "unsupported gcMode");
                }
            }

            if (root.TryGetProperty("gameArgs", out var gameElement))
            {
                gameArgsPresent = true;
                gameArgs = gameElement.ValueKind == JsonValueKind.Null
                    ? null
                    : gameElement.ValueKind == JsonValueKind.String
                        ? gameElement.GetString()
                        : throw new ArgumentException("gameArgs must be a string or null");
            }

            if (root.TryGetProperty("downloadSource", out var sourceElement))
            {
                downloadSource = sourceElement.ValueKind == JsonValueKind.String
                    ? sourceElement.GetString()
                    : throw new ArgumentException("downloadSource must be a string");
                if (downloadSource is not ("auto" or "official" or "mirror"))
                {
                    return Error("E_INVALID", "unsupported downloadSource");
                }
            }

            if (root.TryGetProperty("downloadConcurrency", out var concurrencyElement))
            {
                downloadConcurrency = concurrencyElement.ValueKind == JsonValueKind.Number &&
                                      concurrencyElement.TryGetInt32(out var concurrency)
                    ? concurrency
                    : throw new ArgumentException("downloadConcurrency must be an integer");
                if (downloadConcurrency is < 1 or > 64)
                {
                    return Error("E_INVALID", "downloadConcurrency must be within 1..64");
                }
            }

            if (root.TryGetProperty("windowWidth", out var widthElement))
            {
                windowWidth = widthElement.ValueKind == JsonValueKind.Number &&
                              widthElement.TryGetInt32(out var width)
                    ? width
                    : throw new ArgumentException("windowWidth must be an integer");
                if (windowWidth is < 640 or > 7680)
                {
                    return Error("E_INVALID", "windowWidth must be within 640..7680");
                }
            }

            if (root.TryGetProperty("windowHeight", out var heightElement))
            {
                windowHeight = heightElement.ValueKind == JsonValueKind.Number &&
                               heightElement.TryGetInt32(out var height)
                    ? height
                    : throw new ArgumentException("windowHeight must be an integer");
                if (windowHeight is < 480 or > 4320)
                {
                    return Error("E_INVALID", "windowHeight must be within 480..4320");
                }
            }

            if (root.TryGetProperty("fullscreen", out var fullscreenElement))
            {
                fullscreen = fullscreenElement.ValueKind is JsonValueKind.True or JsonValueKind.False
                    ? fullscreenElement.GetBoolean()
                    : throw new ArgumentException("fullscreen must be a boolean");
            }

            if (root.TryGetProperty("maximized", out var maximizedElement))
            {
                maximized = maximizedElement.ValueKind is JsonValueKind.True or JsonValueKind.False
                    ? maximizedElement.GetBoolean()
                    : throw new ArgumentException("maximized must be a boolean");
            }

            if (root.TryGetProperty("enableGameMode", out var gameModeElement))
            {
                enableGameMode = gameModeElement.ValueKind is JsonValueKind.True or JsonValueKind.False
                    ? gameModeElement.GetBoolean()
                    : throw new ArgumentException("enableGameMode must be a boolean");
            }

            if (root.TryGetProperty("enableMangoHud", out var mangoHudElement))
            {
                enableMangoHud = mangoHudElement.ValueKind is JsonValueKind.True or JsonValueKind.False
                    ? mangoHudElement.GetBoolean()
                    : throw new ArgumentException("enableMangoHud must be a boolean");
            }

            if (root.TryGetProperty("useZink", out var zinkElement))
            {
                useZink = zinkElement.ValueKind is JsonValueKind.True or JsonValueKind.False
                    ? zinkElement.GetBoolean()
                    : throw new ArgumentException("useZink must be a boolean");
            }

            if (root.TryGetProperty("developerMode", out var developerElement))
            {
                developerMode = developerElement.ValueKind is JsonValueKind.True or JsonValueKind.False
                    ? developerElement.GetBoolean()
                    : throw new ArgumentException("developerMode must be a boolean");
            }

            if (root.TryGetProperty("nativeGlfwPath", out var nativeGlfwElement))
            {
                nativeGlfwPathPresent = true;
                // Normalize throws for a relative or malformed path, which the
                // handler maps to E_INVALID. JSON null clears the override.
                nativeGlfwPath = NativeLibraryPaths.Normalize(
                    JsonReader.StringValue(nativeGlfwElement, "nativeGlfwPath"));
            }

            if (root.TryGetProperty("nativeOpenALPath", out var nativeOpenAlElement))
            {
                nativeOpenAlPathPresent = true;
                nativeOpenAlPath = NativeLibraryPaths.Normalize(
                    JsonReader.StringValue(nativeOpenAlElement, "nativeOpenALPath"));
            }

            if (root.TryGetProperty("nativeSdlPath", out var nativeSdlElement))
            {
                nativeSdlPathPresent = true;
                nativeSdlPath = NativeLibraryPaths.Normalize(
                    JsonReader.StringValue(nativeSdlElement, "nativeSdlPath"));
            }

            if (root.TryGetProperty("downloadChunkSizeKb", out var chunkElement))
            {
                downloadChunkSizeKb = chunkElement.ValueKind == JsonValueKind.Number &&
                                     chunkElement.TryGetInt32(out var chunk)
                    ? chunk
                    : throw new ArgumentException("downloadChunkSizeKb must be an integer");
                if (downloadChunkSizeKb is < 128 or > 8192)
                {
                    return Error("E_INVALID", "downloadChunkSizeKb must be within 128..8192");
                }
            }

            if (root.TryGetProperty("downloadRangeThresholdKb", out var thresholdElement))
            {
                downloadRangeThresholdKb =
                    thresholdElement.ValueKind == JsonValueKind.Number &&
                    thresholdElement.TryGetInt32(out var threshold)
                        ? threshold
                        : throw new ArgumentException("downloadRangeThresholdKb must be an integer");
                if (downloadRangeThresholdKb is < 0 or > 65536)
                {
                    return Error("E_INVALID", "downloadRangeThresholdKb must be within 0..65536");
                }
            }

            if (root.TryGetProperty("logRetentionFiles", out var logFilesElement))
            {
                logRetentionFiles = logFilesElement.ValueKind == JsonValueKind.Number &&
                                    logFilesElement.TryGetInt32(out var logFiles)
                    ? logFiles
                    : throw new ArgumentException("logRetentionFiles must be an integer");
                if (logRetentionFiles is < 2 or > 50)
                {
                    return Error("E_INVALID", "logRetentionFiles must be within 2..50");
                }
            }

            if (root.TryGetProperty("logRetentionMb", out var logMbElement))
            {
                logRetentionMb = logMbElement.ValueKind == JsonValueKind.Number &&
                                 logMbElement.TryGetInt32(out var logMb)
                    ? logMb
                    : throw new ArgumentException("logRetentionMb must be an integer");
                if (logRetentionMb is < 8 or > 512)
                {
                    return Error("E_INVALID", "logRetentionMb must be within 8..512");
                }
            }

            if (root.TryGetProperty("shareLoaderFiles", out var shareElement))
            {
                shareLoaderFiles = shareElement.ValueKind is JsonValueKind.True or JsonValueKind.False
                    ? shareElement.GetBoolean()
                    : throw new ArgumentException("shareLoaderFiles must be a boolean");
            }

            if (root.TryGetProperty("shareGameAssets", out var assetsElement))
            {
                shareGameAssets = assetsElement.ValueKind is JsonValueKind.True or JsonValueKind.False
                    ? assetsElement.GetBoolean()
                    : throw new ArgumentException("shareGameAssets must be a boolean");
            }

            if (root.TryGetProperty("preferPureJavaLoaderInstall", out var pureJavaElement))
            {
                preferPureJavaLoaderInstall =
                    pureJavaElement.ValueKind is JsonValueKind.True or JsonValueKind.False
                        ? pureJavaElement.GetBoolean()
                        : throw new ArgumentException(
                            "preferPureJavaLoaderInstall must be a boolean");
            }

            if (root.TryGetProperty("backupBeforeUpdate", out var backupElement))
            {
                backupBeforeUpdate =
                    backupElement.ValueKind is JsonValueKind.True or JsonValueKind.False
                        ? backupElement.GetBoolean()
                        : throw new ArgumentException(
                            "backupBeforeUpdate must be a boolean");
            }

            if (root.TryGetProperty("memoryMode", out var memoryModeElement))
            {
                memoryMode = memoryModeElement.ValueKind == JsonValueKind.String
                    ? memoryModeElement.GetString()
                    : throw new ArgumentException("memoryMode must be a string");
                if (memoryMode is not (AppSettings.MemoryModes.Auto or AppSettings.MemoryModes.Manual))
                {
                    return Error("E_INVALID", "memoryMode must be 'auto' or 'manual'");
                }
            }

            if (root.TryGetProperty("gameOptimization", out var optimizationElement))
            {
                gameOptimization =
                    optimizationElement.ValueKind is JsonValueKind.True or JsonValueKind.False
                        ? optimizationElement.GetBoolean()
                        : throw new ArgumentException("gameOptimization must be a boolean");
            }

            if (root.TryGetProperty("wrapperCommand", out var wrapperElement))
            {
                wrapperCommandPresent = true;
                wrapperCommand = RuntimeOptionsJson.NormalizeWrapper(
                    JsonReader.StringValue(wrapperElement, "wrapperCommand"));
            }

            if (root.TryGetProperty("environment", out var environmentElement))
            {
                environmentPresent = true;
                // JSON null clears the map; an object replaces it wholesale.
                environment = RuntimeOptionsJson.ReadEnvironment(environmentElement);
            }

            if (root.TryGetProperty("preLoadCommand", out var preLoadElement))
            {
                preLoadCommandPresent = true;
                preLoadCommand = RuntimeOptionsJson.NormalizeCommand(
                    JsonReader.StringValue(preLoadElement, "preLoadCommand"),
                    "preLoadCommand");
            }

            if (root.TryGetProperty("preLaunchCommand", out var preLaunchElement))
            {
                preLaunchCommandPresent = true;
                preLaunchCommand = RuntimeOptionsJson.NormalizeCommand(
                    JsonReader.StringValue(preLaunchElement, "preLaunchCommand"),
                    "preLaunchCommand");
            }

            if (root.TryGetProperty("postExitCommand", out var postExitElement))
            {
                postExitCommandPresent = true;
                postExitCommand = RuntimeOptionsJson.NormalizeCommand(
                    JsonReader.StringValue(postExitElement, "postExitCommand"),
                    "postExitCommand");
            }

            if (runtimeOnly &&
                (instancesRoots is { Count: > 0 } ||
                 !string.IsNullOrWhiteSpace(legacyRoot)))
            {
                return Error(
                    "E_INVALID",
                    "settings.setRuntimeOptions does not accept instance roots");
            }

            if (root.TryGetProperty("downloadProxy", out var proxyElement))
            {
                downloadProxyPresent = true;
                downloadProxy = proxyElement.ValueKind == JsonValueKind.Null
                    ? null
                    : proxyElement.ValueKind == JsonValueKind.String
                        ? proxyElement.GetString()?.Trim()
                        : throw new ArgumentException("downloadProxy must be a string or null");
                if (!string.IsNullOrEmpty(downloadProxy) &&
                    (!Uri.TryCreate(downloadProxy, UriKind.Absolute, out var proxyUri) ||
                     proxyUri.Scheme is not ("http" or "https" or "socks4" or "socks4a"
                         or "socks5" or "socks5h") ||
                     string.IsNullOrEmpty(proxyUri.Host)))
                {
                    return Error(
                        "E_INVALID",
                        "downloadProxy must be an http(s) or socks URL with a host");
                }
            }

            if (root.TryGetProperty("downloadPerHost", out var perHostElement))
            {
                downloadPerHost = perHostElement.ValueKind == JsonValueKind.Number &&
                                  perHostElement.TryGetInt32(out var perHost)
                    ? perHost
                    : throw new ArgumentException("downloadPerHost must be an integer");
                if (downloadPerHost is < 0 or > 64)
                {
                    return Error("E_INVALID", "downloadPerHost must be within 0..64");
                }
            }
        }
        catch (JsonException exception)
        {
            return Error("E_INVALID", exception.Message);
        }

        var current = await _store.LoadAsync(cancellationToken).ConfigureAwait(false);
        if (instancesRoots is { Count: > 0 })
        {
            current = current with
            {
                InstancesRoot = instancesRoots[0],
                InstancesRoots = instancesRoots,
            };
        }
        else if (!string.IsNullOrWhiteSpace(legacyRoot))
        {
            if (!Path.IsPathFullyQualified(legacyRoot))
            {
                return Error("E_INVALID", "instancesRoot must be an absolute directory");
            }

            current = current with
            {
                InstancesRoot = legacyRoot,
                InstancesRoots = [legacyRoot],
            };
        }

        if (javaPathPresent || javaAuto is not null)
        {
            current = current with
            {
                JavaPath = javaPathPresent
                    ? (string.IsNullOrWhiteSpace(javaPath) ? null : javaPath)
                    : current.JavaPath,
                JavaAuto = javaAuto ?? current.JavaAuto,
            };
        }

        if (memoryMin is not null || memoryMax is not null)
        {
            var minimum = memoryMin ?? current.MemoryMinMb;
            var maximum = memoryMax ?? current.MemoryMaxMb;
            if (minimum is < 128 or > 65536 || maximum is < 128 or > 65536 ||
                minimum > maximum)
            {
                return Error("E_INVALID", "memory range must be within 128–65536 MB and min <= max");
            }

            current = current with { MemoryMinMb = minimum, MemoryMaxMb = maximum };
        }

        if (jvmArgsPresent)
        {
            current = current with
            {
                JvmArgs = string.IsNullOrWhiteSpace(jvmArgs) ? null : jvmArgs,
            };
        }

        if (gcMode is not null)
        {
            current = current with { GcMode = gcMode };
        }

        if (gameArgsPresent)
        {
            current = current with
            {
                GameArgs = string.IsNullOrWhiteSpace(gameArgs) ? null : gameArgs,
            };
        }

        if (downloadSource is not null ||
            downloadConcurrency is not null ||
            downloadPerHost is not null)
        {
            current = current with
            {
                DownloadSource = downloadSource ?? current.DownloadSource,
                DownloadConcurrency = downloadConcurrency ?? current.DownloadConcurrency,
                DownloadPerHost = downloadPerHost ?? current.DownloadPerHost,
            };
        }

        if (windowWidth is not null || windowHeight is not null || fullscreen is not null ||
            maximized is not null)
        {
            current = current with
            {
                WindowWidth = windowWidth ?? current.WindowWidth,
                WindowHeight = windowHeight ?? current.WindowHeight,
                Fullscreen = fullscreen ?? current.Fullscreen,
                Maximized = maximized ?? current.Maximized,
            };
        }

        // The two window modes are exclusive. Validating the merged document
        // (not just this patch) also catches "maximized:true" while the stored
        // document is already fullscreen.
        if (current.Fullscreen && current.Maximized)
        {
            return Error(
                "E_INVALID",
                "fullscreen and maximized cannot both be enabled");
        }

        if (enableGameMode is not null)
        {
            current = current with { EnableGameMode = enableGameMode.Value };
        }

        if (enableMangoHud is not null)
        {
            current = current with { EnableMangoHud = enableMangoHud.Value };
        }

        if (useZink is not null)
        {
            current = current with { UseZink = useZink.Value };
        }

        if (developerMode is not null)
        {
            current = current with { DeveloperMode = developerMode.Value };
        }

        if (nativeGlfwPathPresent)
        {
            current = current with { NativeGlfwPath = nativeGlfwPath };
        }

        if (nativeOpenAlPathPresent)
        {
            current = current with { NativeOpenALPath = nativeOpenAlPath };
        }

        if (nativeSdlPathPresent)
        {
            current = current with { NativeSdlPath = nativeSdlPath };
        }

        if (downloadChunkSizeKb is not null ||
            downloadRangeThresholdKb is not null ||
            logRetentionFiles is not null ||
            logRetentionMb is not null)
        {
            current = current with
            {
                DownloadChunkSizeKb = downloadChunkSizeKb ?? current.DownloadChunkSizeKb,
                DownloadRangeThresholdKb =
                    downloadRangeThresholdKb ?? current.DownloadRangeThresholdKb,
                LogRetentionFiles = logRetentionFiles ?? current.LogRetentionFiles,
                LogRetentionMegabytes = logRetentionMb ?? current.LogRetentionMegabytes,
            };
        }

        if (downloadProxyPresent)
        {
            current = current with
            {
                DownloadProxy = string.IsNullOrEmpty(downloadProxy)
                    ? null
                    : downloadProxy,
            };
        }

        if (shareLoaderFiles is not null)
        {
            current = current with { ShareLoaderFiles = shareLoaderFiles.Value };
        }

        if (shareGameAssets is not null)
        {
            current = current with { ShareGameAssets = shareGameAssets.Value };
        }

        if (preferPureJavaLoaderInstall is not null)
        {
            current = current with
            {
                PreferPureJavaLoaderInstall = preferPureJavaLoaderInstall.Value,
            };
        }

        if (backupBeforeUpdate is not null)
        {
            current = current with { BackupBeforeUpdate = backupBeforeUpdate.Value };
        }

        if (memoryMode is not null)
        {
            current = current with { MemoryMode = memoryMode };
        }

        if (gameOptimization is not null)
        {
            current = current with { GameOptimization = gameOptimization.Value };
        }

        if (wrapperCommandPresent)
        {
            current = current with { WrapperCommand = wrapperCommand };
        }

        if (environmentPresent)
        {
            current = current with { Environment = environment };
        }

        if (preLoadCommandPresent)
        {
            current = current with { PreLoadCommand = preLoadCommand };
        }

        if (preLaunchCommandPresent)
        {
            current = current with { PreLaunchCommand = preLaunchCommand };
        }

        if (postExitCommandPresent)
        {
            current = current with { PostExitCommand = postExitCommand };
        }

        if (instancesRoots is not { Count: > 0 } &&
            string.IsNullOrWhiteSpace(legacyRoot) &&
            !javaPathPresent &&
            javaAuto is null &&
            memoryMin is null &&
            memoryMax is null &&
            !jvmArgsPresent &&
            gcMode is null &&
            !gameArgsPresent &&
            downloadSource is null &&
            downloadConcurrency is null &&
            downloadPerHost is null &&
            !downloadProxyPresent &&
            windowWidth is null &&
            windowHeight is null &&
            fullscreen is null &&
            maximized is null &&
            enableGameMode is null &&
            enableMangoHud is null &&
            useZink is null &&
            developerMode is null &&
            !nativeGlfwPathPresent &&
            !nativeOpenAlPathPresent &&
            !nativeSdlPathPresent &&
            downloadChunkSizeKb is null &&
            downloadRangeThresholdKb is null &&
            logRetentionFiles is null &&
            logRetentionMb is null &&
            shareLoaderFiles is null &&
            shareGameAssets is null &&
            preferPureJavaLoaderInstall is null &&
            backupBeforeUpdate is null &&
            memoryMode is null &&
            gameOptimization is null &&
            !wrapperCommandPresent &&
            !environmentPresent &&
            !preLoadCommandPresent &&
            !preLaunchCommandPresent &&
            !postExitCommandPresent)
        {
            return Error("E_INVALID", "settings.set requires at least one field");
        }

        // Instances roots must be absolute and non-empty; SaveAsync validates.
        if (current.Roots.Count == 0)
        {
            return Error("E_INVALID", "at least one instances root is required");
        }

        var saved = await _store.SaveAsync(current, cancellationToken).ConfigureAwait(false);
        return SettingsModuleJson.BuildEnvelope(saved);
    }
}
