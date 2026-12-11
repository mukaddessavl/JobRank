namespace JobRank.Domain.Entities;

/// <summary>Token'ın kendisi değil yalnızca SHA-256 özeti saklanır.</summary>
public class RefreshToken
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }
    public User User { get; set; } = null!;

    /// <summary>Aynı girişten türeyen token zinciri. Eski bir token tekrar kullanılırsa tüm zincir iptal edilir.</summary>
    public Guid FamilyId { get; set; }

    public required string TokenHash { get; set; }
    public DateTime CreatedAtUtc { get; set; }
    public DateTime ExpiresAtUtc { get; set; }
    public DateTime? RevokedAtUtc { get; set; }
}
