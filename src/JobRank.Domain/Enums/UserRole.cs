namespace JobRank.Domain.Enums;

public enum UserRole
{
    Player = 0,

    /// <summary>Yalnızca kendi mesleğinin sorularını yönetir.</summary>
    Admin = 1,

    /// <summary>Ayrıca meslekleri ve adminleri yönetir. Yalnızca sunucudaki komutla atanır.</summary>
    SuperAdmin = 2
}
