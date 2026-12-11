using System.Text.Json.Serialization;
using JobRank.Api.Setup;
using JobRank.Application;
using JobRank.Application.Admin;
using JobRank.Infrastructure;

DotEnv.Load();

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddApplication();
builder.Services.AddInfrastructure(builder.Configuration);
builder.Services.AddJwtAuthentication();
builder.Services.AddAuthRateLimiting(builder.Configuration);

builder.Services.AddControllers().AddJsonOptions(json =>
    json.JsonSerializerOptions.Converters.Add(new JsonStringEnumConverter()));
builder.Services.AddProblemDetails();
builder.Services.AddExceptionHandler<AppExceptionHandler>();
builder.Services.AddOpenApiWithJwt();

var app = builder.Build();

// dotnet run --project src/JobRank.Api -- super-admin ornek@eposta.com
if (args is ["super-admin", var email])
{
    await using var scope = app.Services.CreateAsyncScope();
    var promoted = await scope.ServiceProvider.GetRequiredService<IUserAdminService>()
        .PromoteToSuperAdminAsync(email, CancellationToken.None);
    Console.WriteLine(promoted
        ? $"{email} artık süper admin."
        : $"{email} adresiyle kayıtlı hesap bulunamadı. Önce uygulamadan kayıt ol.");
    Environment.ExitCode = promoted ? 0 : 1;
    return;
}

app.UseExceptionHandler();
app.UseStatusCodePages();

if (app.Environment.IsDevelopment())
{
    app.MapOpenApi().AllowAnonymous();
    app.UseSwaggerUiWithAutoLogin();
}
else
{
    app.UseHsts();
    app.UseHttpsRedirection();
}

app.UseAuthentication();
app.UseAuthorization();
app.UseRateLimiter();

app.MapControllers();

app.Run();
