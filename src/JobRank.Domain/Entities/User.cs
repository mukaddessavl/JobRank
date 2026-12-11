using Microsoft.AspNetCore.Identity;

namespace JobRank.Domain.Entities;

public class User : IdentityUser<Guid>
{
    /// <summary>Liderlik tablosunda görünen ad. E-posta hiçbir zaman dışarı verilmez.</summary>
    public required string DisplayName { get; set; }

    public DateTime CreatedAtUtc { get; set; }
}
