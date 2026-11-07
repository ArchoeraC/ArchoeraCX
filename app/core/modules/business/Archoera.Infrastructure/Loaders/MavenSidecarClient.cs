using System.Net;
using System.Net.Http.Headers;
using System.Text;
using Archoera.Application.Loaders;

namespace Archoera.Infrastructure.Loaders;

/// <summary>Published SHA-1 and byte size of one Maven artifact.</summary>
/// <param name="Sha1">Lower-case 40-character SHA-1 from the <c>.sha1</c> sidecar.</param>
/// <param name="Size">Content-Length reported by the artifact URL.</param>
public sealed record MavenArtifactMetadata(string Sha1, long Size);

/// <summary>
/// Reads the official Maven <c>.sha1</c> sidecar and the HTTP
/// <c>Content-Length</c> for a Forge/NeoForge artifact. No authentication, no
/// URL guessing and no third-party mirrors: the caller supplies the exact
/// artifact URL and the injected <see cref="HttpClient"/>.
/// </summary>
/// <remarks>
/// When HEAD is rejected or omits <c>Content-Length</c>, a one-byte range GET is
/// used and the total is read from <c>Content-Range</c>. A missing size fails
/// with <see cref="ForgeDownloadErrorCode.MissingSize"/> instead of emitting a
/// plan the Rust executor would reject.
/// <para>
/// Transport timeouts and transient HTTP statuses are retried a bounded number
/// of times. Maven hosts used by loader profiles (notably
/// <c>maven.fabricmc.net</c>) are intermittently slow from some networks, and
/// a single timeout must not fail a pack installation when the next attempt
/// would have succeeded. Non-retryable answers (404/410, malformed bodies and
/// caller cancellation) still fail on the first attempt.
/// </para>
/// </remarks>
public sealed class MavenSidecarClient
{
    private const int MaxSidecarBytes = 4_096;

    /// <summary>One initial attempt plus two retries for transient failures.</summary>
    private const int MaxAttempts = 3;

    /// <summary>Backoff between attempts; short because the payload is tiny.</summary>
    private static readonly TimeSpan[] RetryDelays =
    [
        TimeSpan.FromMilliseconds(200),
        TimeSpan.FromMilliseconds(600),
    ];

    private readonly HttpClient _httpClient;
    private readonly string? _userAgent;

    /// <summary>Creates a client over an injected <see cref="HttpClient"/>.</summary>
    /// <param name="httpClient">Transport; this type never disposes it.</param>
    /// <param name="userAgent">Optional identifiable user agent.</param>
    public MavenSidecarClient(HttpClient httpClient, string? userAgent = null)
    {
        ArgumentNullException.ThrowIfNull(httpClient);
        _httpClient = httpClient;
        _userAgent = string.IsNullOrWhiteSpace(userAgent) ? null : userAgent.Trim();
    }

    /// <summary>Fetches the SHA-1 sidecar, then the artifact size.</summary>
    /// <exception cref="ForgeDownloadException">
    /// <c>NOT_FOUND</c>, <c>INVALID_RESPONSE</c>, <c>MISSING_SIZE</c> or
    /// <c>NETWORK_ERROR</c>.
    /// </exception>
    public async Task<MavenArtifactMetadata> GetMetadataAsync(
        Uri artifactUri,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(artifactUri);

        var sha1 = await GetSha1Async(artifactUri, cancellationToken).ConfigureAwait(false);
        var size = await GetSizeAsync(artifactUri, cancellationToken).ConfigureAwait(false);
        return new MavenArtifactMetadata(sha1, size);
    }

