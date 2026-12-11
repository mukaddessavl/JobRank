using System.ComponentModel.DataAnnotations;
using JobRank.Application.Common;
using JobRank.Application.Professions;
using JobRank.Domain.Enums;
using Microsoft.EntityFrameworkCore;

namespace JobRank.Application.Admin;

public sealed record AdminUserDto(
    Guid Id, string DisplayName, string Email, UserRole Role, ProfessionDto? Profession);

public sealed record SetAdminRequest(bool IsAdmin);

public sealed class UserQuery : PageQuery
{
    [StringLength(100)]
    public string? Search { get; set; }
}

public interface IUserAdminService
{
    Task<PagedResult<AdminUserDto>> GetPageAsync(Guid adminId, UserQuery query, CancellationToken ct);

    /// <summary>Kullanıcıyı kendi mesleğinin admini yapar veya yetkisini alır.</summary>
    Task SetAdminAsync(Guid adminId, Guid userId, bool isAdmin, CancellationToken ct);

    /// <summary>API'ye açık değildir; sunucudaki "super-admin" komutu kullanır.</summary>
    Task<bool> PromoteToSuperAdminAsync(string email, CancellationToken ct);
}

public sealed class UserAdminService(IAppDbContext db, AdminAccess access) : IUserAdminService
{
    public async Task<PagedResult<AdminUserDto>> GetPageAsync(Guid adminId, UserQuery query, CancellationToken ct)
    {
        await access.RequireSuperAdminAsync(adminId, ct);

        var users = db.Users.AsQueryable();
        if (query.Search?.Trim() is { Length: > 0 } search)
        {
            users = users.Where(u => u.DisplayName.Contains(search) || u.Email!.Contains(search));
        }

        var total = await users.CountAsync(ct);
        var items = await users
            .OrderByDescending(u => u.Role)
            .ThenBy(u => u.DisplayName)
            .ThenBy(u => u.Id)
            .Skip(query.Skip)
            .Take(query.PageSize)
            .Select(u => new AdminUserDto(u.Id, u.DisplayName, u.Email!, u.Role,
                u.Profession == null ? null : new ProfessionDto(u.Profession.Id, u.Profession.Name)))
            .ToListAsync(ct);

        return new PagedResult<AdminUserDto>(items, query.Page, query.PageSize, total);
    }

    public async Task SetAdminAsync(Guid adminId, Guid userId, bool isAdmin, CancellationToken ct)
    {
        await access.RequireSuperAdminAsync(adminId, ct);

        var user = await db.Users.SingleOrDefaultAsync(u => u.Id == userId, ct)
            ?? throw new AppException(ErrorKind.NotFound, "user_not_found", "Kullanıcı bulunamadı.");

        if (user.Role == UserRole.SuperAdmin)
        {
            throw new AppException(ErrorKind.Conflict, "super_admin_protected", "Süper adminin yetkisi buradan değiştirilemez.");
        }

        if (isAdmin && user.ProfessionId is null)
        {
            throw new AppException(ErrorKind.Conflict, "profession_required", "Bu kullanıcı henüz mesleğini seçmemiş.");
        }

        user.Role = isAdmin ? UserRole.Admin : UserRole.Player;
        await db.SaveChangesAsync(ct);
    }

    public async Task<bool> PromoteToSuperAdminAsync(string email, CancellationToken ct)
    {
        var normalized = email.Trim().ToUpperInvariant();
        return await db.Users
            .Where(u => u.NormalizedEmail == normalized)
            .ExecuteUpdateAsync(s => s.SetProperty(u => u.Role, UserRole.SuperAdmin), ct) > 0;
    }
}
