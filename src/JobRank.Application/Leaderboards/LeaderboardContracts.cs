using JobRank.Application.Common;

namespace JobRank.Application.Leaderboards;

public sealed record LeaderboardEntryDto(
    int Rank, Guid UserId, string DisplayName, int WeeklyScore, int MatchesPlayed);

/// <param name="Rank">Kullanıcı bu hafta hiç maç tamamlamadıysa null.</param>
public sealed record StandingDto(int? Rank, int WeeklyScore, int MatchesPlayed);

public sealed record WeeklyLeaderboardResponse(
    DateOnly WeekStartDate, PagedResult<LeaderboardEntryDto> Leaderboard, StandingDto Me);

public sealed record ChampionDto(
    DateOnly WeekStartDate, Guid UserId, string DisplayName, int WeeklyScore, int MatchesPlayed);
