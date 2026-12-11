using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using JobRank.Application.Admin;
using JobRank.Domain.Enums;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace JobRank.Tests;

public sealed partial class ApiTests
{
    [Fact]
    public async Task Players_cannot_reach_admin_endpoints()
    {
        var (client, _) = await SignUpAsync("oyuncu@example.test", _test.DefaultProfessionId);
        var id = Guid.NewGuid();
        foreach (var (method, url, body) in new (string, string, object?)[]
        {
            ("GET", "professions", null), ("POST", "professions", NewProfession("X Mesleği")),
            ("PUT", "professions/1", NewProfession("X Mesleği")), ("DELETE", "professions/1", null),
            ("PATCH", "professions/1", new { isActive = false }), ("PATCH", "questions/1", new { isActive = false }),
            ("GET", "questions", null), ("GET", "questions/overview", null), ("POST", "questions", NewQuestion()),
            ("PUT", "questions/1", NewQuestion()), ("DELETE", "questions/1", null),
            ("GET", "users", null), ("PUT", $"users/{id}/admin", new { isAdmin = true })
        })
        {
            var request = new HttpRequestMessage(new HttpMethod(method), $"/api/admin/{url}")
            {
                Content = body is null ? null : JsonContent.Create(body)
            };
            Assert.Equal("forbidden", await ErrorCodeAsync(await client.SendAsync(request), HttpStatusCode.Forbidden));
        }
    }

