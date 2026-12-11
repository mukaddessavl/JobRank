using JobRank.Application.Common;
using JobRank.Domain.Enums;
using Microsoft.EntityFrameworkCore;

namespace JobRank.Application.Admin;

/// <summary>
/// Yetki her istekte veritabanından okunur; token'a yazılmaz. Böylece yetkisi alınan admin,
/// token'ının süresi dolmadan da erişimini hemen kaybeder.
/// </summary>
public sealed class AdminAccess(IAppDbContext db)
{
    public async Task RequireSuperAdminAsync(Guid userId, CancellationToken ct)
    {
        if (!await db.Users.AnyAsync(u => u.Id == userId && u.Role == UserRole.SuperAdmin, ct))
        {
            throw Forbidden();
        }
    }

    /// <summary>Adminin yönetebileceği tek mesleği döndürür.</summary>
    public async Task<int> RequireQuestionAdminAsync(Guid userId, CancellationToken ct)
    {
        var user = await db.Users
            .Where(u => u.Id == userId && u.Role != UserRole.Player)
            .Select(u => new { u.ProfessionId })
            .SingleOrDefaultAsync(ct) ?? throw Forbidden();

        return user.ProfessionId
            ?? throw new AppException(ErrorKind.Conflict, "profession_required", "Soru yönetmek için önce mesleğini seç.");
    }

    private static AppException Forbidden() =>
        new(ErrorKind.Forbidden, "forbidden", "Bu işlem için yetkin yok.");
}
