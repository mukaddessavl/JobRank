import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/paged_list.dart';

class ChampionsTab extends StatelessWidget {
  const ChampionsTab({super.key, required this.api});

  final ApiClient api;

  @override
  Widget build(BuildContext context) => PagedList<Champion>(
    fetch: api.champions,
    emptyText: 'İlk şampiyon bu hafta bitince burada görünecek.',
    itemBuilder: (context, champion) => ListTile(
      leading: const Icon(Icons.emoji_events, color: gold, size: 32),
      title: Text(
        champion.displayName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(formatWeek(champion.weekStart)),
      trailing: Text(
        formatScore(champion.weeklyScore),
        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontFeatures: tabular),
      ),
    ),
  );
}
