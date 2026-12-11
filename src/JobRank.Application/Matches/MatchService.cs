using JobRank.Application.Common;
using JobRank.Application.Leaderboards;
using JobRank.Application.Professions;
using JobRank.Domain.Entities;
using JobRank.Domain.Enums;
using JobRank.Domain.Rules;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace JobRank.Application.Matches;

public interface IMatchService
{
    Task<StartMatchResponse> StartAsync(Guid userId, CancellationToken ct);
    Task<SubmitMatchResponse> SubmitAsync(Guid userId, Guid matchId, SubmitMatchRequest request, CancellationToken ct);
}

public sealed class MatchService(
    IAppDbContext db,
    IQuestionSelector questionSelector,
    IScoreCalculator scoreCalculator,
    ILeaderboardService leaderboard,
    IProfessionService professions,
    GameCalendar calendar,
    IOptions<GameOptions> options) : IMatchService
{
    private readonly GameOptions _options = options.Value;

    public async Task<StartMatchResponse> StartAsync(Guid userId, CancellationToken ct)
    {
        var professionId = await professions.RequireProfessionIdAsync(userId, ct);
        var now = calendar.UtcNow;
        var today = calendar.LocalDateOf(now);

        await db.MatchSessions
            .Where(m => m.UserId == userId && m.Status == MatchStatus.InProgress && m.ExpiresAtUtc <= now)
            .ExecuteUpdateAsync(s => s.SetProperty(m => m.Status, MatchStatus.Expired), ct);

        // Devam eden maç varsa aynısı döner: çift tıklama veya kaybolan yanıt yeni maç harcamaz.
        if (await FindActiveMatchAsync(userId, today, ct) is { } active)
        {
            return active;
        }

        var playedToday = await db.MatchSessions.CountAsync(m => m.UserId == userId && m.PlayDate == today, ct);
        if (playedToday >= _options.DailyMatchLimit)
        {
            throw new AppException(ErrorKind.Conflict, "daily_limit_reached",
                $"Günlük {_options.DailyMatchLimit} maç hakkını doldurdun. Yarın tekrar bekleriz.");
        }

        var questionIds = await questionSelector.SelectAsync(userId, professionId, ct);

        var match = new MatchSession
        {
            Id = Guid.CreateVersion7(),
            UserId = userId,
            Status = MatchStatus.InProgress,
            StartedAtUtc = now,
            ExpiresAtUtc = now.AddSeconds(
                MatchRules.QuestionsPerMatch * MatchRules.SecondsPerQuestion + _options.MatchGraceSeconds),
            PlayDate = today,
            DailySequence = playedToday + 1,
            Questions = questionIds
                .Select((id, index) => new MatchQuestion { QuestionId = id, Order = index + 1 })
                .ToList()
        };
        db.MatchSessions.Add(match);

        try
        {
            await db.SaveChangesAsync(ct);
        }
        catch (DbUpdateException)
        {
            // Eşzamanlı ikinci istek benzersiz indekslere takılır; kazanan isteğin maçı döndürülür.
            db.ChangeTracker.Clear();
            if (await FindActiveMatchAsync(userId, today, ct) is { } concurrent)
            {
                return concurrent;
            }

            throw;
        }

        return (await FindActiveMatchAsync(userId, today, ct))!;
    }

    public async Task<SubmitMatchResponse> SubmitAsync(
        Guid userId, Guid matchId, SubmitMatchRequest request, CancellationToken ct)
    {
        var now = calendar.UtcNow;
        var week = calendar.WeekStartOf(now);
        var professionId = await professions.RequireProfessionIdAsync(userId, ct);

        await using var transaction = await db.Database.BeginTransactionAsync(ct);

        // Atomik sahiplenme: aynı maç için yarışan isteklerden yalnızca biri satırı güncelleyebilir.
        // Aşağıda herhangi bir hata olursa rollback maçı yeniden "devam ediyor" durumuna döndürür.
        var claimed = await db.MatchSessions
            .Where(m => m.Id == matchId && m.UserId == userId
                        && m.Status == MatchStatus.InProgress && m.ExpiresAtUtc > now)
            .ExecuteUpdateAsync(s => s
                .SetProperty(m => m.Status, MatchStatus.Submitted)
                .SetProperty(m => m.SubmittedAtUtc, now)
                .SetProperty(m => m.WeekStartDate, week), ct);

        if (claimed == 0)
        {
            throw await ExplainRejectionAsync(userId, matchId, ct);
        }

        var match = await db.MatchSessions
            .Include(m => m.Questions.OrderBy(q => q.Order))
            .ThenInclude(q => q.Question)
            .SingleAsync(m => m.Id == matchId, ct);

        var answers = ValidateAnswers(match, request.Answers, now);

        foreach (var question in match.Questions)
        {
            // Eksik cevap, süresi dolmuş sayılır.
            var answer = answers.GetValueOrDefault(question.QuestionId);
            question.SelectedOption = answer?.SelectedOption;
            question.ResponseTimeSeconds = question.SelectedOption is null
                ? null
                : ScoreCalculator.ClampSeconds(answer!.ResponseTimeSeconds);
            question.IsCorrect = question.SelectedOption == question.Question.CorrectOption;
        }

        var scores = scoreCalculator.Calculate(match.Questions.Select(q => new AnswerOutcome(
            q.Question.Difficulty, q.IsCorrect, q.ResponseTimeSeconds ?? MatchRules.SecondsPerQuestion)));

        for (var i = 0; i < scores.Count; i++)
        {
            match.Questions[i].AwardedPoints = scores[i].Total;
        }

        match.TotalScore = scores.Sum(s => s.Total);
        match.CorrectCount = match.Questions.Count(q => q.IsCorrect);

        await db.SaveChangesAsync(ct);
        await leaderboard.AddMatchScoreAsync(userId, professionId, week, match.TotalScore, now, ct);
        await transaction.CommitAsync(ct);

        var standing = await leaderboard.GetStandingAsync(userId, professionId, week, ct);

        return new SubmitMatchResponse(
            match.Id, match.TotalScore, match.CorrectCount, week, standing.WeeklyScore, standing.Rank,
            match.Questions.Select((q, i) => new AnswerResultDto(
                q.QuestionId, q.Order, q.SelectedOption, q.Question.CorrectOption, q.IsCorrect,
                scores[i].BasePoints, scores[i].SpeedBonus, scores[i].StreakBonus, scores[i].Total,
                q.Question.Explanation)).ToList());
    }

    private Dictionary<int, AnswerRequest> ValidateAnswers(
        MatchSession match, IReadOnlyList<AnswerRequest> answers, DateTime now)
    {
        var matchQuestionIds = match.Questions.Select(q => q.QuestionId).ToHashSet();
        var byQuestion = new Dictionary<int, AnswerRequest>();

        foreach (var answer in answers)
        {
            if (!matchQuestionIds.Contains(answer.QuestionId) || !byQuestion.TryAdd(answer.QuestionId, answer))
            {
                throw new AppException(ErrorKind.Validation, "invalid_answers",
                    "Cevaplar bu maçın sorularıyla eşleşmiyor veya aynı soru birden fazla kez cevaplanmış.");
            }
        }

        var reportedSeconds = answers
            .Where(a => a.SelectedOption is not null)
            .Sum(a => ScoreCalculator.ClampSeconds(a.ResponseTimeSeconds));
        var elapsedSeconds = (now - match.StartedAtUtc).TotalSeconds;

        if (reportedSeconds > elapsedSeconds + _options.TimingToleranceSeconds)
        {
            throw new AppException(ErrorKind.Validation, "inconsistent_timing",
                "Bildirilen cevap süreleri maçın gerçek süresiyle tutarsız.");
        }

        return byQuestion;
    }

    private async Task<AppException> ExplainRejectionAsync(Guid userId, Guid matchId, CancellationToken ct)
    {
        var status = await db.MatchSessions
            .Where(m => m.Id == matchId && m.UserId == userId)
            .Select(m => (MatchStatus?)m.Status)
            .SingleOrDefaultAsync(ct);

        return status switch
        {
            // Başkasının maçı da "bulunamadı" döner; varlığı sızdırılmaz.
            null => new AppException(ErrorKind.NotFound, "match_not_found", "Maç bulunamadı."),
            MatchStatus.Submitted => new AppException(ErrorKind.Conflict, "match_already_submitted",
                "Bu maç daha önce gönderilmiş."),
            _ => new AppException(ErrorKind.Conflict, "match_expired", "Maçın süresi dolmuş.")
        };
    }

    private async Task<StartMatchResponse?> FindActiveMatchAsync(Guid userId, DateOnly today, CancellationToken ct)
    {
        var match = await db.MatchSessions
            .AsNoTracking()
            .Include(m => m.Questions.OrderBy(q => q.Order))
            .ThenInclude(q => q.Question)
            .SingleOrDefaultAsync(m => m.UserId == userId && m.Status == MatchStatus.InProgress, ct);

        if (match is null)
        {
            return null;
        }

        var playedToday = await db.MatchSessions.CountAsync(m => m.UserId == userId && m.PlayDate == today, ct);

        return new StartMatchResponse(
            match.Id, match.StartedAtUtc, match.ExpiresAtUtc, MatchRules.SecondsPerQuestion,
            Math.Max(0, _options.DailyMatchLimit - playedToday),
            match.Questions.Select(q => new MatchQuestionDto(
                q.QuestionId, q.Order, q.Question.Topic, q.Question.Difficulty, q.Question.Text,
                [q.Question.OptionA, q.Question.OptionB, q.Question.OptionC, q.Question.OptionD])).ToList());
    }
}
