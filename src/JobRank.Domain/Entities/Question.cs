using JobRank.Domain.Enums;

namespace JobRank.Domain.Entities;

public class Question
{
    public int Id { get; set; }
    public int ProfessionId { get; set; }
    public Profession Profession { get; set; } = null!;

    /// <summary>Adminin serbestçe yazdığı konu. Bir maçtaki sorular konulara dengeli dağıtılır.</summary>
    public required string Topic { get; set; }

    public Difficulty Difficulty { get; set; }
    public required string Text { get; set; }
    public required string OptionA { get; set; }
    public required string OptionB { get; set; }
    public required string OptionC { get; set; }
    public required string OptionD { get; set; }

    /// <summary>0 = A, 1 = B, 2 = C, 3 = D.</summary>
    public int CorrectOption { get; set; }

    public required string Explanation { get; set; }
    public bool IsActive { get; set; } = true;
}
