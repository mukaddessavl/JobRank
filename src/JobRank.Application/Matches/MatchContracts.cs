using System.ComponentModel.DataAnnotations;
using JobRank.Domain.Enums;

namespace JobRank.Application.Matches;

/// <summary>Doğru cevap bu yanıtta bilinçli olarak yer almaz.</summary>
public sealed record MatchQuestionDto(
    int QuestionId,
    int Order,
    QuestionCategory Category,
    Difficulty Difficulty,
    string Text,
    IReadOnlyList<string> Options);

public sealed record StartMatchResponse(
    Guid MatchId,
    DateTime StartedAtUtc,
    DateTime ExpiresAtUtc,
    int SecondsPerQuestion,
    int RemainingMatchesToday,
    IReadOnlyList<MatchQuestionDto> Questions);

/// <param name="SelectedOption">0-3; süre dolduysa veya boş bırakıldıysa null.</param>
/// <param name="ResponseTimeSeconds">Tam saniye, aşağı yuvarlanmış. Sunucu 1-20 aralığına sınırlar.</param>
public sealed record AnswerRequest(
    [Range(1, int.MaxValue)] int QuestionId,
    [Range(0, MatchContractLimits.MaxOption)] int? SelectedOption,
    int ResponseTimeSeconds);

/// <summary>İstemciden puan alınmaz; yalnızca cevaplar ve süreler gelir.</summary>
public sealed record SubmitMatchRequest(
    [Required, MaxLength(MatchContractLimits.MaxAnswers)] IReadOnlyList<AnswerRequest> Answers);

public sealed record AnswerResultDto(
    int QuestionId,
    int Order,
    int? SelectedOption,
    int CorrectOption,
    bool IsCorrect,
    int BasePoints,
    int SpeedBonus,
    int StreakBonus,
    int TotalPoints,
    string Explanation);

public sealed record SubmitMatchResponse(
    Guid MatchId,
    int MatchScore,
    int CorrectCount,
    DateOnly WeekStartDate,
    int WeeklyScore,
    int? WeeklyRank,
    IReadOnlyList<AnswerResultDto> Answers);

public static class MatchContractLimits
{
    public const int MaxOption = Domain.Rules.MatchRules.OptionCount - 1;
    public const int MaxAnswers = 10;
}
