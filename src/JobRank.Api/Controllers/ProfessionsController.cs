using JobRank.Api.Setup;
using JobRank.Application.Professions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace JobRank.Api.Controllers;

[ApiController]
public sealed class ProfessionsController(IProfessionService professions) : ControllerBase
{
    /// <summary>Kayıt ekranındaki meslek listesi; giriş gerektirmez.</summary>
    [AllowAnonymous]
    [HttpGet("api/professions")]
    public Task<IReadOnlyList<ProfessionDto>> GetActive(CancellationToken ct) => professions.GetActiveAsync(ct);

    [HttpGet("api/me")]
    public Task<MeDto> GetMe(CancellationToken ct) => professions.GetMeAsync(User.GetUserId(), ct);

    /// <summary>Mesleği olmayan hesap için bir kez kullanılır.</summary>
    [HttpPut("api/me/profession")]
    public Task<MeDto> Choose(ChooseProfessionRequest request, CancellationToken ct) =>
        professions.ChooseAsync(User.GetUserId(), request.ProfessionId, ct);
}
