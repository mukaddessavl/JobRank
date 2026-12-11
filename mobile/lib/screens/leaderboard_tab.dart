import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/arena.dart';
import '../widgets/motion.dart';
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
            headerCount: 3,
            header: (context, top) => _Podium(top: top, myId: myId),
            itemBuilder: (context, entry) {
              final isMe = entry.userId == myId;
              return ListTile(
                tileColor: isMe ? theme.colorScheme.primaryContainer : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 34,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${entry.rank}',
                          style: scoreStyle.copyWith(fontSize: 22, fontFeatures: tabular),
                        ),
                      ),
                    ),
                    Avatar(entry.displayName, size: 42),
                  ],
                ),
                title: Text(
                  isMe ? '${entry.displayName} (sen)' : entry.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text('${entry.matchesPlayed} maç'),
                trailing: Text(
                  formatScore(entry.weeklyScore),
                  style: scoreStyle.copyWith(
                    fontSize: 22,
                    fontFeatures: tabular,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              );
            },
          ),
        ),
        // İlk üçteki kullanıcı kendini zaten kürsüde görür.
        if (_me case Standing(:final rank?, :final weeklyScore) when rank > 3)
          ColoredBox(
            color: pine,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Sıran: $rank.',
                      style: scoreStyle.copyWith(fontSize: 20, color: onPine),
                    ),
                  ),
                  Text(
                    '${formatScore(weeklyScore)} puan',
                    style: scoreStyle.copyWith(fontSize: 20, color: mint, fontFeatures: tabular),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// İlk üç: 2, 1, 3 düzeninde yükselen kürsü.
class _Podium extends StatelessWidget {
  const _Podium({required this.top, required this.myId});

  final List<LeaderboardEntry> top;
  final String? myId;

  @override
  Widget build(BuildContext context) => Arena(
    focus: Alignment.topCenter,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 8,
            children: [
              for (final place in const [1, 0, 2])
                Expanded(
                  child: place < top.length
                      ? _Step(entry: top[place], place: place, isMe: top[place].userId == myId)
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
        const SheetEdge(),
      ],
    ),
  );
}

class _Step extends StatelessWidget {
  const _Step({required this.entry, required this.place, required this.isMe});

  final LeaderboardEntry entry;

  /// 0 birinci.
  final int place;
  final bool isMe;

  static const _heights = [124.0, 92.0, 70.0];
  static const _colors = [gold, Color(0xFFC7DBD3), Color(0xFFE0A07A)];

  @override
  Widget build(BuildContext context) {
    final color = _colors[place];
    return MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Avatar(entry.displayName, size: place == 0 ? 76 : 58, ring: color),
          const SizedBox(height: 8),
          Text(
            isMe ? '${entry.displayName} (sen)' : entry.displayName,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, color: onPine, height: 1.2),
          ),
          const SizedBox(height: 4),
          CountUp(
            entry.weeklyScore,
            style: scoreStyle.copyWith(fontSize: 21, color: color, fontFeatures: tabular),
          ),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            // Üçüncüden birinciye doğru yükselir.
            duration: motionOff(context)
                ? Duration.zero
                : Duration(milliseconds: 900 - place * 180),
            curve: Curves.easeOutBack,
            builder: (context, t, child) => Container(
              height: _heights[place] * t,
              width: double.infinity,
              alignment: Alignment.topCenter,
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: child,
            ),
            child: OverflowBox(
              maxHeight: double.infinity,
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  '${entry.rank}',
                  textScaler: TextScaler.noScaling,
                  style: scoreStyle.copyWith(fontSize: 42, color: pine),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
