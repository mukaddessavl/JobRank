namespace JobRank.Domain.Entities;

public class Profession
{
    public int Id { get; set; }
    public required string Name { get; set; }

    /// <summary>Haftanın birincisinin başlığı, ör. "Haftanın Yazılım Mühendisi". Türkçe ekler isimden türetilemediği için ayrı girilir.</summary>
    public required string LeaderTitle { get; set; }

    /// <summary>Pasif meslek yeni seçimlere kapanır; mevcut kullanıcıları oynamaya devam eder.</summary>
    public bool IsActive { get; set; } = true;
}
