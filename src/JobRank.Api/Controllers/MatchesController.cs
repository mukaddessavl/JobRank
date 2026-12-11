using JobRank.Api.Setup;
using JobRank.Application.Matches;
using Microsoft.AspNetCore.Mvc;

namespace JobRank.Api.Controllers;

[ApiController]
[Route("api/matches")]
public sealed class MatchesController(IMatchService matches) : ControllerBase
{
    /// <summary>Yeni maç başlatır; devam eden bir maç varsa onu döndürür.</summary>
    [HttpPost("start")]
    public Task<StartMatchResponse> Start(CancellationToken ct) =>
        matches.StartAsync(User.GetUserId(), ct);

    [HttpPost("{matchId:guid}/submit")]
    public Task<SubmitMatchResponse> Submit(Guid matchId, SubmitMatchRequest request, CancellationToken ct) =>
        matches.SubmitAsync(User.GetUserId(), matchId, request, ct);
}
