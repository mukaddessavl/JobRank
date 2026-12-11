using JobRank.Application.Auth;
using JobRank.Application.Common;
using JobRank.Domain.Entities;
using JobRank.Infrastructure.Auth;
using JobRank.Infrastructure.BackgroundJobs;
using JobRank.Infrastructure.Persistence;
using JobRank.Infrastructure.Persistence.Seed;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace JobRank.Infrastructure;

public static class DependencyInjection
{
    public static IServiceCollection AddInfrastructure(this IServiceCollection services, IConfiguration configuration)
    {
        services.AddOptions<GameOptions>()
            .Bind(configuration.GetSection(GameOptions.SectionName)).ValidateDataAnnotations().ValidateOnStart();
        services.AddOptions<JwtOptions>()
            .Bind(configuration.GetSection(JwtOptions.SectionName)).ValidateDataAnnotations().ValidateOnStart();

        services.AddDbContext<AppDbContext>(db => db
            .UseSqlServer(configuration.GetConnectionString("Default") is { Length: > 0 } connection
                ? connection
                : throw new InvalidOperationException("ConnectionStrings:Default ayarlanmamış. Kurulum için README.md'ye bak."))
            .UseQuestionSeeding());
        services.AddScoped<IAppDbContext>(sp => sp.GetRequiredService<AppDbContext>());

        services
            .AddIdentityCore<User>(identity =>
            {
                identity.User.RequireUniqueEmail = true;
                identity.Password.RequiredLength = 8;
                identity.Password.RequireNonAlphanumeric = false;
                identity.Lockout.MaxFailedAccessAttempts = 5;
                identity.Lockout.DefaultLockoutTimeSpan = TimeSpan.FromMinutes(10);
            })
            .AddEntityFrameworkStores<AppDbContext>();

        services.AddScoped<IAuthService, AuthService>();
        services.AddHostedService<WeeklyChampionJob>();
        return services;
    }
}
