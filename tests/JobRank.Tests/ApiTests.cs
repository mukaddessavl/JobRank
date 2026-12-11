using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using System.Text.Json.Serialization;
using JobRank.Application.Auth;
using JobRank.Infrastructure.Persistence;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;

namespace JobRank.Tests;

public sealed partial class ApiTests : IDisposable
{
    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web)
    {
        Converters = { new JsonStringEnumConverter() }
    };

    private readonly TestDatabase _test = new();
    private readonly WebApplicationFactory<Program> _factory;

    public ApiTests()
    {
        _factory = new WebApplicationFactory<Program>().WithWebHostBuilder(web =>
        {
            web.UseEnvironment("Development");
            web.UseSetting("Jwt:SigningKey", "yalnizca-test-icin-kullanilan-anahtar-123456");
            web.UseSetting("RateLimiting:AuthPermitsPerMinute", "8");
            web.ConfigureTestServices(services =>
            {
                services.RemoveAll<DbContextOptions<AppDbContext>>();
                services.RemoveAll<IDbContextOptionsConfiguration<AppDbContext>>();
                services.AddDbContext<AppDbContext>(o => o.UseSqlite(_test.ConnectionString));
            });
        });
    }

    public void Dispose()
    {
        _factory.Dispose();
        _test.Dispose();
    }

    [Theory]
    [InlineData("GET", "/api/home/showcase")]
    [InlineData("POST", "/api/matches/start")]
    [InlineData("GET", "/api/leaderboard/weekly")]
    [InlineData("GET", "/api/leaderboard/champions")]
    [InlineData("GET", "/api/me")]
    [InlineData("GET", "/api/admin/questions")]
    [InlineData("GET", "/api/admin/professions")]
    [InlineData("GET", "/api/admin/users")]
    public async Task Endpoints_require_a_token(string method, string url)
    {
        var response = await _factory.CreateClient().SendAsync(new HttpRequestMessage(new HttpMethod(method), url));
        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task Full_game_flow_over_http()
    {
        var client = _factory.CreateClient();
        var auth = await RegisterAsync(client);
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", auth.AccessToken);

        var empty = await client.GetFromJsonAsync<JsonElement>("/api/home/showcase");
        Assert.Equal(JsonValueKind.Null, empty.GetProperty("leader").ValueKind);

        var startResponse = await client.PostAsync("/api/matches/start", null);
        var startBody = await startResponse.Content.ReadAsStringAsync();
        Assert.True(startResponse.IsSuccessStatusCode, startBody);
        Assert.DoesNotContain("correct", startBody, StringComparison.OrdinalIgnoreCase);
        Assert.DoesNotContain("explanation", startBody, StringComparison.OrdinalIgnoreCase);
        var start = JsonDocument.Parse(startBody).RootElement;
        Assert.Equal("Easy", start.GetProperty("questions")[0].GetProperty("difficulty").GetString());
        Assert.EndsWith("Z", start.GetProperty("expiresAtUtc").GetString());

        var submitUrl = $"/api/matches/{start.GetProperty("matchId").GetGuid()}/submit";
        var answers = start.GetProperty("questions").EnumerateArray()
            .Select(q => new { questionId = q.GetProperty("questionId").GetInt32(), selectedOption = 0, responseTimeSeconds = 0 })
            .ToArray();

        // Anında gönderim süre denetimine takılır.
        Assert.Equal("inconsistent_timing", await ErrorCodeAsync(
            await client.PostAsJsonAsync(submitUrl, new { answers }), HttpStatusCode.BadRequest));
        // Geçersiz gövdeler 400 döner.
        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync(submitUrl, new { })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync(submitUrl,
            new { answers = new[] { new { questionId = 1, selectedOption = 7, responseTimeSeconds = 5 } } })).StatusCode);

        await using (var db = _test.CreateContext())
        {
            await db.MatchSessions.ExecuteUpdateAsync(s =>
                s.SetProperty(m => m.StartedAtUtc, m => DateTime.UtcNow.AddMinutes(-2)));
        }

        // İstemcinin eklediği puan alanı yok sayılır.
        var submit = await client.PostAsJsonAsync(submitUrl, new { answers, score = 999999 });
        var result = await submit.Content.ReadFromJsonAsync<JsonElement>();
        Assert.Equal(HttpStatusCode.OK, submit.StatusCode);
        Assert.InRange(result.GetProperty("matchScore").GetInt32(), 0, 1820);
        Assert.Equal("match_already_submitted", await ErrorCodeAsync(
            await client.PostAsJsonAsync(submitUrl, new { answers }), HttpStatusCode.Conflict));

        var weekly = await client.GetFromJsonAsync<JsonElement>("/api/leaderboard/weekly?page=1&pageSize=10");
        Assert.Equal(1, weekly.GetProperty("me").GetProperty("rank").GetInt32());
        Assert.Equal(HttpStatusCode.BadRequest, (await client.GetAsync("/api/leaderboard/weekly?pageSize=5000")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await client.GetAsync("/api/leaderboard/champions")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await client.GetAsync("/openapi/v1.json")).StatusCode);
    }

    [Fact]
    public async Task Swagger_is_open_and_marks_only_protected_endpoints()
    {
        var client = _factory.CreateClient();
        Assert.Equal(HttpStatusCode.OK, (await client.GetAsync("/swagger/index.html")).StatusCode);

        var paths = (await client.GetFromJsonAsync<JsonElement>("/openapi/v1.json")).GetProperty("paths");
        var start = paths.GetProperty("/api/matches/start").GetProperty("post");
        Assert.True(start.GetProperty("security")[0].TryGetProperty("Bearer", out _));
        Assert.False(paths.GetProperty("/api/auth/login").GetProperty("post").TryGetProperty("security", out _));
    }

    [Fact]
    public async Task Refresh_rotates_and_reuse_revokes_the_whole_chain()
    {
        var client = _factory.CreateClient();
        var first = await RegisterAsync(client);
        var second = await (await client.PostAsJsonAsync("/api/auth/refresh", new { first.RefreshToken }))
            .EnsureSuccessStatusCode().Content.ReadFromJsonAsync<AuthResponse>(Json);

        Assert.Equal("invalid_refresh_token", await ErrorCodeAsync(
            await client.PostAsJsonAsync("/api/auth/refresh", new { first.RefreshToken }), HttpStatusCode.Unauthorized));
        Assert.Equal("invalid_refresh_token", await ErrorCodeAsync(
            await client.PostAsJsonAsync("/api/auth/refresh", new { second!.RefreshToken }), HttpStatusCode.Unauthorized));
    }

    [Fact]
    public async Task Logout_revokes_refresh_token_and_bad_logins_fail()
    {
        var client = _factory.CreateClient();
        var auth = await RegisterAsync(client);
        Assert.Equal("email_taken", await ErrorCodeAsync(await client.PostAsJsonAsync("/api/auth/register",
            new { email = "ADA@example.test", displayName = "Ada2", password = "Parola123", professionId = _test.DefaultProfessionId }), HttpStatusCode.Conflict));
        Assert.Equal("invalid_credentials", await ErrorCodeAsync(await client.PostAsJsonAsync("/api/auth/login",
            new { email = "ada@example.test", password = "yanlis" }), HttpStatusCode.Unauthorized));
        (await client.PostAsJsonAsync("/api/auth/login",
            new { email = "ada@example.test", password = "Parola123" })).EnsureSuccessStatusCode();

        Assert.Equal(HttpStatusCode.NoContent,
            (await client.PostAsJsonAsync("/api/auth/logout", new { auth.RefreshToken })).StatusCode);
        await ErrorCodeAsync(await client.PostAsJsonAsync("/api/auth/refresh", new { auth.RefreshToken }),
            HttpStatusCode.Unauthorized);
    }

    [Fact]
    public async Task Auth_endpoints_are_rate_limited()
    {
        var client = _factory.CreateClient();
        var last = HttpStatusCode.OK;
        for (var i = 0; i < 9; i++)
        {
            last = (await client.PostAsJsonAsync("/api/auth/login", new { email = "yok@example.test", password = "x" })).StatusCode;
        }

        Assert.Equal(HttpStatusCode.TooManyRequests, last);
    }

    private async Task<AuthResponse> RegisterAsync(HttpClient client)
    {
        var response = await client.PostAsJsonAsync("/api/auth/register",
            new { email = "ada@example.test", displayName = "Ada", password = "Parola123", professionId = _test.DefaultProfessionId });
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return (await response.Content.ReadFromJsonAsync<AuthResponse>(Json))!;
    }

    private static async Task<string?> ErrorCodeAsync(HttpResponseMessage response, HttpStatusCode expected)
    {
        var body = await response.Content.ReadAsStringAsync();
        Assert.True(expected == response.StatusCode, $"{response.StatusCode}: {body}");
        return JsonDocument.Parse(body).RootElement.GetProperty("code").GetString();
    }
}
