using Microsoft.Extensions.Options;

namespace JobRank.Application.Common;

/// <summary>Gün ve hafta hesaplarının tek kaynağı. Zaman damgaları UTC, takvim günleri oyunun saat dilimindedir.</summary>
public sealed class GameCalendar(TimeProvider timeProvider, IOptions<GameOptions> options)
{
    private readonly TimeZoneInfo _timeZone = TimeZoneInfo.FindSystemTimeZoneById(options.Value.TimeZoneId);

    public DateTime UtcNow => timeProvider.GetUtcNow().UtcDateTime;

    public DateOnly CurrentWeekStart => WeekStartOf(UtcNow);

    public DateOnly LocalDateOf(DateTime utc) =>
        DateOnly.FromDateTime(TimeZoneInfo.ConvertTimeFromUtc(utc, _timeZone));

    public DateOnly WeekStartOf(DateTime utc)
    {
        var date = LocalDateOf(utc);
        return date.AddDays(-(((int)date.DayOfWeek + 6) % 7)); // Pazartesi = 0 ... Pazar = 6
    }
}
