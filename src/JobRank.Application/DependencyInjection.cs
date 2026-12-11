using JobRank.Application.Common;
using JobRank.Application.Home;
using JobRank.Application.Leaderboards;
using JobRank.Application.Matches;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;

namespace JobRank.Application;

public static class DependencyInjection
{
    public static IServiceCollection AddApplication(this IServiceCollection services)
    {
        services.TryAddSingleton(TimeProvider.System);
        services.AddSingleton<GameCalendar>();
        services.AddSingleton<IScoreCalculator, ScoreCalculator>();

        services.AddScoped<IQuestionSelector, QuestionSelector>();
        services.AddScoped<IMatchService, MatchService>();
        services.AddScoped<ILeaderboardService, LeaderboardService>();
        services.AddScoped<IWeeklyChampionArchiver, WeeklyChampionArchiver>();
        services.AddScoped<IHomeService, HomeService>();
        return services;
    }
}
