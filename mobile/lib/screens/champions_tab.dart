import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/arena.dart';
import '../widgets/paged_list.dart';

class ChampionsTab extends StatelessWidget {
  const ChampionsTab({super.key, required this.api});

  final ApiClient api;

  @override
  Widget build(BuildContext context) => PagedList<Champion>(
    fetch: api.champions,
    emptyText: 'İlk şampiyon bu hafta bitince burada görünecek.',
    headerCount: 1,
    header: (context, latest) => _LatestChampion(latest.single),
    itemBuilder: (context, champion) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Avatar(champion.displayName, ring: gold),
      title: Text(
        champion.displayName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(formatWeek(champion.weekStart)),
      trailing: Text(
        formatScore(champion.weeklyScore),
        style: scoreStyle.copyWith(
          fontSize: 22,
          fontFeatures: tabular,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    ),
  );
}

class _LatestChampion extends StatelessWidget {
  const _LatestChampion(this.champion);

  final Champion champion;

  @override
  Widget build(BuildContext context) => Arena(
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Row(
            children: [
              Avatar(champion.displayName, size: 88, ring: gold),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Son şampiyon',
                      style: TextStyle(color: gold, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      champion.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: scoreStyle.copyWith(fontSize: 30, color: onPine),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatScore(champion.weeklyScore)} puan\n${formatWeek(champion.weekStart)}',
                      style: const TextStyle(color: onPineMuted, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SheetEdge(),
      ],
    ),
  );
}
