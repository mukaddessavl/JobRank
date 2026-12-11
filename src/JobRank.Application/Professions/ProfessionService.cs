using System.ComponentModel.DataAnnotations;
using JobRank.Application.Common;
using JobRank.Domain.Enums;
using Microsoft.EntityFrameworkCore;

namespace JobRank.Application.Professions;

public sealed record ProfessionDto(int Id, string Name);

public sealed record MeDto(Guid UserId, string DisplayName, UserRole Role, ProfessionDto? Profession);

public sealed record ChooseProfessionRequest([Range(1, int.MaxValue)] int ProfessionId);

public interface IProfessionService
{
    /// <summary>Kayıtta seçilebilecek meslekler.</summary>
    Task<IReadOnlyList<ProfessionDto>> GetActiveAsync(CancellationToken ct);

    Task<MeDto> GetMeAsync(Guid userId, CancellationToken ct);

    /// <summary>Mesleği olmayan hesaba meslek atar. Seçim bir kez yapılır.</summary>
    Task<MeDto> ChooseAsync(Guid userId, int professionId, CancellationToken ct);

    /// <summary>Kayıtta gelen seçimi doğrular.</summary>
    Task EnsureSelectableAsync(int? professionId, CancellationToken ct);

    Task<int> RequireProfessionIdAsync(Guid userId, CancellationToken ct);
}

public sealed class ProfessionService(IAppDbContext db) : IProfessionService
{
    public async Task<IReadOnlyList<ProfessionDto>> GetActiveAsync(CancellationToken ct) =>
        await db.Professions
            .Where(p => p.IsActive)
            .OrderBy(p => p.Name)
            .Select(p => new ProfessionDto(p.Id, p.Name))
            .ToListAsync(ct);

    public async Task<MeDto> GetMeAsync(Guid userId, CancellationToken ct) =>
        await db.Users
            .Where(u => u.Id == userId)
            .Select(u => new MeDto(u.Id, u.DisplayName, u.Role,
                u.Profession == null ? null : new ProfessionDto(u.Profession.Id, u.Profession.Name)))
            .SingleOrDefaultAsync(ct)
        ?? throw new AppException(ErrorKind.NotFound, "user_not_found", "Hesap bulunamadı.");

    public async Task<MeDto> ChooseAsync(Guid userId, int professionId, CancellationToken ct)
    {
        await EnsureSelectableAsync(professionId, ct);

        // Koşullu güncelleme: eşzamanlı iki istekten yalnızca ilki geçerli olur.
        var updated = await db.Users
            .Where(u => u.Id == userId && u.ProfessionId == null)
            .ExecuteUpdateAsync(s => s.SetProperty(u => u.ProfessionId, professionId), ct);

        return updated == 1
            ? await GetMeAsync(userId, ct)
            : throw new AppException(ErrorKind.Conflict, "profession_already_set", "Mesleğini daha önce seçtin, değiştirilemez.");
    }

    public async Task EnsureSelectableAsync(int? professionId, CancellationToken ct)
    {
        if (professionId is null)
        {
            // İlk süper adminin hesap açabilmesi için: henüz meslek yoksa seçim sonraya kalır.
            if (await db.Professions.AnyAsync(p => p.IsActive, ct))
            {
                throw new AppException(ErrorKind.Validation, "profession_required", "Mesleğini seç.");
            }

            return;
        }

        if (!await db.Professions.AnyAsync(p => p.Id == professionId && p.IsActive, ct))
        {
            throw new AppException(ErrorKind.Validation, "profession_unavailable", "Bu meslek artık seçilemiyor. Listeden başka birini seç.");
        }
    }

    public async Task<int> RequireProfessionIdAsync(Guid userId, CancellationToken ct) =>
        await db.Users.Where(u => u.Id == userId).Select(u => u.ProfessionId).SingleOrDefaultAsync(ct)
        ?? throw new AppException(ErrorKind.Conflict, "profession_required", "Devam etmek için mesleğini seç.");
}
