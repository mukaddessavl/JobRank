using System.ComponentModel.DataAnnotations;

namespace JobRank.Application.Admin;

/// <param name="IsActive">Boş gövde kaydı yanlışlıkla pasife almasın diye zorunlu.</param>
public sealed record SetActiveRequest([Required] bool? IsActive);
