using JobRank.Application.Common;
using JobRank.Application.Matches;
using JobRank.Domain.Enums;
using Microsoft.EntityFrameworkCore;

namespace JobRank.Tests;

public sealed class MatchTests : IDisposable
{
    private readonly TestDatabase _test = new();

    public void Dispose() => _test.Dispose();

    [Fact]
    public async Task Perfect_match_is_scored_by_server_and_added_to_week()
    {
        var user = await _test.AddUserAsync();
        var result = await _test.PlayAsync(user);

        // 4x100 + 4x130 + 2x160 + 10x30 hız + 8x25 seri
        Assert.Equal(1740, result.MatchScore);
        Assert.Equal((1740, 1, new DateOnly(2026, 12, 7)), (result.WeeklyScore, result.WeeklyRank, result.WeekStartDate));
        Assert.Equal(1740 * 2, (await _test.PlayAsync(user)).WeeklyScore);
    }

    [Fact]
    public async Task Missing_and_null_answers_score_zero()
    {
        var user = await _test.AddUserAsync();
        var match = await _test.StartAsync(user);
        _test.Time.Advance(TimeSpan.FromSeconds(60));
        var result = await _test.SubmitAsync(user, match.MatchId,
            new SubmitMatchRequest([new AnswerRequest(match.Questions[0].QuestionId, null, 20)]));
        Assert.Equal((0, 0), (result.MatchScore, result.CorrectCount));
    }

    [Fact]
    public async Task Concurrent_submits_are_counted_once()
    {
        var user = await _test.AddUserAsync();
        var match = await _test.StartAsync(user);
        var answers = await _test.AnswersAsync(match);
        _test.Time.Advance(TimeSpan.FromSeconds(60));

        var codes = await Task.WhenAll(Enumerable.Range(0, 8).Select(_ => Task.Run(async () =>
        {
            try
            {
                await _test.SubmitAsync(user, match.MatchId, answers);
                return "ok";
            }
            catch (AppException e)
            {
                return e.Code;
            }
        })));

        Assert.Single(codes, "ok");
        Assert.Equal(7, codes.Count(c => c == "match_already_submitted"));
        await using var db = _test.CreateContext();
        Assert.Equal(1740, (await db.WeeklyLeaderboards.SingleAsync()).WeeklyScore);
    }

    [Fact]
    public async Task Concurrent_starts_create_one_match()
    {
        var user = await _test.AddUserAsync();
        var matches = await Task.WhenAll(Enumerable.Range(0, 8).Select(_ => Task.Run(() => _test.StartAsync(user))));
        Assert.Single(matches.Select(m => m.MatchId).Distinct());
    }

    [Fact]
    public async Task Rejected_submission_leaves_match_open()
    {
        var user = await _test.AddUserAsync();
        var match = await _test.StartAsync(user);
        var answers = await _test.AnswersAsync(match);

        await AssertCode("inconsistent_timing", () => _test.SubmitAsync(user, match.MatchId, answers));

        _test.Time.Advance(TimeSpan.FromSeconds(60));
        await AssertCode("invalid_answers", () => _test.SubmitAsync(user, match.MatchId,
            new SubmitMatchRequest([answers.Answers[0], answers.Answers[0]])));
        await AssertCode("invalid_answers", () => _test.SubmitAsync(user, match.MatchId,
            new SubmitMatchRequest([new AnswerRequest(9999, 0, 5)])));

        Assert.Equal(1740, (await _test.SubmitAsync(user, match.MatchId, answers)).MatchScore);
    }

    [Fact]
    public async Task Other_users_match_and_expired_match_are_rejected()
    {
        var owner = await _test.AddUserAsync();
        var other = await _test.AddUserAsync();
        var match = await _test.StartAsync(owner);
        var answers = await _test.AnswersAsync(match);
        _test.Time.Advance(TimeSpan.FromSeconds(60));
        await AssertCode("match_not_found", () => _test.SubmitAsync(other, match.MatchId, answers));

        _test.Time.Advance(TimeSpan.FromSeconds(200)); // toplam 260 sn
        await AssertCode("match_expired", () => _test.SubmitAsync(owner, match.MatchId, answers));

        Assert.NotEqual(match.MatchId, (await _test.StartAsync(owner)).MatchId);
        await using var db = _test.CreateContext();
        Assert.Equal(MatchStatus.Expired, (await db.MatchSessions.SingleAsync(m => m.Id == match.MatchId)).Status);
    }

    [Fact]
    public async Task Daily_limit_is_enforced_and_resets_next_day()
    {
        var user = await _test.AddUserAsync();
        for (var i = 0; i < 5; i++)
        {
            await _test.PlayAsync(user, correct: 1);
        }

        await AssertCode("daily_limit_reached", () => _test.StartAsync(user));
        _test.Time.Advance(TimeSpan.FromDays(1));
        Assert.Equal(4, (await _test.StartAsync(user)).RemainingMatchesToday);
    }

    [Fact]
    public async Task Consecutive_matches_do_not_repeat_questions()
    {
        var user = await _test.AddUserAsync();
        var seen = new List<int>();
        for (var i = 0; i < 4; i++)
        {
            seen.AddRange((await _test.StartAsync(user)).Questions.Select(q => q.QuestionId));
            _test.Time.Advance(TimeSpan.FromMinutes(5));
        }

        Assert.Equal(40, seen.Distinct().Count());
    }