    /// <summary>Fetches and validates the artifact's <c>.sha1</c> sidecar.</summary>
    /// <exception cref="ForgeDownloadException">
    /// <c>NOT_FOUND</c>, <c>INVALID_RESPONSE</c> or <c>NETWORK_ERROR</c>.
    /// </exception>
    public async Task<string> GetSha1Async(
        Uri artifactUri,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(artifactUri);

        var sidecarUri = ForgeMavenUrls.Sidecar(artifactUri);
        using var response = await SendAsync(
                () => CreateRequest(HttpMethod.Get, sidecarUri),
                sidecarUri,
                cancellationToken)
            .ConfigureAwait(false);
        EnsureSuccess(response, sidecarUri, "sha1 sidecar");

        if (response.Content is null)
        {
            throw new ForgeDownloadException(
                ForgeDownloadErrorCode.InvalidResponse,
                $"sha1 sidecar has no body: {sidecarUri}");
        }

        string text;
        try
        {
            await using var stream = await response.Content
                .ReadAsStreamAsync(cancellationToken)
                .ConfigureAwait(false);
            using var buffer = new MemoryStream(MaxSidecarBytes);
            var chunk = new byte[512];
            var total = 0;

            while (true)
            {
                var read = await stream
                    .ReadAsync(chunk.AsMemory(0, chunk.Length), cancellationToken)
                    .ConfigureAwait(false);
                if (read == 0)
                {
                    break;
                }

                total += read;
                if (total > MaxSidecarBytes)
                {
                    throw new ForgeDownloadException(
                        ForgeDownloadErrorCode.InvalidResponse,
                        $"sha1 sidecar is larger than {MaxSidecarBytes} bytes: {sidecarUri}");
                }

                buffer.Write(chunk, 0, read);
            }

            text = Encoding.UTF8.GetString(buffer.GetBuffer(), 0, checked((int)buffer.Length));
        }
        catch (OperationCanceledException) when (!cancellationToken.IsCancellationRequested)
        {
            throw new ForgeDownloadException(
                ForgeDownloadErrorCode.NetworkError,
                $"timed out while reading the sha1 sidecar: {sidecarUri}");
        }
        catch (IOException exception)
        {
            throw new ForgeDownloadException(
                ForgeDownloadErrorCode.NetworkError,
                $"failed to read sha1 sidecar: {sidecarUri}",
                innerException: exception);
        }

        var value = text.Trim().TrimStart('\uFEFF').Trim();
        if (value.Length != 40 || !IsHex(value))
        {
            throw new ForgeDownloadException(
                ForgeDownloadErrorCode.InvalidResponse,
                $"sha1 sidecar is not a 40-character hex digest: {sidecarUri}");
        }

        return value.ToLowerInvariant();
    }

    /// <summary>
    /// Resolves the artifact size from HEAD, falling back to a one-byte range
    /// GET when the server rejects HEAD or omits <c>Content-Length</c>.
    /// </summary>
    /// <exception cref="ForgeDownloadException">
    /// <c>NOT_FOUND</c>, <c>INVALID_RESPONSE</c>, <c>MISSING_SIZE</c> or
    /// <c>NETWORK_ERROR</c>.
    /// </exception>
    public async Task<long> GetSizeAsync(
        Uri artifactUri,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(artifactUri);

        using (var response = await SendAsync(
                () => CreateRequest(HttpMethod.Head, artifactUri),
                artifactUri,
                cancellationToken)
            .ConfigureAwait(false))
        {
            if (response.StatusCode is HttpStatusCode.NotFound or HttpStatusCode.Gone)
            {
                throw NotFound(artifactUri, "artifact");
            }

            if (response.IsSuccessStatusCode)
            {
                if (response.Content?.Headers.ContentLength is { } length && length >= 0)
                {
                    return length;
                }
            }
            else if (response.StatusCode is not (HttpStatusCode.MethodNotAllowed
                                                or HttpStatusCode.NotImplemented))
            {
                throw new ForgeDownloadException(
                    ForgeDownloadErrorCode.InvalidResponse,
                    $"HEAD returned HTTP {(int)response.StatusCode}: {artifactUri}",
                    (int)response.StatusCode);
            }
        }

        return await GetSizeByRangeAsync(artifactUri, cancellationToken).ConfigureAwait(false);
    }

    private async Task<long> GetSizeByRangeAsync(
        Uri artifactUri,
        CancellationToken cancellationToken)
    {
        using var response = await SendAsync(
                () =>
                {
                    var request = CreateRequest(HttpMethod.Get, artifactUri);
                    request.Headers.Range = new RangeHeaderValue(0, 0);
                    return request;
                },
                artifactUri,
                cancellationToken)
            .ConfigureAwait(false);

        if (response.StatusCode is HttpStatusCode.NotFound or HttpStatusCode.Gone)
        {
            throw NotFound(artifactUri, "artifact");
        }

        if (response.StatusCode == HttpStatusCode.PartialContent)
        {
            if (response.Content?.Headers.ContentRange?.Length is { } total && total >= 0)
            {
                return total;
            }

            throw MissingSize(artifactUri, "206 response has no Content-Range total");
        }

        if (response.IsSuccessStatusCode)
        {
            // The server ignored Range and answered 200: Content-Length is the
            // full artifact size (the body itself is never read here).
            if (response.Content?.Headers.ContentLength is { } length && length >= 0)
            {
                return length;
            }

            throw MissingSize(artifactUri, "Content-Length is missing");
        }

        throw new ForgeDownloadException(
            ForgeDownloadErrorCode.InvalidResponse,
            $"range GET returned HTTP {(int)response.StatusCode}: {artifactUri}",
            (int)response.StatusCode);
    }

