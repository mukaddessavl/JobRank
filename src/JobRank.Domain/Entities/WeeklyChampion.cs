namespace JobRank.Domain.Entities;

public class WeeklyChampion
{
    public int Id { get; set; }

    /// <summary>(WeekStartDate, ProfessionId) benzersizdir: her hafta her mesleğin tek şampiyonu olur.</summary>
    public DateOnly WeekStartDate { get; set; }

    public int ProfessionId { get; set; }
    public Profession Profession { get; set; } = null!;

    public Guid UserId { get; set; }
    public User User { get; set; } = null!;

    public int WeeklyScore { get; set; }
    public int MatchesPlayed { get; set; }
    public DateTime ArchivedAtUtc { get; set; }
}
