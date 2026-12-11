using JobRank.Application.Common;
using JobRank.Application.Leaderboards;

namespace JobRank.Application.Home;

/// <param name="EngineerOfTheWeek">Bu haftanın güncel lideri. Haftanın ilk puanı gelene kadar null.</param>
public sealed record ShowcaseResponse(DateOnly WeekStartDate, LeaderboardEntryDto? EngineerOfTheWeek, StandingDto Me);

public interface IHomeService
{
    Task<ShowcaseResponse> GetShowcaseAsync(Guid userId, CancellationToken ct);
}

public sealed class HomeService(ILeaderboardService leaderboard, GameCalendar calendar) : IHomeService
{
    public async Task<ShowcaseResponse> GetShowcaseAsync(Guid userId, CancellationToken ct)
    {
        var week = calendar.CurrentWeekStart;
        return new ShowcaseResponse(
            week,
            await leaderboard.GetLeaderAsync(week, ct),
            await leaderboard.GetStandingAsync(userId, week, ct));
    }
}
