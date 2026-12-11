using System.ComponentModel.DataAnnotations;

namespace JobRank.Application.Common;

public sealed class GameOptions
{
    public const string SectionName = "Game";

    [Required]
    public string TimeZoneId { get; set; } = "Europe/Istanbul";

    /// <summary>Bir günde başlatılabilecek maç sayısı. Yarıda bırakılan maçlar da sayılır.</summary>
    [Range(1, 1000)]
    public int DailyMatchLimit { get; set; } = 5;

    /// <summary>Soruları öncelikli olarak hariç tutulan son maç sayısı.</summary>
    [Range(0, 50)]
    public int RecentMatchesToExclude { get; set; } = 3;

    /// <summary>Soru geçişleri ve ağ gecikmesi için 10 x 20 saniyeye eklenen pay.</summary>
    [Range(0, 600)]
    public int MatchGraceSeconds { get; set; } = 60;

    /// <summary>Bildirilen toplam süre, sunucunun ölçtüğü süreyi en fazla bu kadar aşabilir.</summary>
    [Range(0, 30)]
    public int TimingToleranceSeconds { get; set; } = 2;

    /// <summary>Hafta bitiminde commit'i süren maçlar için şampiyon arşivlenmeden önce beklenen süre.</summary>
    [Range(1, 1440)]
    public int ArchiveDelayMinutes { get; set; } = 5;

    [Range(1, 1440)]
    public int ArchiveIntervalMinutes { get; set; } = 15;
}