    /// <summary>
    /// Sends one request, retrying transport failures and transient statuses.
    /// Each attempt gets a fresh <see cref="HttpRequestMessage"/> because a
    /// request instance cannot be sent twice.
    /// </summary>
    private async Task<HttpResponseMessage> SendAsync(
        Func<HttpRequestMessage> requestFactory,
        Uri uri,
        CancellationToken cancellationToken)
    {
        for (var attempt = 1; ; attempt++)
        {
            cancellationToken.ThrowIfCancellationRequested();

            HttpResponseMessage response;
            using (var request = requestFactory())
            {
                try
                {
                    response = await _httpClient
                        .SendAsync(
                            request,
                            HttpCompletionOption.ResponseHeadersRead,
                            cancellationToken)
                        .ConfigureAwait(false);
                }
                catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
                {
                    throw;
                }
                catch (OperationCanceledException exception)
                {
                    if (attempt >= MaxAttempts)
                    {
                        throw new ForgeDownloadException(
                            ForgeDownloadErrorCode.NetworkError,
                            $"request timed out: {uri}",
                            innerException: exception);
                    }

                    await DelayBeforeRetryAsync(attempt, cancellationToken)
                        .ConfigureAwait(false);
                    continue;
                }
                catch (HttpRequestException exception)
                {
                    if (attempt >= MaxAttempts)
                    {
                        throw new ForgeDownloadException(
                            ForgeDownloadErrorCode.NetworkError,
                            $"request failed: {uri}: {exception.Message}",
                            innerException: exception);
                    }

                    await DelayBeforeRetryAsync(attempt, cancellationToken)
                        .ConfigureAwait(false);
                    continue;
                }
            }

            if (attempt < MaxAttempts && IsTransient(response.StatusCode))
            {
                // A 5xx/429 answer is discarded and retried; the final attempt
                // returns it so the caller keeps the concrete status code.
                response.Dispose();
                await DelayBeforeRetryAsync(attempt, cancellationToken)
                    .ConfigureAwait(false);
                continue;
            }

            return response;
        }
    }

    /// <summary>
    /// HTTP statuses that mean "try again", not "the artifact is wrong".
    /// 425 is Too Early, which this target framework does not name.
    /// </summary>
    private static bool IsTransient(HttpStatusCode status)
        => status is HttpStatusCode.RequestTimeout
            or HttpStatusCode.TooManyRequests
            or HttpStatusCode.InternalServerError
            or HttpStatusCode.BadGateway
            or HttpStatusCode.ServiceUnavailable
            or HttpStatusCode.GatewayTimeout
            || (int)status == 425;

    private static Task DelayBeforeRetryAsync(
        int attempt,
        CancellationToken cancellationToken)
        => Task.Delay(RetryDelays[attempt - 1], cancellationToken);

    private static void EnsureSuccess(
        HttpResponseMessage response,
        Uri uri,
        string what)
    {
        if (response.StatusCode is HttpStatusCode.NotFound or HttpStatusCode.Gone)
        {
            throw NotFound(uri, what);
        }

        if (!response.IsSuccessStatusCode)
        {
            throw new ForgeDownloadException(
                ForgeDownloadErrorCode.InvalidResponse,
                $"{what} returned HTTP {(int)response.StatusCode}: {uri}",
                (int)response.StatusCode);
        }
    }

    private static ForgeDownloadException NotFound(Uri uri, string what)
        => new(
            ForgeDownloadErrorCode.NotFound,
            $"{what} was not found: {uri}",
            (int)HttpStatusCode.NotFound);

    private static ForgeDownloadException MissingSize(Uri uri, string detail)
        => new(
            ForgeDownloadErrorCode.MissingSize,
            $"cannot determine the size of {uri}: {detail}");

    private HttpRequestMessage CreateRequest(HttpMethod method, Uri uri)
    {
        var request = new HttpRequestMessage(method, uri);
        AddUserAgent(request);
        return request;
    }

    private void AddUserAgent(HttpRequestMessage request)
    {
        if (_userAgent is not null)
        {
            request.Headers.TryAddWithoutValidation("User-Agent", _userAgent);
        }
    }

    private static bool IsHex(string value)
    {
        foreach (var character in value)
        {
            if (!Uri.IsHexDigit(character))
            {
                return false;
            }
        }

        return true;
    }
}