    [Fact]
    public async Task Ties_rank_the_user_who_got_there_first_and_pages_match_own_rank()
    {
        var first = await _test.AddUserAsync("Ada");
        var second = await _test.AddUserAsync("Linus");
        var third = await _test.AddUserAsync("Grace");
        await _test.PlayAsync(third, correct: 3);
        await _test.PlayAsync(first);
        await _test.PlayAsync(second);
        // Sıfır puanlık maç, eşitlikteki önceliği bozmamalı.
        await _test.PlayAsync(first, correct: 0);

        await using var db = _test.CreateContext();
        var service = _test.CreateLeaderboard(db);
        var page1 = await service.GetWeeklyAsync(third, new PageQuery { PageSize = 2 }, default);
        var page2 = await service.GetWeeklyAsync(second, new PageQuery { Page = 2, PageSize = 2 }, default);

        Assert.Equal([(1, "Ada"), (2, "Linus")], page1.Leaderboard.Items.Select(e => (e.Rank, e.DisplayName)));
        Assert.Equal([(3, "Grace")], page2.Leaderboard.Items.Select(e => (e.Rank, e.DisplayName)));
        Assert.Equal((3, 2, 3), (page1.Me.Rank, page2.Me.Rank, page1.Leaderboard.TotalCount));
        Assert.Equal("Ada", (await service.GetLeaderAsync(_test.DefaultProfessionId, _test.Calendar.CurrentWeekStart, default))!.DisplayName);
    }

    [Fact]
    public async Task Champion_is_archived_once_after_week_closes_and_gaps_are_filled()
    {
        var winner = await _test.AddUserAsync("Ada");
        var loser = await _test.AddUserAsync("Linus");
        await _test.PlayAsync(loser, correct: 4);
        await _test.PlayAsync(winner);
        Assert.Equal(0, await ArchiveAsync()); // hafta henüz açık

        _test.Time.SetUtcNow(new DateTimeOffset(2026, 12, 13, 21, 4, 0, TimeSpan.Zero));
        Assert.Equal(0, await ArchiveAsync()); // Pazartesi 00:04, gecikme payı dolmadı

        _test.Time.SetUtcNow(new DateTimeOffset(2026, 12, 14, 9, 0, 0, TimeSpan.Zero));
        await _test.PlayAsync(loser);
        _test.Time.Advance(TimeSpan.FromDays(21)); // iş üç hafta çalışmadı

        Assert.Equal(2, await ArchiveAsync());
        Assert.Equal(0, await ArchiveAsync());

        await using var db = _test.CreateContext();
        var champions = await _test.CreateLeaderboard(db).GetChampionsAsync(winner, new PageQuery(), default);
        Assert.Equal(
            [(new DateOnly(2026, 12, 14), "Linus"), (new DateOnly(2026, 12, 7), "Ada")],
            champions.Items.Select(c => (c.WeekStartDate, c.DisplayName)));
    }

    [Fact]
    public async Task Concurrent_archivers_do_not_duplicate_or_fail()
    {
        await _test.PlayAsync(await _test.AddUserAsync());
        _test.Time.Advance(TimeSpan.FromDays(7));
        var counts = await Task.WhenAll(Enumerable.Range(0, 6).Select(_ => Task.Run(ArchiveAsync)));
        Assert.Equal(1, counts.Sum());
    }

    [Fact]
    public async Task Each_profession_has_its_own_questions_ranking_and_champion()
    {
        var designer = _test.AddProfession("Tasarımcı");
        var ada = await _test.AddUserAsync("Ada");
        var zoe = await _test.AddUserAsync("Zoe", designer);
        await _test.PlayAsync(ada);

        var match = await _test.StartAsync(zoe);
        _test.Time.Advance(TimeSpan.FromSeconds(60));
        var result = await _test.SubmitAsync(zoe, match.MatchId, await _test.AnswersAsync(match, correct: 2));
        Assert.Equal(1, result.WeeklyRank); // Ada'nın puanı daha yüksek ama başka meslekte

        await using var db = _test.CreateContext();
        var ids = match.Questions.Select(q => q.QuestionId).ToList();
        Assert.Equal(10, await db.Questions.CountAsync(q => ids.Contains(q.Id) && q.ProfessionId == designer));

        var service = _test.CreateLeaderboard(db);
        var weekly = await service.GetWeeklyAsync(zoe, new PageQuery(), default);
        Assert.Equal((1, "Zoe"), (weekly.Leaderboard.TotalCount, weekly.Leaderboard.Items.Single().DisplayName));

        _test.Time.Advance(TimeSpan.FromDays(7));
        Assert.Equal(2, await ArchiveAsync());
        Assert.Equal("Ada", (await service.GetChampionsAsync(ada, new PageQuery(), default)).Items.Single().DisplayName);
        Assert.Equal("Zoe", (await service.GetChampionsAsync(zoe, new PageQuery(), default)).Items.Single().DisplayName);
    }

    private async Task<int> ArchiveAsync()
    {
        await using var db = _test.CreateContext();
        return await _test.CreateArchiver(db).ArchiveCompletedWeeksAsync(default);
    }

    private static async Task AssertCode(string code, Func<Task> action) =>
        Assert.Equal(code, (await Assert.ThrowsAsync<AppException>(action)).Code);
}
