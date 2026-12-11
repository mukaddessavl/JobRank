using JobRank.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Microsoft.EntityFrameworkCore.Infrastructure;

namespace JobRank.Application.Common;

public interface IAppDbContext
{
    DbSet<User> Users { get; }
    DbSet<RefreshToken> RefreshTokens { get; }
    DbSet<Profession> Professions { get; }
    DbSet<Question> Questions { get; }
    DbSet<MatchSession> MatchSessions { get; }
    DbSet<MatchQuestion> MatchQuestions { get; }
    DbSet<WeeklyLeaderboard> WeeklyLeaderboards { get; }
    DbSet<WeeklyChampion> WeeklyChampions { get; }

    DatabaseFacade Database { get; }
    ChangeTracker ChangeTracker { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
