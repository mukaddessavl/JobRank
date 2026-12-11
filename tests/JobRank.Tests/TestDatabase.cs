using JobRank.Application.Common;
using JobRank.Application.Leaderboards;
using JobRank.Application.Matches;
using JobRank.Application.Professions;
using JobRank.Domain.Entities;
using JobRank.Infrastructure.Persistence;
using Microsoft.Data.Sqlite;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using Microsoft.Extensions.Time.Testing;

namespace JobRank.Tests;

/// <summary>Gerçek ilişkisel kısıtlarla çalışan, test başına ayrı SQLite dosyası.</summary>
public sealed class TestDatabase : IDisposable
{
    private readonly string _path = Path.Combine(Path.GetTempPath(), $"jobrank-{Guid.NewGuid():N}.db");

    public TestDatabase()
    {
        using var db = CreateContext();
        db.Database.EnsureCreated();
        DefaultProfessionId = AddProfession(db, "Yazılım Geliştirici");
    }

    /// <summary>50 hazır soruyla oynanabilir meslek.</summary>
    public int DefaultProfessionId { get; }

    public int AddProfession(string name)
    {
        using var db = CreateContext();
        return AddProfession(db, name);
    }

    private static int AddProfession(AppDbContext db, string name)
    {
        var profession = new Profession { Name = name, LeaderTitle = $"Haftanın Birincisi: {name}" };
        db.Professions.Add(profession);
        db.Questions.AddRange(TestQuestions.Load(profession));
        db.SaveChanges();
        return profession.Id;
    }

    public string ConnectionString => $"Data Source={_path}";

    /// <summary>11 Aralık 2026 Cuma, İstanbul 15:00. Haftanın başlangıcı 7 Aralık.</summary>
    public FakeTimeProvider Time { get; } = new(new DateTimeOffset(2026, 12, 11, 12, 0, 0, TimeSpan.Zero));

    public GameOptions Options { get; } = new();

    public AppDbContext CreateContext() => new((DbContextOptions<AppDbContext>)new DbContextOptionsBuilder<AppDbContext>()
        .UseSqlite(ConnectionString)
        .Options);

    public GameCalendar Calendar => new(Time, Microsoft.Extensions.Options.Options.Create(Options));

    public MatchService CreateMatchService(AppDbContext db)
    {
        var options = Microsoft.Extensions.Options.Options.Create(Options);
        return new MatchService(db, new QuestionSelector(db, options), new ScoreCalculator(),
            CreateLeaderboard(db), new ProfessionService(db), Calendar, options);
    }

    public LeaderboardService CreateLeaderboard(AppDbContext db) => new(db, new ProfessionService(db), Calendar);

    public WeeklyChampionArchiver CreateArchiver(AppDbContext db) => new(
        db, Calendar, Microsoft.Extensions.Options.Options.Create(Options),
        NullLogger<WeeklyChampionArchiver>.Instance);

    public async Task<Guid> AddUserAsync(string name = "Test", int? professionId = null)
    {
        await using var db = CreateContext();
        var id = Guid.CreateVersion7();
        db.Users.Add(new User { Id = id, UserName = $"{id}@x.test", NormalizedUserName = id.ToString(), DisplayName = name, ProfessionId = professionId ?? DefaultProfessionId });
        await db.SaveChangesAsync();
        return id;
    }

    public async Task<StartMatchResponse> StartAsync(Guid userId)
    {
        await using var db = CreateContext();
        return await CreateMatchService(db).StartAsync(userId, default);
    }

    public async Task<SubmitMatchResponse> SubmitAsync(Guid userId, Guid matchId, SubmitMatchRequest request)
    {
        await using var db = CreateContext();
        return await CreateMatchService(db).SubmitAsync(userId, matchId, request, default);
    }

    /// <summary>İlk <paramref name="correct"/> soruyu doğru, kalanları yanlış cevaplar.</summary>
    public async Task<SubmitMatchRequest> AnswersAsync(StartMatchResponse match, int correct = 10, int seconds = 5)
    {
        await using var db = CreateContext();
        var ids = match.Questions.Select(q => q.QuestionId).ToList();
        var key = await db.Questions.Where(q => ids.Contains(q.Id)).ToDictionaryAsync(q => q.Id, q => q.CorrectOption);
        return new SubmitMatchRequest(match.Questions
            .Select((q, i) => new AnswerRequest(
                q.QuestionId, i < correct ? key[q.QuestionId] : (key[q.QuestionId] + 1) % 4, seconds))
            .ToList());
    }

    public async Task<SubmitMatchResponse> PlayAsync(Guid userId, int correct = 10)
    {
        var match = await StartAsync(userId);
        Time.Advance(TimeSpan.FromSeconds(60));
        return await SubmitAsync(userId, match.MatchId, await AnswersAsync(match, correct));
    }

    public void Dispose()
    {
        SqliteConnection.ClearAllPools();
        File.Delete(_path);
    }
}
