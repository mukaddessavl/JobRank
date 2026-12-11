using JobRank.Domain.Enums;

namespace JobRank.Domain.Rules;

/// <summary>Bir turun değişmez kuralları.</summary>
public static class MatchRules
{
    public const int SecondsPerQuestion = 20;
    public const int OptionCount = 4;

    /// <summary>Zorluğa göre soru dağılımı; sorular da bu sırayla (kolaydan zora) sorulur.</summary>
    public static readonly IReadOnlyList<(Difficulty Difficulty, int Count)> Distribution =
    [
        (Difficulty.Easy, 4),
        (Difficulty.Medium, 4),
        (Difficulty.Hard, 2)
    ];

    public static readonly int QuestionsPerMatch = Distribution.Sum(x => x.Count);
}
