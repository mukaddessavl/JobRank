using System.Threading.RateLimiting;
using Microsoft.AspNetCore.RateLimiting;

namespace JobRank.Api.Setup;

public static class AuthRateLimiting
{
    public const string PolicyName = "auth";

    /// <summary>Parola denemelerini IP başına sınırlar. Ters proxy arkasında ForwardedHeaders ayarlanmalıdır.</summary>
    public static IServiceCollection AddAuthRateLimiting(this IServiceCollection services, IConfiguration configuration)
    {
        var permitsPerMinute = configuration.GetValue("RateLimiting:AuthPermitsPerMinute", 20);

        return services.AddRateLimiter(limiter =>
        {
            limiter.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
            limiter.AddPolicy(PolicyName, context => RateLimitPartition.GetFixedWindowLimiter(
                context.Connection.RemoteIpAddress?.ToString() ?? "unknown",
                _ => new FixedWindowRateLimiterOptions
                {
                    PermitLimit = permitsPerMinute,
                    Window = TimeSpan.FromMinutes(1)
                }));
        });
    }
}
