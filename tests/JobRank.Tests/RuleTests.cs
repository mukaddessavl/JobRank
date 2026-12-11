using JobRank.Api.Setup;
using JobRank.Application.Common;
using JobRank.Application.Matches;
using JobRank.Domain.Enums;
using JobRank.Infrastructure.Persistence.Seed;
using Microsoft.Extensions.Options;
using Microsoft.Extensions.Time.Testing;

namespace JobRank.Tests;

public class RuleTests
{
    private readonly ScoreCalculator _calculator = new();

    [Theory]
    [InlineData(Difficulty.Easy, 20, 100)]
    [InlineData(Difficulty.Medium, 10, 150)]
    [InlineData(Difficulty.Hard, 1, 198)]
    [InlineData(Difficulty.Easy, -5, 138)]   // 1 saniyeye sınırlandırılır
    [InlineData(Difficulty.Easy, 999, 100)]  // 20 saniyeye sınırlandırılır
    public void Base_and_speed_points(Difficulty difficulty, int seconds, int expected) =>
        Assert.Equal(expected, _calculator.Calculate([new(difficulty, true, seconds)])[0].Total);

    [Fact]
    public void Streak_bonus_starts_at_third_correct_and_resets_on_wrong()
    {
        bool[] correct = [true, true, true, true, false, true, true, true];
        var scores = _calculator.Calculate(correct.Select(c => new AnswerOutcome(Difficulty.Easy, c, 20)));
        Assert.Equal([100, 100, 125, 125, 0, 100, 100, 125], scores.Select(s => s.Total));
    }

    [Fact]
    public void Picks_4_easy_4_medium_2_hard_balanced_by_category_and_avoids_recent()
    {
        var bank = QuestionSeeder.Load()
            .Select((q, i) => new QuestionCandidate(i + 1, q.Category, q.Difficulty)).ToDictionary(q => q.Id);
        var seen = new Dictionary<int, int>();

        for (var round = 0; round < 3; round++)
        {
            var picked = QuestionSelector.Pick(bank.Values, seen, new Random(round));
            Assert.Equal(
                [Difficulty.Easy, Difficulty.Easy, Difficulty.Easy, Difficulty.Easy,
                 Difficulty.Medium, Difficulty.Medium, Difficulty.Medium, Difficulty.Medium,
                 Difficulty.Hard, Difficulty.Hard],
                picked.Select(id => bank[id].Difficulty));
            Assert.DoesNotContain(picked, seen.ContainsKey);
            if (round == 0)
            {
                Assert.All(picked.GroupBy(id => bank[id].Category), g => Assert.Equal(2, g.Count()));
            }

            foreach (var id in picked)
            {
                seen[id] = 2 - round;
            }
        }
    }

    [Fact]
    public void Reuses_oldest_seen_questions_when_pool_is_exhausted()
    {
        var bank = Enumerable.Range(1, 12).Select(i => new QuestionCandidate(i, QuestionCategory.GitAndDevOps,
            i <= 4 ? Difficulty.Easy : i <= 8 ? Difficulty.Medium : Difficulty.Hard)).ToList();
        var seen = new Dictionary<int, int> { [9] = 0, [10] = 2, [11] = 1, [12] = 0 };
        Assert.Equal([10, 11], QuestionSelector.Pick(bank, seen, new Random(1)).TakeLast(2));
    }

    [Fact]
    public void Throws_when_pool_is_too_small() => Assert.Equal("insufficient_questions",
        Assert.Throws<AppException>(() => QuestionSelector.Pick([], new Dictionary<int, int>(), new Random())).Code);

    [Theory]
    [InlineData("2026-12-13T20:59:59Z", "2026-12-07")] // İstanbul: Pazar 23:59:59
    [InlineData("2026-12-13T21:00:00Z", "2026-12-14")] // İstanbul: Pazartesi 00:00
    public void Week_changes_at_istanbul_monday_midnight(string utc, string expected)
    {
        var calendar = new GameCalendar(new FakeTimeProvider(DateTimeOffset.Parse(utc)), Options.Create(new GameOptions()));
        Assert.Equal(DateOnly.Parse(expected), calendar.CurrentWeekStart);
    }

    [Fact]
    public void Dotenv_keeps_connection_strings_intact() => Assert.Equal(
        [("A", "Server=x;Password='p;=#1';Encrypt=True"), ("B", "tırnaklı"), ("C", "")],
        DotEnv.Parse(["# yorum", "", "A=Server=x;Password='p;=#1';Encrypt=True", " B = \"tırnaklı\" ", "C=", "gecersiz"]));
}
