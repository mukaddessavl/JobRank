using JobRank.Api.Setup;
using JobRank.Application.Admin;
using JobRank.Application.Common;
using Microsoft.AspNetCore.Mvc;

namespace JobRank.Api.Controllers;

/// <summary>Yetki denetimi servislerde, her istekte veritabanından yapılır (bkz. AdminAccess).</summary>
[ApiController]
[Route("api/admin")]
public sealed class AdminController(
    IProfessionAdminService professions,
    IQuestionAdminService questions,
    IUserAdminService users) : ControllerBase
{
    private Guid AdminId => User.GetUserId();

    [HttpGet("professions")]
    public Task<IReadOnlyList<AdminProfessionDto>> GetProfessions(CancellationToken ct) =>
        professions.GetAllAsync(AdminId, ct);

    [HttpPost("professions")]
    public Task<AdminProfessionDto> CreateProfession(SaveProfessionRequest request, CancellationToken ct) =>
        professions.CreateAsync(AdminId, request, ct);

    [HttpPut("professions/{id:int}")]
    public Task<AdminProfessionDto> UpdateProfession(int id, SaveProfessionRequest request, CancellationToken ct) =>
        professions.UpdateAsync(AdminId, id, request, ct);

    [HttpPatch("professions/{id:int}")]
    public async Task<IActionResult> SetProfessionActive(int id, SetActiveRequest request, CancellationToken ct)
    {
        await professions.SetActiveAsync(AdminId, id, request.IsActive!.Value, ct);
        return NoContent();
    }

    [HttpDelete("professions/{id:int}")]
    public async Task<IActionResult> DeleteProfession(int id, CancellationToken ct)
    {
        await professions.DeleteAsync(AdminId, id, ct);
        return NoContent();
    }

    [HttpGet("questions/overview")]
    public Task<QuestionOverviewDto> GetQuestionOverview(CancellationToken ct) =>
        questions.GetOverviewAsync(AdminId, ct);

    [HttpGet("questions")]
    public Task<PagedResult<AdminQuestionDto>> GetQuestions([FromQuery] QuestionQuery query, CancellationToken ct) =>
        questions.GetPageAsync(AdminId, query, ct);

    [HttpPost("questions")]
    public Task<AdminQuestionDto> CreateQuestion(SaveQuestionRequest request, CancellationToken ct) =>
        questions.CreateAsync(AdminId, request, ct);

    [HttpPut("questions/{id:int}")]
    public Task<AdminQuestionDto> UpdateQuestion(int id, SaveQuestionRequest request, CancellationToken ct) =>
        questions.UpdateAsync(AdminId, id, request, ct);

    [HttpPatch("questions/{id:int}")]
    public async Task<IActionResult> SetQuestionActive(int id, SetActiveRequest request, CancellationToken ct)
    {
        await questions.SetActiveAsync(AdminId, id, request.IsActive!.Value, ct);
        return NoContent();
    }

    [HttpDelete("questions/{id:int}")]
    public async Task<IActionResult> DeleteQuestion(int id, CancellationToken ct)
    {
        await questions.DeleteAsync(AdminId, id, ct);
        return NoContent();
    }

    [HttpGet("users")]
    public Task<PagedResult<AdminUserDto>> GetUsers([FromQuery] UserQuery query, CancellationToken ct) =>
        users.GetPageAsync(AdminId, query, ct);

    [HttpPut("users/{id:guid}/admin")]
    public async Task<IActionResult> SetAdmin(Guid id, SetAdminRequest request, CancellationToken ct)
    {
        await users.SetAdminAsync(AdminId, id, request.IsAdmin, ct);
        return NoContent();
    }
}
