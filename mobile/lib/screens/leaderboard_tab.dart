import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/paged_list.dart';

class LeaderboardTab extends StatefulWidget {
  const LeaderboardTab({super.key, required this.api});

  final ApiClient api;

  @override
  State<LeaderboardTab> createState() => _LeaderboardTabState();
}

class _LeaderboardTabState extends State<LeaderboardTab> {
  Standing? _me;

  Future<Paged<LeaderboardEntry>> _fetch(int page) async {
    final result = await widget.api.weeklyLeaderboard(page);
    if (mounted) setState(() => _me = result.me);
    return result.page;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final myId = widget.api.session?.userId;
    return Column(
      children: [
        Expanded(
          child: PagedList<LeaderboardEntry>(
            fetch: _fetch,
            emptyText: 'Bu hafta henüz kimse oynamadı. İlk sırayı sen al.',
            itemBuilder: (context, entry) {
              final isMe = entry.userId == myId;
              return ListTile(
                tileColor: isMe ? theme.colorScheme.primaryContainer : null,
                leading: _Rank(entry.rank),
                title: Text(
                  isMe ? '${entry.displayName} (sen)' : entry.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: isMe ? FontWeight.w700 : FontWeight.w500),
                ),
                subtitle: Text('${entry.matchesPlayed} maç'),
                trailing: Text(
                  formatScore(entry.weeklyScore),
                  style: theme.textTheme.titleMedium?.copyWith(fontFeatures: tabular),
                ),
              );
            },
          ),
        ),
        if (_me case Standing(:final rank?, :final weeklyScore))
          Container(
            width: double.infinity,
            color: theme.colorScheme.surfaceContainerHigh,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Text(
              'Sıran: $rank. Puanın: ${formatScore(weeklyScore)}',
              style: theme.textTheme.titleSmall?.copyWith(fontFeatures: tabular),
            ),
          ),
      ],
    );
  }
}

class _Rank extends StatelessWidget {
  const _Rank(this.rank);

  final int rank;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 40),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: rank == 1 ? gold : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$rank',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontFeatures: tabular,
          color: rank == 1 ? const Color(0xFF10261E) : scheme.onSurface,
        ),
      ),
    );
  }
}
