using System.ComponentModel.DataAnnotations;
using JobRank.Application.Professions;
using JobRank.Domain.Enums;

namespace JobRank.Application.Auth;

/// <param name="ProfessionId">Seçilebilir meslek varsa zorunludur. Henüz hiç meslek yoksa boş bırakılır ve sonradan seçilir.</param>
public sealed record RegisterRequest(
    [Required, EmailAddress, StringLength(256)] string Email,
    [Required, StringLength(40, MinimumLength = 3)] string DisplayName,
    [Required, StringLength(128, MinimumLength = 8)] string Password,
    int? ProfessionId);

public sealed record LoginRequest(
    [Required, StringLength(256)] string Email,
    [Required, StringLength(128)] string Password);

public sealed record RefreshRequest([Required, StringLength(200)] string RefreshToken);

public sealed record AuthResponse(
    Guid UserId,
    string DisplayName,
    UserRole Role,
    ProfessionDto? Profession,
    string AccessToken,
    DateTime AccessTokenExpiresAtUtc,
    string RefreshToken,
    DateTime RefreshTokenExpiresAtUtc);

public interface IAuthService
{
    Task<AuthResponse> RegisterAsync(RegisterRequest request, CancellationToken ct);
    Task<AuthResponse> LoginAsync(LoginRequest request, CancellationToken ct);
    Task<AuthResponse> RefreshAsync(string refreshToken, CancellationToken ct);
    Task LogoutAsync(string refreshToken, CancellationToken ct);
}
