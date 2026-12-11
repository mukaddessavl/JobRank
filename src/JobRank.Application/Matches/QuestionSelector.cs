using JobRank.Application.Common;
using JobRank.Domain.Enums;
using JobRank.Domain.Rules;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace JobRank.Application.Matches;

public sealed record QuestionCandidate(int Id, string Topic, Difficulty Difficulty);

public interface IQuestionSelector
{
    /// <summary>Bir tur için soru kimliklerini sorulacakları sırayla döndürür.</summary>
    Task<IReadOnlyList<int>> SelectAsync(Guid userId, int professionId, CancellationToken ct);
}

public sealed class QuestionSelector(IAppDbContext db, IOptions<GameOptions> options) : IQuestionSelector
{
    public async Task<IReadOnlyList<int>> SelectAsync(Guid userId, int professionId, CancellationToken ct)
    {
        var candidates = await db.Questions
            .Where(q => q.ProfessionId == professionId && q.IsActive)
            .Select(q => new QuestionCandidate(q.Id, q.Topic, q.Difficulty))
            .ToListAsync(ct);

        return Pick(candidates, await GetRecentlySeenAsync(userId, ct), Random.Shared);
    }

    /// <summary>
    /// Öncelik sırası: son turlarda görülmemiş olmak, en eskide görülmüş olmak, turda az temsil edilen
    /// konudan gelmek, rastgelelik. Havuz yetmezse görülmüş sorular tekrar kullanılır.
    /// </summary>
    /// <param name="matchesAgo">Soru kimliği -> kaç maç önce görüldüğü (0 = son maç).</param>
    public static IReadOnlyList<int> Pick(
        IReadOnlyCollection<QuestionCandidate> candidates,
        IReadOnlyDictionary<int, int> matchesAgo,
        Random random)
    {
        var picked = new List<int>(MatchRules.QuestionsPerMatch);
        var topicCounts = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);

        foreach (var (difficulty, count) in MatchRules.Distribution)
        {
            var pool = candidates.Where(c => c.Difficulty == difficulty).ToArray();
            if (pool.Length < count)
            {
                throw new AppException(ErrorKind.Unavailable, "insufficient_questions",
                    "Mesleğin için sorular hazırlanıyor. Yeterli soru eklenince oynayabilirsin.");
            }

            random.Shuffle(pool);
            var remaining = pool.ToList();

            for (var i = 0; i < count; i++)
            {
                // MinBy eşitlikte ilk elemanı verir; karıştırılmış havuzda bu rastgele seçim demektir.
                var next = remaining.MinBy(c => (
                    Recency: matchesAgo.TryGetValue(c.Id, out var ago) ? -ago : int.MinValue,
                    Topic: topicCounts.GetValueOrDefault(c.Topic)))!;

                remaining.Remove(next);
                picked.Add(next.Id);
                topicCounts[next.Topic] = topicCounts.GetValueOrDefault(next.Topic) + 1;
            }
        }

        return picked;
    }

    private async Task<Dictionary<int, int>> GetRecentlySeenAsync(Guid userId, CancellationToken ct)
    {
        var recentMatchIds = await db.MatchSessions
            .Where(m => m.UserId == userId)
            .OrderByDescending(m => m.StartedAtUtc)
            .Take(options.Value.RecentMatchesToExclude)
            .Select(m => m.Id)
            .ToListAsync(ct);

        var seen = await db.MatchQuestions
            .Where(q => recentMatchIds.Contains(q.MatchSessionId))
            .Select(q => new { q.QuestionId, q.MatchSessionId })
            .ToListAsync(ct);

        return seen
            .GroupBy(x => x.QuestionId)
            .ToDictionary(g => g.Key, g => g.Min(x => recentMatchIds.IndexOf(x.MatchSessionId)));
    }
}
