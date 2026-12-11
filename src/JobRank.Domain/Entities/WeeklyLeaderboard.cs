namespace JobRank.Domain.Entities;

/// <summary>Bir kullanıcının bir haftadaki toplamı.</summary>
public class WeeklyLeaderboard
{
    public long Id { get; set; }
    public Guid UserId { get; set; }
    public User User { get; set; } = null!;

    /// <summary>Sıralama meslek içinde yapılır. Meslek değiştirilemediği için kullanıcıdan kopyalanması güvenlidir.</summary>
    public int ProfessionId { get; set; }
    public Profession Profession { get; set; } = null!;

    /// <summary>Haftanın Pazartesi günü (Europe/Istanbul).</summary>
    public DateOnly WeekStartDate { get; set; }

    public int WeeklyScore { get; set; }
    public int MatchesPlayed { get; set; }

    /// <summary>Güncel puana ulaşılan an. Eşitlikte erken ulaşan önde olur.</summary>
    public DateTime ScoreReachedAtUtc { get; set; }
}
