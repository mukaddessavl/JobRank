using System.ComponentModel.DataAnnotations;
using JobRank.Application.Common;
using JobRank.Domain.Entities;
using JobRank.Domain.Rules;
using Microsoft.EntityFrameworkCore;

namespace JobRank.Application.Admin;

/// <param name="IsPlayable">Bir maç için her zorlukta yeterli aktif soru var mı.</param>
public sealed record AdminProfessionDto(
    int Id, string Name, string LeaderTitle, bool IsActive, int UserCount, int QuestionCount, bool IsPlayable);

public sealed record SaveProfessionRequest(
    [Required, StringLength(60, MinimumLength = 2)] string Name,
    [Required, StringLength(80, MinimumLength = 3)] string LeaderTitle,
    bool IsActive = true);

public interface IProfessionAdminService
{
    Task<IReadOnlyList<AdminProfessionDto>> GetAllAsync(Guid adminId, CancellationToken ct);
    Task<AdminProfessionDto> CreateAsync(Guid adminId, SaveProfessionRequest request, CancellationToken ct);
    Task<AdminProfessionDto> UpdateAsync(Guid adminId, int id, SaveProfessionRequest request, CancellationToken ct);
    Task SetActiveAsync(Guid adminId, int id, bool isActive, CancellationToken ct);
    Task DeleteAsync(Guid adminId, int id, CancellationToken ct);
}

public sealed class ProfessionAdminService(IAppDbContext db, AdminAccess access) : IProfessionAdminService
{
    public async Task<IReadOnlyList<AdminProfessionDto>> GetAllAsync(Guid adminId, CancellationToken ct)
    {
        await access.RequireSuperAdminAsync(adminId, ct);
        return await QueryAsync(db.Professions, ct);
    }

    public async Task<AdminProfessionDto> CreateAsync(
        Guid adminId, SaveProfessionRequest request, CancellationToken ct)
    {
        await access.RequireSuperAdminAsync(adminId, ct);

        var profession = new Profession { Name = "", LeaderTitle = "" };
        db.Professions.Add(profession);
        await SaveAsync(profession, request, ct);
        return await GetAsync(profession.Id, ct);
    }

    public async Task<AdminProfessionDto> UpdateAsync(
        Guid adminId, int id, SaveProfessionRequest request, CancellationToken ct)
    {
        await access.RequireSuperAdminAsync(adminId, ct);
        await SaveAsync(await FindAsync(id, ct), request, ct);
        return await GetAsync(id, ct);
    }

    public async Task SetActiveAsync(Guid adminId, int id, bool isActive, CancellationToken ct)
    {
        await access.RequireSuperAdminAsync(adminId, ct);
        var updated = await db.Professions
            .Where(p => p.Id == id)
            .ExecuteUpdateAsync(s => s.SetProperty(p => p.IsActive, isActive), ct);
        if (updated == 0)
        {
            throw NotFound();
        }
    }

    public async Task DeleteAsync(Guid adminId, int id, CancellationToken ct)
    {
        await access.RequireSuperAdminAsync(adminId, ct);
        var profession = await FindAsync(id, ct);

        if (await IsInUseAsync(id, ct))
        {
            throw InUse();
        }

        db.Professions.Remove(profession);
        try
        {
            await db.SaveChangesAsync(ct);
        }
        catch (DbUpdateException)
        {
            // Denetimden sonra araya giren kayıt yabancı anahtara takılır.
            db.ChangeTracker.Clear();
            if (await IsInUseAsync(id, ct))
            {
                throw InUse();
            }

            throw;
        }
    }

    private async Task SaveAsync(Profession profession, SaveProfessionRequest request, CancellationToken ct)
    {
        var name = request.Name.Trim();
        if (await NameTakenAsync(name, profession.Id, ct))
        {
            throw NameTaken();
        }

        profession.Name = name;
        profession.LeaderTitle = request.LeaderTitle.Trim();
        profession.IsActive = request.IsActive;

        try
        {
            await db.SaveChangesAsync(ct);
        }
        catch (DbUpdateException)
        {
            db.ChangeTracker.Clear();
            if (await NameTakenAsync(name, profession.Id, ct))
            {
                throw NameTaken();
            }

            throw;
        }
    }

    private Task<bool> NameTakenAsync(string name, int exceptId, CancellationToken ct) =>
        db.Professions.AnyAsync(p => p.Name == name && p.Id != exceptId, ct);

    private async Task<bool> IsInUseAsync(int id, CancellationToken ct) =>
        await db.Users.AnyAsync(u => u.ProfessionId == id, ct)
        || await db.Questions.AnyAsync(q => q.ProfessionId == id, ct);

    private async Task<Profession> FindAsync(int id, CancellationToken ct) =>
        await db.Professions.SingleOrDefaultAsync(p => p.Id == id, ct)
        ?? throw NotFound();

    private async Task<AdminProfessionDto> GetAsync(int id, CancellationToken ct) =>
        (await QueryAsync(db.Professions.Where(p => p.Id == id), ct)).Single();

    private async Task<List<AdminProfessionDto>> QueryAsync(IQueryable<Profession> source, CancellationToken ct)
    {
        var rows = await source
            .AsNoTracking()
            .OrderBy(p => p.Name)
            .Select(p => new { Profession = p, UserCount = db.Users.Count(u => u.ProfessionId == p.Id) })
            .ToListAsync(ct);

        var counts = await db.Questions
            .Where(q => q.IsActive)
            .GroupBy(q => new { q.ProfessionId, q.Difficulty })
            .Select(g => new { g.Key.ProfessionId, g.Key.Difficulty, Count = g.Count() })
            .ToListAsync(ct);

        return rows.Select(row =>
        {
            var own = counts.Where(c => c.ProfessionId == row.Profession.Id)
                .ToDictionary(c => c.Difficulty, c => c.Count);
            return new AdminProfessionDto(
                row.Profession.Id, row.Profession.Name, row.Profession.LeaderTitle, row.Profession.IsActive,
                row.UserCount, own.Values.Sum(),
                MatchRules.Distribution.All(d => own.GetValueOrDefault(d.Difficulty) >= d.Count));
        }).ToList();
    }

    private static AppException NotFound() =>
        new(ErrorKind.NotFound, "profession_not_found", "Meslek bulunamadı.");

    private static AppException NameTaken() =>
        new(ErrorKind.Conflict, "profession_name_taken", "Bu adda bir meslek zaten var.");

    private static AppException InUse() =>
        new(ErrorKind.Conflict, "profession_in_use",
            "Bu mesleğin kullanıcıları veya soruları var, silinemez. Yeni seçimlere kapatmak için pasife al.");
}
