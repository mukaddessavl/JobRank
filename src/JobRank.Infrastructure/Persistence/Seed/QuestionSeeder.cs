using System.Text.Json;
using System.Text.Json.Serialization;
using JobRank.Domain.Entities;
using JobRank.Domain.Enums;
using Microsoft.EntityFrameworkCore;

namespace JobRank.Infrastructure.Persistence.Seed;

/// <summary>"dotnet ef database update" sırasında, soru tablosu boşsa başlangıç havuzunu ekler.</summary>
public static class QuestionSeeder
{
    private const string ResourceName = "JobRank.Infrastructure.Persistence.Seed.questions.json";

    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web)
    {
        Converters = { new JsonStringEnumConverter() }
    };

    public static DbContextOptionsBuilder UseQuestionSeeding(this DbContextOptionsBuilder builder) =>
        builder
            .UseSeeding((context, _) =>
            {
                if (!context.Set<Question>().Any())
                {
                    context.Set<Question>().AddRange(Load());
                    context.SaveChanges();
                }
            })
            .UseAsyncSeeding(async (context, _, ct) =>
            {
                if (!await context.Set<Question>().AnyAsync(ct))
                {
                    context.Set<Question>().AddRange(Load());
                    await context.SaveChangesAsync(ct);
                }
            });

    public static IReadOnlyList<Question> Load()
    {
        using var stream = typeof(QuestionSeeder).Assembly.GetManifestResourceStream(ResourceName)
            ?? throw new InvalidOperationException($"Gömülü kaynak bulunamadı: {ResourceName}");

        return JsonSerializer.Deserialize<List<SeedQuestion>>(stream, JsonOptions)!
            .Select(q => new Question
            {
                Category = q.Category,
                Difficulty = q.Difficulty,
                Text = q.Text,
                OptionA = q.Options[0],
                OptionB = q.Options[1],
                OptionC = q.Options[2],
                OptionD = q.Options[3],
                CorrectOption = q.CorrectOption,
                Explanation = q.Explanation
            })
            .ToList();
    }

    private sealed record SeedQuestion(
        QuestionCategory Category,
        Difficulty Difficulty,
        string Text,
        string[] Options,
        int CorrectOption,
        string Explanation);
}
