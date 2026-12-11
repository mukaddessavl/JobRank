import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/arena.dart';
import '../widgets/ledge_button.dart';
import '../widgets/motion.dart';
import '../widgets/status_views.dart';
import 'match_screen.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key, required this.api});

  final ApiClient api;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  Showcase? _showcase;
  ApiException? _error;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_error != null) setState(() => _error = null);
    unawaited(_refreshAccount());
    try {
      final showcase = await widget.api.showcase();
      if (mounted) setState(() => _showcase = showcase);
    } on ApiException catch (e) {
      if (!mounted) return;
      // Eldeki veri ekranda kalsın; yalnızca ilk yüklemede tam sayfa hata göster.
      _showcase == null ? setState(() => _error = e) : showError(context, e);
    }
  }

  /// Yeni verilen admin yetkisi yeniden giriş yapmadan görünsün. Hatasını ana istek gösterir.
  Future<void> _refreshAccount() async {
    try {
      await widget.api.refreshAccount();
    } on ApiException {
      return;
    }
  }

  Future<void> _start() async {
    setState(() => _starting = true);
    try {
      final match = await widget.api.startMatch();
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => MatchScreen(
            api: widget.api,
            match: match,
            onPlayAgain: () {
              if (mounted) _start();
            },
          ),
        ),
      );
      if (mounted) await _load();
    } on ApiException catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error case final error?) return ErrorRetry(error: error, onRetry: _load);
    final showcase = _showcase;
    if (showcase == null) return const Skeleton(rows: 4);

    final session = widget.api.session;
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              children: [
                Arena(
                  focus: const Alignment(0, -0.1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        child: _Champion(
                          key: ValueKey(showcase.leader?.userId),
                          profession: session?.profession?.name ?? '',
                          title: showcase.leaderTitle,
                          leader: showcase.leader,
                          isMe: showcase.leader?.userId == session?.userId,
                        ),
                      ),
                      const SheetEdge(),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: _MyWeek(showcase),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: LedgeButton(
            label: _starting ? 'Sorular hazırlanıyor…' : 'Maça başla',
            icon: _starting ? null : Icons.bolt_rounded,
            onTap: _starting ? null : _start,
          ),
        ),
      ],
    );
  }
}

class _Champion extends StatelessWidget {
  const _Champion({
    super.key,
    required this.profession,
    required this.title,
    required this.leader,
    required this.isMe,
  });

  final String profession;
  final String title;
  final LeaderboardEntry? leader;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final leader = this.leader;
    return Column(
      children: [
        Text(
          profession,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: onPineMuted),
        ),
        const SizedBox(height: 28),
        _Medal(name: leader?.displayName),
        const SizedBox(height: 28),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: leader == null ? onPine : gold,
          ),
        ),
        const SizedBox(height: 4),
        if (leader == null)
          const Text(
            'Koltuk boş. İlk puanı alan öne geçer.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: onPineMuted),
          )
        else ...[
          Text(
            leader.displayName,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: scoreStyle.copyWith(fontSize: 38, color: onPine),
          ),
          const SizedBox(height: 6),
          Text(
            '${formatScore(leader.weeklyScore)} puan, ${leader.matchesPlayed} maç'
            '${isMe ? '. Zirvedesin!' : ''}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: onPineMuted, fontFeatures: tabular),
          ),
        ],
      ],
    );
  }
}

/// Arkasında ışınlar açılan birinci madalyonu. Koltuk boşsa sönük kupa.
class _Medal extends StatelessWidget {
  const _Medal({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: motionOff(context) ? Duration.zero : const Duration(milliseconds: 1600),
    builder: (context, t, child) {
      final pop = Curves.elasticOut.transform((t / 0.7).clamp(0.0, 1.0));
      return CustomPaint(
        painter: name == null ? null : _RaysPainter(Curves.easeOutCubic.transform(t)),
        child: Transform.scale(scale: 0.5 + 0.5 * pop, child: child),
      );
    },
    child: SizedBox.square(
      dimension: 128,
      child: Center(
        child: name == null
            ? Container(
                width: 104,
                height: 104,
                decoration: const BoxDecoration(color: pineRaised, shape: BoxShape.circle),
                child: const Icon(Icons.emoji_events_rounded, size: 52, color: onPineMuted),
              )
            : Stack(
                clipBehavior: Clip.none,
                children: [
                  Avatar(name!, size: 108, ring: gold),
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: const BoxDecoration(color: gold, shape: BoxShape.circle),
                      child: const Icon(Icons.emoji_events_rounded, size: 24, color: pine),
                    ),
                  ),
                ],
              ),
      ),
    ),
  );
}

class _RaysPainter extends CustomPainter {
  const _RaysPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()
      ..color = gold.withValues(alpha: 0.75 * t)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 16; i++) {
      final angle = i * pi / 8 + (1 - t) * 1.4;
      final length = i.isEven ? 14.0 : 7.0;
      final from = center + Offset.fromDirection(angle, 66);
      canvas.drawLine(from, from + Offset.fromDirection(angle, length * t), paint);
    }
  }

  @override
  bool shouldRepaint(_RaysPainter oldDelegate) => oldDelegate.t != t;
}

class _MyWeek extends StatelessWidget {
  const _MyWeek(this.showcase);

  final Showcase showcase;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final me = showcase.me;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Bu hafta sen', style: theme.textTheme.headlineSmall)),
            Icon(Icons.schedule_rounded, size: 18, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 4),
            Text(
              '${formatWeekLeft(showcase.weekStart, DateTime.now().toUtc())} kaldı',
              semanticsLabel:
                  'Haftanın bitmesine ${formatWeekLeft(showcase.weekStart, DateTime.now().toUtc())}',
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (me.rank == null)
          Reveal(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Henüz maç tamamlamadın. İlk maçınla sıralamaya girersin.',
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            ),
          )
        else ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                _Figure(order: 0, value: '${me.rank}.', label: 'sıra'),
                _Figure(order: 1, flex: 3, value: formatScore(me.weeklyScore), label: 'puan'),
                _Figure(order: 2, value: '${me.matchesPlayed}', label: 'maç'),
              ],
            ),
          ),
          if (showcase.leader case final leader? when leader.weeklyScore > me.weeklyScore) ...[
            const SizedBox(height: 10),
            Reveal(
              order: 3,
              child: _Chase(mine: me.weeklyScore, target: leader.weeklyScore),
            ),
          ],
        ],
      ],
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.order, required this.value, required this.label, this.flex = 2});

  final int order;
  final int flex;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    flex: flex,
    child: Reveal(
      order: order,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                child: Text(value, style: scoreStyle.copyWith(fontSize: 34, fontFeatures: tabular)),
              ),
              Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Lidere kalan puan.
class _Chase extends StatelessWidget {
  const _Chase({required this.mine, required this.target});

  final int mine;
  final int target;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Zirveye ${formatScore(target - mine)} puan kaldı',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: mine / target),
              duration: motionOff(context) ? Duration.zero : const Duration(milliseconds: 1100),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => ExcludeSemantics(
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 12,
                  color: theme.colorScheme.primary,
                  backgroundColor: theme.colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
