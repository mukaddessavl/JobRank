using JobRank.Domain.Entities;
using JobRank.Domain.Enums;
using JobRank.Domain.Rules;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace JobRank.Infrastructure.Persistence.Configurations;

internal sealed class RefreshTokenConfiguration : IEntityTypeConfiguration<RefreshToken>
{
    public void Configure(EntityTypeBuilder<RefreshToken> builder)
    {
        builder.Property(t => t.TokenHash).HasMaxLength(64).IsUnicode(false);
        builder.HasIndex(t => t.TokenHash).IsUnique();
        builder.HasIndex(t => t.FamilyId);
        builder.HasOne(t => t.User).WithMany().HasForeignKey(t => t.UserId).OnDelete(DeleteBehavior.Cascade);
    }
}

internal sealed class ProfessionConfiguration : IEntityTypeConfiguration<Profession>
{
    public void Configure(EntityTypeBuilder<Profession> builder)
    {
        builder.Property(p => p.Name).HasMaxLength(60);
        builder.Property(p => p.LeaderTitle).HasMaxLength(80);
        builder.HasIndex(p => p.Name).IsUnique();
    }
}

internal sealed class QuestionConfiguration : IEntityTypeConfiguration<Question>
{
    public void Configure(EntityTypeBuilder<Question> builder)
    {
        builder.ToTable(t =>
        {
            t.HasCheckConstraint("CK_Questions_CorrectOption",
                $"[CorrectOption] BETWEEN 0 AND {MatchRules.OptionCount - 1}");
            t.HasCheckConstraint("CK_Questions_Difficulty", "[Difficulty] BETWEEN 1 AND 3");
        });
        builder.Property(q => q.Topic).HasMaxLength(60);
        builder.Property(q => q.Text).HasMaxLength(1000);
        builder.Property(q => q.OptionA).HasMaxLength(300);
        builder.Property(q => q.OptionB).HasMaxLength(300);
        builder.Property(q => q.OptionC).HasMaxLength(300);
        builder.Property(q => q.OptionD).HasMaxLength(300);
        builder.Property(q => q.Explanation).HasMaxLength(1000);
        builder.HasIndex(q => new { q.ProfessionId, q.IsActive, q.Difficulty });
        builder.HasOne(q => q.Profession).WithMany()
            .HasForeignKey(q => q.ProfessionId).OnDelete(DeleteBehavior.Restrict);
    }
}

internal sealed class MatchSessionConfiguration : IEntityTypeConfiguration<MatchSession>
{
    public void Configure(EntityTypeBuilder<MatchSession> builder)
    {
        builder.Property(m => m.Id).ValueGeneratedNever();
        builder.HasOne(m => m.User).WithMany().HasForeignKey(m => m.UserId).OnDelete(DeleteBehavior.Cascade);

        // Kullanıcı başına aynı anda en fazla bir açık maç.
        builder.HasIndex(m => m.UserId)
            .IsUnique()
            .HasFilter($"[Status] = {(int)MatchStatus.InProgress}")
            .HasDatabaseName("UX_MatchSessions_ActiveMatchPerUser");

        // Günlük limit eşzamanlı isteklerle aşılamaz.
        builder.HasIndex(m => new { m.UserId, m.PlayDate, m.DailySequence }).IsUnique();

        // Son maçların soruları için.
        builder.HasIndex(m => new { m.UserId, m.StartedAtUtc }).IsDescending(false, true);
    }
}

internal sealed class MatchQuestionConfiguration : IEntityTypeConfiguration<MatchQuestion>
{
    public void Configure(EntityTypeBuilder<MatchQuestion> builder)
    {
        builder.HasKey(q => new { q.MatchSessionId, q.QuestionId });
        builder.HasIndex(q => new { q.MatchSessionId, q.Order }).IsUnique();
        builder.HasOne(q => q.MatchSession).WithMany(m => m.Questions)
            .HasForeignKey(q => q.MatchSessionId).OnDelete(DeleteBehavior.Cascade);

        // Oynanmış soru silinemez; bunun yerine IsActive = false yapılır.
        builder.HasOne(q => q.Question).WithMany()
            .HasForeignKey(q => q.QuestionId).OnDelete(DeleteBehavior.Restrict);
    }
}

internal sealed class WeeklyLeaderboardConfiguration : IEntityTypeConfiguration<WeeklyLeaderboard>
{
    public void Configure(EntityTypeBuilder<WeeklyLeaderboard> builder)
    {
        builder.HasIndex(l => new { l.UserId, l.WeekStartDate }).IsUnique();

        // Sıralama sorgularının tamamı bu indeksten karşılanır.
        builder.HasIndex(l => new { l.WeekStartDate, l.ProfessionId, l.WeeklyScore, l.ScoreReachedAtUtc, l.Id })
            .IsDescending(false, false, true, false, false)
            .HasDatabaseName("IX_WeeklyLeaderboards_Ranking");

        builder.HasOne(l => l.Profession).WithMany()
            .HasForeignKey(l => l.ProfessionId).OnDelete(DeleteBehavior.Restrict);
        builder.HasOne(l => l.User).WithMany().HasForeignKey(l => l.UserId).OnDelete(DeleteBehavior.Cascade);
    }
}

internal sealed class WeeklyChampionConfiguration : IEntityTypeConfiguration<WeeklyChampion>
{
    public void Configure(EntityTypeBuilder<WeeklyChampion> builder)
    {
        // Arşivleme işinin idempotent olmasını veritabanı düzeyinde garanti eder.
        builder.HasIndex(c => new { c.WeekStartDate, c.ProfessionId }).IsUnique();
        builder.HasOne(c => c.Profession).WithMany()
            .HasForeignKey(c => c.ProfessionId).OnDelete(DeleteBehavior.Restrict);
        builder.HasOne(c => c.User).WithMany().HasForeignKey(c => c.UserId).OnDelete(DeleteBehavior.Restrict);
    }
}
