using JobRank.Application.Common;
using JobRank.Application.Leaderboards;
using JobRank.Application.Professions;
using Microsoft.EntityFrameworkCore;

namespace JobRank.Application.Home;

/// <param name="LeaderTitle">Mesleğin vitrin başlığı, ör. "Haftanın Yazılım Mühendisi".</param>
/// <param name="Leader">Kullanıcının mesleğinde bu haftanın lideri. İlk puan gelene kadar null.</param>
public sealed record ShowcaseResponse(
    DateOnly WeekStartDate, string LeaderTitle, LeaderboardEntryDto? Leader, StandingDto Me);

public interface IHomeService
{
    Task<ShowcaseResponse> GetShowcaseAsync(Guid userId, CancellationToken ct);
}

public sealed class HomeService(
    IAppDbContext db,
    IProfessionService professions,
    ILeaderboardService leaderboard,
    GameCalendar calendar) : IHomeService
{
    public async Task<ShowcaseResponse> GetShowcaseAsync(Guid userId, CancellationToken ct)
    {
        var week = calendar.CurrentWeekStart;
        var professionId = await professions.RequireProfessionIdAsync(userId, ct);
        var title = await db.Professions
            .Where(p => p.Id == professionId)
            .Select(p => p.LeaderTitle)
            .SingleAsync(ct);

        return new ShowcaseResponse(
            week,
            title,
            await leaderboard.GetLeaderAsync(professionId, week, ct),
            await leaderboard.GetStandingAsync(userId, professionId, week, ct));
    }
}
