using System.Text.Json;
using System.Text.Json.Serialization;
using JobRank.Domain.Entities;
using JobRank.Domain.Enums;

namespace JobRank.Tests;

internal static class TestQuestions
{
    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web)
    {
        Converters = { new JsonStringEnumConverter() }
    };

    private sealed record Row(
        string Topic, Difficulty Difficulty, string Text, string[] Options, int CorrectOption, string Explanation);

    public static List<Question> Load(Profession profession)
    {
        using var stream = typeof(TestQuestions).Assembly.GetManifestResourceStream("JobRank.Tests.questions.json")!;
        return JsonSerializer.Deserialize<List<Row>>(stream, Json)!.Select(r => new Question
        {
            Profession = profession, Topic = r.Topic, Difficulty = r.Difficulty, Text = r.Text,
            OptionA = r.Options[0], OptionB = r.Options[1], OptionC = r.Options[2], OptionD = r.Options[3],
            CorrectOption = r.CorrectOption, Explanation = r.Explanation
        }).ToList();
    }
}
