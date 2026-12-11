namespace JobRank.Domain.Entities;

public class WeeklyChampion
{
    public int Id { get; set; }

    /// <summary>Benzersizdir: her haftanın tek şampiyonu olur.</summary>
    public DateOnly WeekStartDate { get; set; }

    public Guid UserId { get; set; }
    public User User { get; set; } = null!;

    public int WeeklyScore { get; set; }
    public int MatchesPlayed { get; set; }
    public DateTime ArchivedAtUtc { get; set; }
}
