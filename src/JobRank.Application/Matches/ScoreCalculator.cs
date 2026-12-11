using JobRank.Domain.Enums;
using JobRank.Domain.Rules;

namespace JobRank.Application.Matches;

public readonly record struct AnswerOutcome(Difficulty Difficulty, bool IsCorrect, int ResponseTimeSeconds);

public readonly record struct AnswerScore(int BasePoints, int SpeedBonus, int StreakBonus)
{
    public int Total => BasePoints + SpeedBonus + StreakBonus;
}

public interface IScoreCalculator
{
    /// <summary>Cevapları soru sırasına göre puanlar. Dönen liste girdiyle aynı sıradadır.</summary>
    IReadOnlyList<AnswerScore> Calculate(IEnumerable<AnswerOutcome> outcomes);
}

public sealed class ScoreCalculator : IScoreCalculator
{
    private const int SpeedMultiplier = 2;
    private const int StreakThreshold = 3;
    private const int StreakBonus = 25;

    public static int ClampSeconds(int seconds) => Math.Clamp(seconds, 1, MatchRules.SecondsPerQuestion);

    public IReadOnlyList<AnswerScore> Calculate(IEnumerable<AnswerOutcome> outcomes)
    {
        var scores = new List<AnswerScore>();
        var streak = 0;

        foreach (var outcome in outcomes)
        {
            if (!outcome.IsCorrect)
            {
                streak = 0;
                scores.Add(default);
                continue;
            }

            streak++;
            scores.Add(new AnswerScore(
                BasePoints(outcome.Difficulty),
                (MatchRules.SecondsPerQuestion - ClampSeconds(outcome.ResponseTimeSeconds)) * SpeedMultiplier,
                streak >= StreakThreshold ? StreakBonus : 0));
        }

        return scores;
    }

    private static int BasePoints(Difficulty difficulty) => difficulty switch
    {
        Difficulty.Easy => 100,
        Difficulty.Medium => 130,
        Difficulty.Hard => 160,
        _ => throw new ArgumentOutOfRangeException(nameof(difficulty), difficulty, "Bilinmeyen zorluk.")
    };
}
