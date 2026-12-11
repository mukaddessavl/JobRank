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
                    Description = "Swagger'da login veya register çağırınca kendiliğinden dolar. Elle girersen yalnızca accessToken değerini, tırnaksız ve \"Bearer\" olmadan yapıştır."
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

    /// <summary>Giriş, kayıt veya yenileme başarılı olunca dönen access token'ı Swagger'a tanıtır; sayfa yenilense de korunur.</summary>
    public static void UseSwaggerUiWithAutoLogin(this WebApplication app) =>
        app.UseSwaggerUI(ui =>
        {
            ui.SwaggerEndpoint("/openapi/v1.json", "JobRank API");
            ui.EnablePersistAuthorization();
            ui.UseResponseInterceptor(
                "(response) => { " +
                "if (response.ok && /\\/api\\/auth\\/(login|register|refresh)$/.test(response.url)) { " +
                "window.ui.authActions.authorizeWithPersistOption({ " +
                BearerScheme + ": { name: '" + BearerScheme + "', schema: { type: 'http', scheme: 'bearer' }, " +
                "value: JSON.parse(response.text).accessToken } }); " +
                "} return response; }");
        });
}
