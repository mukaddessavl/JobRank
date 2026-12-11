namespace JobRank.Application.Common;

public enum ErrorKind
{
    Validation,
    Unauthorized,
    Forbidden,
    NotFound,
    Conflict,
    Unavailable
}

/// <summary>İstemciye güvenle gösterilebilecek, beklenen bir iş kuralı hatası.</summary>
public sealed class AppException(ErrorKind kind, string code, string message) : Exception(message)
{
    public ErrorKind Kind { get; } = kind;

    /// <summary>İstemcinin metne bakmadan ayırt edebileceği sabit kod.</summary>
    public string Code { get; } = code;
}
