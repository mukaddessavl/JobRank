using JobRank.Application.Common;
using JobRank.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace JobRank.Application.Leaderboards;

public interface IWeeklyChampionArchiver
{
    /// <summary>
    /// Kapanmış ama şampiyonu kaydedilmemiş tüm haftaları arşivler. İstenildiği kadar çağrılabilir;
    /// uygulama haftalarca kapalı kalsa bile eksikleri tamamlar. Yeni kayıt sayısını döndürür.
    /// </summary>
    Task<int> ArchiveCompletedWeeksAsync(CancellationToken ct);
}

public sealed class WeeklyChampionArchiver(
    IAppDbContext db,
    GameCalendar calendar,
    IOptions<GameOptions> options,
    ILogger<WeeklyChampionArchiver> logger) : IWeeklyChampionArchiver
{
    public async Task<int> ArchiveCompletedWeeksAsync(CancellationToken ct)
    {
        // Gecikme payı sayesinde gece yarısından hemen önce gönderilen maçlar da hesaba katılır.
        var openWeek = calendar.WeekStartOf(calendar.UtcNow.AddMinutes(-options.Value.ArchiveDelayMinutes));

        var pendingWeeks = await db.WeeklyLeaderboards
            .Where(l => l.WeekStartDate < openWeek
                        && l.WeeklyScore > 0
                        && !db.WeeklyChampions.Any(c => c.WeekStartDate == l.WeekStartDate))
            .Select(l => l.WeekStartDate)
            .Distinct()
            .OrderBy(week => week)
            .ToListAsync(ct);

        var archived = 0;
        foreach (var week in pendingWeeks)
        {
            if (await ArchiveWeekAsync(week, ct))
            {
                archived++;
            }
        }

        return archived;
    }

    private async Task<bool> ArchiveWeekAsync(DateOnly week, CancellationToken ct)
    {
        var winner = await db.WeeklyLeaderboards
            .AsNoTracking()
            .Where(l => l.WeekStartDate == week)
            .InRankOrder()
            .FirstAsync(ct);

        db.WeeklyChampions.Add(new WeeklyChampion
        {
            WeekStartDate = week,
            UserId = winner.UserId,
            WeeklyScore = winner.WeeklyScore,
            MatchesPlayed = winner.MatchesPlayed,
            ArchivedAtUtc = calendar.UtcNow
        });

        try
        {
            await db.SaveChangesAsync(ct);
        }
        catch (DbUpdateException)
        {
            // Başka bir sunucu örneği aynı haftayı bizden önce yazdıysa iş zaten tamamdır.
            db.ChangeTracker.Clear();
            if (await db.WeeklyChampions.AnyAsync(c => c.WeekStartDate == week, ct))
            {
                return false;
            }

            throw;
        }

        logger.LogInformation("{Week} haftasının şampiyonu arşivlendi: {UserId}, {Score} puan",
            week, winner.UserId, winner.WeeklyScore);
        return true;
    }
}