    [Fact]
    public async Task Super_admin_manages_professions()
    {
        var (root, _) = await SignUpAsync("root@example.test", _test.DefaultProfessionId);
        await PromoteAsync("ROOT@example.test ");

        var created = await root.PostAsJsonAsync("/api/admin/professions", NewProfession(" Tasarımcı "));
        var id = (await created.EnsureSuccessStatusCode().Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetInt32();
        Assert.Equal("profession_name_taken", await ErrorCodeAsync(
            await root.PostAsJsonAsync("/api/admin/professions", NewProfession("Tasarımcı")), HttpStatusCode.Conflict));

        var list = await root.GetFromJsonAsync<JsonElement>("/api/admin/professions");
        Assert.Equal([("Tasarımcı", false, 0), ("Yazılım Geliştirici", true, 50)], list.EnumerateArray()
            .Select(p => (p.GetProperty("name").GetString(), p.GetProperty("isPlayable").GetBoolean(), p.GetProperty("questionCount").GetInt32())));

        // Pasif meslek kayıt listesinden düşer ve seçilemez.
        (await root.PutAsJsonAsync($"/api/admin/professions/{id}", NewProfession("Tasarımcı", isActive: false))).EnsureSuccessStatusCode();
        Assert.Equal(1, (await _factory.CreateClient().GetFromJsonAsync<JsonElement>("/api/professions")).GetArrayLength());
        Assert.Equal("profession_unavailable", await ErrorCodeAsync(
            await RegisterRawAsync("a@example.test", id), HttpStatusCode.BadRequest));
        Assert.Equal("profession_required", await ErrorCodeAsync(
            await RegisterRawAsync("a@example.test", null), HttpStatusCode.BadRequest));

        Assert.Equal("profession_in_use", await ErrorCodeAsync(
            await root.DeleteAsync($"/api/admin/professions/{_test.DefaultProfessionId}"), HttpStatusCode.Conflict));
        Assert.Equal(HttpStatusCode.NoContent, (await root.DeleteAsync($"/api/admin/professions/{id}")).StatusCode);
        Assert.Equal("profession_not_found", await ErrorCodeAsync(
            await root.DeleteAsync($"/api/admin/professions/{id}"), HttpStatusCode.NotFound));
    }

    [Fact]
    public async Task Admin_manages_only_own_professions_questions_and_loses_access_immediately()
    {
        var other = _test.AddProfession("Tasarımcı");
        var (root, rootId) = await SignUpAsync("root@example.test", _test.DefaultProfessionId);
        await PromoteAsync("root@example.test");
        var (admin, adminId) = await SignUpAsync("admin@example.test", other);
        (await root.PutAsJsonAsync($"/api/admin/users/{adminId}/admin", new { isAdmin = true })).EnsureSuccessStatusCode();

        int foreignId;
        await using (var db = _test.CreateContext())
        {
            foreignId = (await db.Questions.FirstAsync(q => q.ProfessionId == _test.DefaultProfessionId)).Id;
        }

        Assert.Equal("question_not_found", await ErrorCodeAsync(
            await admin.PutAsJsonAsync($"/api/admin/questions/{foreignId}", NewQuestion()), HttpStatusCode.NotFound));
        Assert.Equal("question_not_found", await ErrorCodeAsync(
            await admin.DeleteAsync($"/api/admin/questions/{foreignId}"), HttpStatusCode.NotFound));
        Assert.Equal("forbidden", await ErrorCodeAsync(
            await admin.GetAsync("/api/admin/professions"), HttpStatusCode.Forbidden));
        Assert.Equal("forbidden", await ErrorCodeAsync(
            await admin.GetAsync("/api/admin/users"), HttpStatusCode.Forbidden));

        // İstemcinin gönderdiği meslek yok sayılır; soru adminin mesleğine eklenir.
        var created = await (await admin.PostAsJsonAsync("/api/admin/questions", new
        {
            professionId = _test.DefaultProfessionId, topic = " Renk ", difficulty = "Hard", text = "Ana renk hangisidir?",
            options = new[] { "Mavi", "Yeşil", "Mor", "Turuncu" }, correctOption = 0, explanation = "Mavi ana renktir."
        })).EnsureSuccessStatusCode().Content.ReadFromJsonAsync<JsonElement>();
        var id = created.GetProperty("id").GetInt32();
        await using (var db = _test.CreateContext())
        {
            var saved = await db.Questions.SingleAsync(q => q.Id == id);
            Assert.Equal((other, "Renk"), (saved.ProfessionId, saved.Topic));
        }

        var found = await admin.GetFromJsonAsync<JsonElement>("/api/admin/questions?search=Ana%20renk&difficulty=Hard");
        Assert.Equal(id, found.GetProperty("items").EnumerateArray().Single().GetProperty("id").GetInt32());
        Assert.Contains("Renk", (await admin.GetFromJsonAsync<JsonElement>("/api/admin/questions/overview"))
            .GetProperty("topics").EnumerateArray().Select(t => t.GetString()));

        Assert.Equal("invalid_options", await ErrorCodeAsync(await admin.PutAsJsonAsync(
            $"/api/admin/questions/{id}", NewQuestion("Aynı", "Aynı ", "C", "D")), HttpStatusCode.BadRequest));
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync(
            $"/api/admin/questions/{id}", NewQuestion("A", "B", "C"))).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.DeleteAsync($"/api/admin/questions/{id}")).StatusCode);

        // Maçta sorulmuş soru silinemez.
        var match = await _test.StartAsync(adminId);
        Assert.Equal("question_in_use", await ErrorCodeAsync(
            await admin.DeleteAsync($"/api/admin/questions/{match.Questions[0].QuestionId}"), HttpStatusCode.Conflict));

        Assert.Equal("super_admin_protected", await ErrorCodeAsync(
            await root.PutAsJsonAsync($"/api/admin/users/{rootId}/admin", new { isAdmin = false }), HttpStatusCode.Conflict));

        // Yetki alınınca eldeki token hemen geçersizleşir.
        (await root.PutAsJsonAsync($"/api/admin/users/{adminId}/admin", new { isAdmin = false })).EnsureSuccessStatusCode();
        Assert.Equal("forbidden", await ErrorCodeAsync(
            await admin.GetAsync("/api/admin/questions"), HttpStatusCode.Forbidden));
    }

    [Fact]
    public async Task Patch_changes_only_the_active_flag()
    {
        var (admin, _) = await SignUpAsync("root@example.test", _test.DefaultProfessionId);
        await PromoteAsync("root@example.test");
        var other = _test.AddProfession("Tasarımcı");

        int ownId, foreignId;
        await using (var db = _test.CreateContext())
        {
            var question = await db.Questions.FirstAsync(q => q.ProfessionId == _test.DefaultProfessionId);
            ownId = question.Id;
            foreignId = (await db.Questions.FirstAsync(q => q.ProfessionId == _test.DefaultProfessionId && q.Id != ownId)).Id;
            await db.Questions.Where(q => q.Id == foreignId)
                .ExecuteUpdateAsync(s => s.SetProperty(q => q.ProfessionId, other));
        }

        async Task<JsonElement> QuestionAsync() =>
            (await admin.GetFromJsonAsync<JsonElement>("/api/admin/questions?pageSize=50"))
            .GetProperty("items").EnumerateArray().Single(q => q.GetProperty("id").GetInt32() == ownId);

        var before = await QuestionAsync();
        foreach (var isActive in new[] { false, true })
        {
            Assert.Equal(HttpStatusCode.NoContent, (await admin.PatchAsJsonAsync(
                $"/api/admin/questions/{ownId}", new { isActive })).StatusCode);
            Assert.Equal(isActive, (await QuestionAsync()).GetProperty("isActive").GetBoolean());
        }

        Assert.Equal(before.GetRawText(), (await QuestionAsync()).GetRawText());

        // Alan gönderilmezse kayıt sessizce pasife alınmaz.
        Assert.Equal(HttpStatusCode.BadRequest,
            (await admin.PatchAsJsonAsync($"/api/admin/questions/{ownId}", new { })).StatusCode);
        Assert.Equal("question_not_found", await ErrorCodeAsync(await admin.PatchAsJsonAsync(
            $"/api/admin/questions/{foreignId}", new { isActive = false }), HttpStatusCode.NotFound));

        Assert.Equal(HttpStatusCode.NoContent, (await admin.PatchAsJsonAsync(
            $"/api/admin/professions/{other}", new { isActive = false })).StatusCode);
        Assert.Equal(1, (await _factory.CreateClient().GetFromJsonAsync<JsonElement>("/api/professions")).GetArrayLength());
        Assert.Equal("profession_not_found", await ErrorCodeAsync(await admin.PatchAsJsonAsync(
            "/api/admin/professions/999999", new { isActive = false }), HttpStatusCode.NotFound));
    }

    [Fact]
    public async Task First_account_can_register_without_professions_and_choose_once_later()
    {
        await using (var db = _test.CreateContext())
        {
            await db.Professions.ExecuteUpdateAsync(s => s.SetProperty(p => p.IsActive, false));
        }

        var (client, _) = await SignUpAsync("ilk@example.test", null);
        Assert.Equal("profession_required", await ErrorCodeAsync(
            await client.PostAsync("/api/matches/start", null), HttpStatusCode.Conflict));
        Assert.Equal("profession_required", await ErrorCodeAsync(
            await client.GetAsync("/api/home/showcase"), HttpStatusCode.Conflict));

        await using (var db = _test.CreateContext())
        {
            await db.Professions.ExecuteUpdateAsync(s => s.SetProperty(p => p.IsActive, true));
        }

        var body = new { professionId = _test.DefaultProfessionId };
        var me = await (await client.PutAsJsonAsync("/api/me/profession", body))
            .EnsureSuccessStatusCode().Content.ReadFromJsonAsync<JsonElement>();
        Assert.Equal("Yazılım Geliştirici", me.GetProperty("profession").GetProperty("name").GetString());
        Assert.Equal("profession_already_set", await ErrorCodeAsync(
            await client.PutAsJsonAsync("/api/me/profession", body), HttpStatusCode.Conflict));
        (await client.PostAsync("/api/matches/start", null)).EnsureSuccessStatusCode();
    }

    private Task<HttpResponseMessage> RegisterRawAsync(string email, int? professionId) =>
        _factory.CreateClient().PostAsJsonAsync("/api/auth/register",
            new { email, displayName = "Kişi", password = "Parola123", professionId });

    private async Task<(HttpClient Client, Guid UserId)> SignUpAsync(string email, int? professionId)
    {
        var response = await RegisterRawAsync(email, professionId);
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        var auth = await response.Content.ReadFromJsonAsync<JsonElement>();
        Assert.Equal("Player", auth.GetProperty("role").GetString());
        var client = _factory.CreateClient();
        client.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue("Bearer", auth.GetProperty("accessToken").GetString());
        return (client, auth.GetProperty("userId").GetGuid());
    }

    private async Task PromoteAsync(string email)
    {
        await using var scope = _factory.Services.CreateAsyncScope();
        Assert.True(await scope.ServiceProvider.GetRequiredService<IUserAdminService>().PromoteToSuperAdminAsync(email, default));
    }

    private static object NewProfession(string name, bool isActive = true) =>
        new { name, leaderTitle = "Haftanın Tasarımcısı", isActive };

    private static object NewQuestion(params string[] options) => new
    {
        topic = "Konu", difficulty = nameof(Difficulty.Easy), text = "Örnek soru metni?",
        options = options.Length == 0 ? ["A", "B", "C", "D"] : options, correctOption = 1, explanation = "Açıklama"
    };
}
