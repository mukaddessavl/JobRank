using System.ComponentModel.DataAnnotations;
using JobRank.Application.Common;
using JobRank.Domain.Entities;
using JobRank.Domain.Enums;
using JobRank.Domain.Rules;
using Microsoft.EntityFrameworkCore;

namespace JobRank.Application.Admin;

public sealed record AdminQuestionDto(
    int Id,
    string Topic,
    Difficulty Difficulty,
    string Text,
    IReadOnlyList<string> Options,
    int CorrectOption,
    string Explanation,
    bool IsActive);

public sealed record SaveQuestionRequest(
    [Required, StringLength(60, MinimumLength = 2)] string Topic,
    [EnumDataType(typeof(Difficulty))] Difficulty Difficulty,
    [Required, StringLength(1000, MinimumLength = 5)] string Text,
    [Required, Length(MatchRules.OptionCount, MatchRules.OptionCount)] IReadOnlyList<string> Options,
    [Range(0, MatchRules.OptionCount - 1)] int CorrectOption,
    [Required, StringLength(1000, MinimumLength = 3)] string Explanation,
    bool IsActive = true);

public sealed record DifficultyStock(Difficulty Difficulty, int ActiveCount, int RequiredCount);

/// <param name="Topics">Bu meslekte kullanılmış konular; formda öneri olarak gösterilir.</param>
public sealed record QuestionOverviewDto(
    string ProfessionName, IReadOnlyList<DifficultyStock> Stock, IReadOnlyList<string> Topics);

public sealed class QuestionQuery : PageQuery
{
    [EnumDataType(typeof(Difficulty))]
    public Difficulty? Difficulty { get; set; }

    [StringLength(100)]
    public string? Search { get; set; }
}

/// <summary>Tüm işlemler adminin kendi mesleğiyle sınırlıdır; meslek istemciden alınmaz.</summary>
public interface IQuestionAdminService
{
    Task<QuestionOverviewDto> GetOverviewAsync(Guid adminId, CancellationToken ct);
    Task<PagedResult<AdminQuestionDto>> GetPageAsync(Guid adminId, QuestionQuery query, CancellationToken ct);
    Task<AdminQuestionDto> CreateAsync(Guid adminId, SaveQuestionRequest request, CancellationToken ct);
    Task<AdminQuestionDto> UpdateAsync(Guid adminId, int id, SaveQuestionRequest request, CancellationToken ct);
    Task SetActiveAsync(Guid adminId, int id, bool isActive, CancellationToken ct);
    Task DeleteAsync(Guid adminId, int id, CancellationToken ct);
}

public sealed class QuestionAdminService(IAppDbContext db, AdminAccess access) : IQuestionAdminService
{
    public async Task<QuestionOverviewDto> GetOverviewAsync(Guid adminId, CancellationToken ct)
    {
        var professionId = await access.RequireQuestionAdminAsync(adminId, ct);
        var questions = db.Questions.Where(q => q.ProfessionId == professionId);

        var counts = await questions
            .Where(q => q.IsActive)
            .GroupBy(q => q.Difficulty)
            .Select(g => new { g.Key, Count = g.Count() })
            .ToDictionaryAsync(g => g.Key, g => g.Count, ct);

        return new QuestionOverviewDto(
            await db.Professions.Where(p => p.Id == professionId).Select(p => p.Name).SingleAsync(ct),
            MatchRules.Distribution
                .Select(d => new DifficultyStock(d.Difficulty, counts.GetValueOrDefault(d.Difficulty), d.Count))
                .ToList(),
            await questions.Select(q => q.Topic).Distinct().OrderBy(t => t).ToListAsync(ct));
    }

    public async Task<PagedResult<AdminQuestionDto>> GetPageAsync(
        Guid adminId, QuestionQuery query, CancellationToken ct)
    {
        var professionId = await access.RequireQuestionAdminAsync(adminId, ct);
        var questions = db.Questions.AsNoTracking().Where(q => q.ProfessionId == professionId);

        if (query.Difficulty is { } difficulty)
        {
            questions = questions.Where(q => q.Difficulty == difficulty);
        }

        if (query.Search?.Trim() is { Length: > 0 } search)
        {
            questions = questions.Where(q => q.Text.Contains(search) || q.Topic.Contains(search));
        }

        var total = await questions.CountAsync(ct);
        var items = await questions
            .OrderByDescending(q => q.Id)
            .Skip(query.Skip)
            .Take(query.PageSize)
            .ToListAsync(ct);

        return new PagedResult<AdminQuestionDto>(items.Select(ToDto).ToList(), query.Page, query.PageSize, total);
    }

