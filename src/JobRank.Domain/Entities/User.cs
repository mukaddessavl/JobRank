using JobRank.Domain.Enums;
using Microsoft.AspNetCore.Identity;

namespace JobRank.Domain.Entities;

public class User : IdentityUser<Guid>
{
    /// <summary>Liderlik tablosunda görünen ad. E-posta hiçbir zaman dışarı verilmez.</summary>
    public required string DisplayName { get; set; }

    /// <summary>Bir kez seçilir. Yalnızca meslekler eklenmeden önce açılmış hesaplarda null olur.</summary>
    public int? ProfessionId { get; set; }
    public Profession? Profession { get; set; }

    public UserRole Role { get; set; }

    public DateTime CreatedAtUtc { get; set; }
}
