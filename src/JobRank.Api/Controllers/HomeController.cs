using JobRank.Api.Setup;
using JobRank.Application.Home;
using Microsoft.AspNetCore.Mvc;

namespace JobRank.Api.Controllers;

[ApiController]
[Route("api/home")]
public sealed class HomeController(IHomeService home) : ControllerBase
{
    [HttpGet("showcase")]
    public Task<ShowcaseResponse> GetShowcase(CancellationToken ct) =>
        home.GetShowcaseAsync(User.GetUserId(), ct);
}
