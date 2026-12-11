using JobRank.Api.Setup;
using JobRank.Application.Common;
using JobRank.Application.Leaderboards;
using Microsoft.AspNetCore.Mvc;

namespace JobRank.Api.Controllers;

[ApiController]
[Route("api/leaderboard")]
public sealed class LeaderboardController(ILeaderboardService leaderboard) : ControllerBase
{
    [HttpGet("weekly")]
    public Task<WeeklyLeaderboardResponse> GetWeekly([FromQuery] PageQuery page, CancellationToken ct) =>
        leaderboard.GetWeeklyAsync(User.GetUserId(), page, ct);

    [HttpGet("champions")]
    public Task<PagedResult<ChampionDto>> GetChampions([FromQuery] PageQuery page, CancellationToken ct) =>
        leaderboard.GetChampionsAsync(User.GetUserId(), page, ct);
}
