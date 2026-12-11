using System.Security.Cryptography;
using System.Text;
using JobRank.Application.Auth;
using JobRank.Application.Common;
using JobRank.Application.Professions;
using JobRank.Domain.Entities;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.JsonWebTokens;
using Microsoft.IdentityModel.Tokens;

namespace JobRank.Infrastructure.Auth;

internal sealed class AuthService(
    UserManager<User> userManager,
    IAppDbContext db,
    IProfessionService professions,
    TimeProvider timeProvider,
    IOptions<JwtOptions> options) : IAuthService
{
    private readonly JwtOptions _jwt = options.Value;

    public async Task<AuthResponse> RegisterAsync(RegisterRequest request, CancellationToken ct)
    {
        await professions.EnsureSelectableAsync(request.ProfessionId, ct);

        var user = new User
        {
            Id = Guid.CreateVersion7(),
            UserName = request.Email.Trim(),
            Email = request.Email.Trim(),
            DisplayName = request.DisplayName.Trim(),
            ProfessionId = request.ProfessionId,
            CreatedAtUtc = timeProvider.GetUtcNow().UtcDateTime
        };

        var result = await userManager.CreateAsync(user, request.Password);
        if (!result.Succeeded)
        {
            // Kullanıcı adı e-postayla aynı olduğu için yinelenen kayıtta iki hata gelir; biri yeterli.
            var duplicate = result.Errors.Any(e => e.Code is "DuplicateEmail" or "DuplicateUserName");
            throw duplicate
                ? new AppException(ErrorKind.Conflict, "email_taken", "Bu e-posta adresi zaten kayıtlı.")
                : new AppException(ErrorKind.Validation, "registration_failed",
                    string.Join(" ", result.Errors.Select(e => e.Description)));
        }

        return await IssueTokensAsync(user, Guid.CreateVersion7(), ct);
    }

    public async Task<AuthResponse> LoginAsync(LoginRequest request, CancellationToken ct)
    {
        var user = await userManager.FindByEmailAsync(request.Email.Trim());

        // Hesap yok, kilitli ve parola yanlış durumları dışarıdan ayırt edilemez.
        if (user is null || await userManager.IsLockedOutAsync(user))
        {
            throw InvalidCredentials();
        }

        if (!await userManager.CheckPasswordAsync(user, request.Password))
        {
            await userManager.AccessFailedAsync(user);
            throw InvalidCredentials();
        }

        await userManager.ResetAccessFailedCountAsync(user);
        return await IssueTokensAsync(user, Guid.CreateVersion7(), ct);
    }

    public async Task<AuthResponse> RefreshAsync(string refreshToken, CancellationToken ct)
    {
        var now = timeProvider.GetUtcNow().UtcDateTime;
        var hash = Hash(refreshToken);

        var token = await db.RefreshTokens.AsNoTracking()
            .Include(t => t.User)
            .SingleOrDefaultAsync(t => t.TokenHash == hash, ct);

        if (token is null || token.ExpiresAtUtc <= now)
        {
            throw InvalidRefreshToken();
        }

        await using var transaction = await db.Database.BeginTransactionAsync(ct);

        var consumed = await db.RefreshTokens
            .Where(t => t.Id == token.Id && t.RevokedAtUtc == null)
            .ExecuteUpdateAsync(s => s.SetProperty(t => t.RevokedAtUtc, now), ct);

        if (consumed == 0)
        {
            // Kullanılmış token yeniden geldi: çalınmış olabilir, aynı girişten türeyen tüm token'lar iptal edilir.
            await RevokeFamilyAsync(token.FamilyId, now, ct);
            await transaction.CommitAsync(ct);
            throw InvalidRefreshToken();
        }

        var response = await IssueTokensAsync(token.User, token.FamilyId, ct);
        await transaction.CommitAsync(ct);
        return response;
    }

    public async Task LogoutAsync(string refreshToken, CancellationToken ct)
    {
        var hash = Hash(refreshToken);
        var familyId = await db.RefreshTokens
            .Where(t => t.TokenHash == hash)
            .Select(t => (Guid?)t.FamilyId)
            .SingleOrDefaultAsync(ct);

        if (familyId is not null)
        {
            await RevokeFamilyAsync(familyId.Value, timeProvider.GetUtcNow().UtcDateTime, ct);
        }
    }

    private Task RevokeFamilyAsync(Guid familyId, DateTime now, CancellationToken ct) =>
        db.RefreshTokens
            .Where(t => t.FamilyId == familyId && t.RevokedAtUtc == null)
            .ExecuteUpdateAsync(s => s.SetProperty(t => t.RevokedAtUtc, now), ct);

    private async Task<AuthResponse> IssueTokensAsync(User user, Guid familyId, CancellationToken ct)
    {
        var now = timeProvider.GetUtcNow().UtcDateTime;
        var accessExpires = now.AddMinutes(_jwt.AccessTokenMinutes);
        var refreshExpires = now.AddDays(_jwt.RefreshTokenDays);

        var accessToken = new JsonWebTokenHandler().CreateToken(new SecurityTokenDescriptor
        {
            Issuer = _jwt.Issuer,
            Audience = _jwt.Audience,
            IssuedAt = now,
            NotBefore = now,
            Expires = accessExpires,
            Claims = new Dictionary<string, object>
            {
                [JwtRegisteredClaimNames.Sub] = user.Id.ToString(),
                [JwtRegisteredClaimNames.Jti] = Guid.NewGuid().ToString()
            },
            SigningCredentials = new SigningCredentials(_jwt.CreateSecurityKey(), SecurityAlgorithms.HmacSha256)
        });

        var refreshToken = Base64UrlEncoder.Encode(RandomNumberGenerator.GetBytes(32));
        db.RefreshTokens.Add(new RefreshToken
        {
            Id = Guid.CreateVersion7(),
            UserId = user.Id,
            FamilyId = familyId,
            TokenHash = Hash(refreshToken),
            CreatedAtUtc = now,
            ExpiresAtUtc = refreshExpires
        });
        await db.SaveChangesAsync(ct);

        var me = await professions.GetMeAsync(user.Id, ct);
        return new AuthResponse(
            me.UserId, me.DisplayName, me.Role, me.Profession, accessToken, accessExpires, refreshToken, refreshExpires);
    }

    private static string Hash(string token) =>
        Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(token)));

    private static AppException InvalidCredentials() =>
        new(ErrorKind.Unauthorized, "invalid_credentials", "E-posta veya parola hatalı.");

    private static AppException InvalidRefreshToken() =>
        new(ErrorKind.Unauthorized, "invalid_refresh_token", "Oturumun süresi dolmuş. Lütfen yeniden giriş yap.");
}
