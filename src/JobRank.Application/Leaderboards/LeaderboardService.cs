using JobRank.Application.Common;
using JobRank.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace JobRank.Application.Leaderboards;

public interface ILeaderboardService
{
    /// <summary>Maç puanını haftalık toplama ekler. Çağıranın transaction'ı içinde çalışır.</summary>
    Task AddMatchScoreAsync(Guid userId, DateOnly week, int score, DateTime now, CancellationToken ct);

    Task<StandingDto> GetStandingAsync(Guid userId, DateOnly week, CancellationToken ct);
    Task<LeaderboardEntryDto?> GetLeaderAsync(DateOnly week, CancellationToken ct);
    Task<WeeklyLeaderboardResponse> GetWeeklyAsync(Guid userId, PageQuery page, CancellationToken ct);
    Task<PagedResult<ChampionDto>> GetChampionsAsync(PageQuery page, CancellationToken ct);
}

public sealed class LeaderboardService(IAppDbContext db, GameCalendar calendar) : ILeaderboardService
{
    public async Task AddMatchScoreAsync(Guid userId, DateOnly week, int score, DateTime now, CancellationToken ct)
    {
        // Toplama veritabanında yapılır; oku-değiştir-yaz kaynaklı kayıp güncelleme olmaz.
        var updated = await db.WeeklyLeaderboards
            .Where(l => l.UserId == userId && l.WeekStartDate == week)
            .ExecuteUpdateAsync(s => s
                .SetProperty(l => l.ScoreReachedAtUtc, l => score > 0 ? now : l.ScoreReachedAtUtc)
                .SetProperty(l => l.WeeklyScore, l => l.WeeklyScore + score)
                .SetProperty(l => l.MatchesPlayed, l => l.MatchesPlayed + 1), ct);

        if (updated > 0)
        {
            return;
        }

        db.WeeklyLeaderboards.Add(new WeeklyLeaderboard
        {
            UserId = userId,
            WeekStartDate = week,
            WeeklyScore = score,
            MatchesPlayed = 1,
            ScoreReachedAtUtc = now
        });
        await db.SaveChangesAsync(ct);
    }

    public async Task<StandingDto> GetStandingAsync(Guid userId, DateOnly week, CancellationToken ct)
    {
        var mine = await db.WeeklyLeaderboards
            .AsNoTracking()
            .SingleOrDefaultAsync(l => l.UserId == userId && l.WeekStartDate == week, ct);

        if (mine is null)
        {
            return new StandingDto(null, 0, 0);
        }

        // Koşul, Ranked() sıralamasının birebir karşılığıdır.
        var ahead = await db.WeeklyLeaderboards.CountAsync(l =>
            l.WeekStartDate == week &&
            (l.WeeklyScore > mine.WeeklyScore ||
             (l.WeeklyScore == mine.WeeklyScore &&
              (l.ScoreReachedAtUtc < mine.ScoreReachedAtUtc ||
               (l.ScoreReachedAtUtc == mine.ScoreReachedAtUtc && l.Id < mine.Id)))), ct);

        return new StandingDto(ahead + 1, mine.WeeklyScore, mine.MatchesPlayed);
    }

    public async Task<LeaderboardEntryDto?> GetLeaderAsync(DateOnly week, CancellationToken ct) =>
        await Ranked(week)
            .Where(l => l.WeeklyScore > 0)
            .Select(l => new LeaderboardEntryDto(1, l.UserId, l.User.DisplayName, l.WeeklyScore, l.MatchesPlayed))
            .FirstOrDefaultAsync(ct);

    public async Task<WeeklyLeaderboardResponse> GetWeeklyAsync(Guid userId, PageQuery page, CancellationToken ct)
    {
        var week = calendar.CurrentWeekStart;
        var total = await db.WeeklyLeaderboards.CountAsync(l => l.WeekStartDate == week, ct);

        var rows = await Ranked(week)
            .Skip(page.Skip)
            .Take(page.PageSize)
            .Select(l => new { l.UserId, l.User.DisplayName, l.WeeklyScore, l.MatchesPlayed })
            .ToListAsync(ct);

        var entries = rows
            .Select((r, i) => new LeaderboardEntryDto(
                page.Skip + i + 1, r.UserId, r.DisplayName, r.WeeklyScore, r.MatchesPlayed))
            .ToList();

        return new WeeklyLeaderboardResponse(
            week,
            new PagedResult<LeaderboardEntryDto>(entries, page.Page, page.PageSize, total),
            await GetStandingAsync(userId, week, ct));
    }

    public async Task<PagedResult<ChampionDto>> GetChampionsAsync(PageQuery page, CancellationToken ct)
    {
        var total = await db.WeeklyChampions.CountAsync(ct);
        var items = await db.WeeklyChampions
            .OrderByDescending(c => c.WeekStartDate)
            .Skip(page.Skip)
            .Take(page.PageSize)
            .Select(c => new ChampionDto(
                c.WeekStartDate, c.UserId, c.User.DisplayName, c.WeeklyScore, c.MatchesPlayed))
            .ToListAsync(ct);

        return new PagedResult<ChampionDto>(items, page.Page, page.PageSize, total);
    }

    private IQueryable<WeeklyLeaderboard> Ranked(DateOnly week) =>
        db.WeeklyLeaderboards.Where(l => l.WeekStartDate == week).InRankOrder();
}

internal static class LeaderboardOrdering
{
    /// <summary>Yüksek puan, eşitlikte puana önce ulaşan. Id yalnızca aynı ana denk gelen kayıtları ayırır.</summary>
    public static IQueryable<WeeklyLeaderboard> InRankOrder(this IQueryable<WeeklyLeaderboard> source) =>
        source
            .OrderByDescending(l => l.WeeklyScore)
            .ThenBy(l => l.ScoreReachedAtUtc)
            .ThenBy(l => l.Id);
}
