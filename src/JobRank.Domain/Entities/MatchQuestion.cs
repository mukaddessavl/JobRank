namespace JobRank.Domain.Entities;

/// <summary>Maçta sorulan soru ve verilen cevap.</summary>
public class MatchQuestion
{
    public Guid MatchSessionId { get; set; }
    public MatchSession MatchSession { get; set; } = null!;

    public int QuestionId { get; set; }
    public Question Question { get; set; } = null!;

    /// <summary>1'den başlar. Seri bonusu bu sıraya göre hesaplanır.</summary>
    public int Order { get; set; }

    /// <summary>Boş bırakılan veya süresi dolan soruda null.</summary>
    public int? SelectedOption { get; set; }

    /// <summary>1-20 aralığına sınırlandırılmış süre.</summary>
    public int? ResponseTimeSeconds { get; set; }

    public bool IsCorrect { get; set; }
    public int AwardedPoints { get; set; }
}