    public async Task<AdminQuestionDto> CreateAsync(Guid adminId, SaveQuestionRequest request, CancellationToken ct)
    {
        var question = new Question
        {
            ProfessionId = await access.RequireQuestionAdminAsync(adminId, ct),
            Topic = "", Text = "", OptionA = "", OptionB = "", OptionC = "", OptionD = "", Explanation = ""
        };
        Apply(question, request);
        db.Questions.Add(question);
        await db.SaveChangesAsync(ct);
        return ToDto(question);
    }

    public async Task<AdminQuestionDto> UpdateAsync(
        Guid adminId, int id, SaveQuestionRequest request, CancellationToken ct)
    {
        var question = await FindOwnAsync(adminId, id, ct);
        Apply(question, request);
        await db.SaveChangesAsync(ct);
        return ToDto(question);
    }

    public async Task SetActiveAsync(Guid adminId, int id, bool isActive, CancellationToken ct)
    {
        var professionId = await access.RequireQuestionAdminAsync(adminId, ct);
        var updated = await db.Questions
            .Where(q => q.Id == id && q.ProfessionId == professionId)
            .ExecuteUpdateAsync(s => s.SetProperty(q => q.IsActive, isActive), ct);
        if (updated == 0)
        {
            throw NotFound();
        }
    }

    public async Task DeleteAsync(Guid adminId, int id, CancellationToken ct)
    {
        var question = await FindOwnAsync(adminId, id, ct);
        if (await WasPlayedAsync(id, ct))
        {
            throw InUse();
        }

        db.Questions.Remove(question);
        try
        {
            await db.SaveChangesAsync(ct);
        }
        catch (DbUpdateException)
        {
            db.ChangeTracker.Clear();
            if (await WasPlayedAsync(id, ct))
            {
                throw InUse();
            }

            throw;
        }
    }

    /// <summary>Başka mesleğin sorusu "bulunamadı" döner.</summary>
    private async Task<Question> FindOwnAsync(Guid adminId, int id, CancellationToken ct)
    {
        var professionId = await access.RequireQuestionAdminAsync(adminId, ct);
        return await db.Questions.SingleOrDefaultAsync(q => q.Id == id && q.ProfessionId == professionId, ct)
            ?? throw NotFound();
    }

    private Task<bool> WasPlayedAsync(int id, CancellationToken ct) =>
        db.MatchQuestions.AnyAsync(m => m.QuestionId == id, ct);

    private static void Apply(Question question, SaveQuestionRequest request)
    {
        var options = request.Options.Select(o => (o ?? "").Trim()).ToList();
        if (options.Any(o => o.Length is 0 or > 300)
            || options.Distinct(StringComparer.Ordinal).Count() != options.Count)
        {
            throw new AppException(ErrorKind.Validation, "invalid_options",
                "Dört şık da dolu, birbirinden farklı ve en fazla 300 karakter olmalı.");
        }

        question.Topic = request.Topic.Trim();
        question.Difficulty = request.Difficulty;
        question.Text = request.Text.Trim();
        (question.OptionA, question.OptionB, question.OptionC, question.OptionD) =
            (options[0], options[1], options[2], options[3]);
        question.CorrectOption = request.CorrectOption;
        question.Explanation = request.Explanation.Trim();
        question.IsActive = request.IsActive;
    }

    private static AdminQuestionDto ToDto(Question q) => new(
        q.Id, q.Topic, q.Difficulty, q.Text, [q.OptionA, q.OptionB, q.OptionC, q.OptionD],
        q.CorrectOption, q.Explanation, q.IsActive);

    private static AppException NotFound() =>
        new(ErrorKind.NotFound, "question_not_found", "Soru bulunamadı.");

    private static AppException InUse() =>
        new(ErrorKind.Conflict, "question_in_use", "Bu soru maçlarda soruldu, silinemez. Yeni maçlarda çıkmaması için pasife al.");
}
