using Microsoft.AspNetCore.Authorization;
using Microsoft.OpenApi;

namespace JobRank.Api.Setup;

public static class OpenApiSetup
{
    private const string BearerScheme = "Bearer";

    /// <summary>OpenAPI belgesine JWT şemasını ekler; Swagger'daki "Authorize" düğmesi bunu kullanır.</summary>
    public static IServiceCollection AddOpenApiWithJwt(this IServiceCollection services) =>
        services.AddOpenApi(options =>
        {
            options.AddDocumentTransformer((document, _, _) =>
            {
                document.Info.Title = "JobRank API";
                document.Components ??= new OpenApiComponents();
                document.Components.SecuritySchemes ??= new Dictionary<string, IOpenApiSecurityScheme>();
                document.Components.SecuritySchemes[BearerScheme] = new OpenApiSecurityScheme
                {
                    Type = SecuritySchemeType.Http,
                    Scheme = "bearer",
                    BearerFormat = "JWT",
                    Description = "Kayıt veya giriş yanıtındaki accessToken değerini yapıştır. Başına \"Bearer\" yazma."
                };
                return Task.CompletedTask;
            });

            options.AddOperationTransformer((operation, context, _) =>
            {
                if (!context.Description.ActionDescriptor.EndpointMetadata.OfType<IAllowAnonymous>().Any())
                {
                    operation.Security =
                    [
                        new OpenApiSecurityRequirement
                        {
                            [new OpenApiSecuritySchemeReference(BearerScheme, context.Document)] = []
                        }
                    ];
                }

                return Task.CompletedTask;
            });
        });
}
