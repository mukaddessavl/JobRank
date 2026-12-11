using JobRank.Application.Common;
using JobRank.Application.Leaderboards;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace JobRank.Infrastructure.BackgroundJobs;

/// <summary>Açılışta ve ardından belirli aralıklarla eksik hafta şampiyonlarını arşivler.</summary>
internal sealed class WeeklyChampionJob(
    IServiceScopeFactory scopeFactory,
    IOptions<GameOptions> options,
    ILogger<WeeklyChampionJob> logger) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        using var timer = new PeriodicTimer(TimeSpan.FromMinutes(options.Value.ArchiveIntervalMinutes));

        try
        {
            do
            {
                await RunOnceAsync(stoppingToken);
            }
            while (await timer.WaitForNextTickAsync(stoppingToken));
        }
        catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
        {
            // Uygulama kapanıyor.
        }
    }

    private async Task RunOnceAsync(CancellationToken ct)
    {
        try
        {
            await using var scope = scopeFactory.CreateAsyncScope();
            await scope.ServiceProvider.GetRequiredService<IWeeklyChampionArchiver>().ArchiveCompletedWeeksAsync(ct);
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            // Geçici bir veritabanı hatası uygulamayı durdurmamalı; sonraki turda yeniden denenir.
            logger.LogError(ex, "Haftalık şampiyon arşivleme başarısız oldu, yeniden denenecek.");
        }
    }
}
