using JobRank.Domain.Enums;

namespace JobRank.Domain.Entities;

public class MatchSession
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }
    public User User { get; set; } = null!;

    public MatchStatus Status { get; set; }
    public DateTime StartedAtUtc { get; set; }
    public DateTime ExpiresAtUtc { get; set; }
    public DateTime? SubmittedAtUtc { get; set; }

    /// <summary>Maçın başladığı yerel takvim günü (günlük limit için).</summary>
    public DateOnly PlayDate { get; set; }

    /// <summary>O günün kaçıncı maçı. (UserId, PlayDate, DailySequence) benzersizdir; limit yarış durumunda da aşılamaz.</summary>
    public int DailySequence { get; set; }

    /// <summary>Puanın yazıldığı hafta; maç gönderildiğinde belirlenir.</summary>
    public DateOnly? WeekStartDate { get; set; }

    public int TotalScore { get; set; }
    public int CorrectCount { get; set; }

    public List<MatchQuestion> Questions { get; set; } = [];
}
