import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../format.dart';
import '../theme.dart';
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
          builder: (_) => MatchScreen(api: widget.api, match: match),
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
    if (showcase == null) return const Center(child: CircularProgressIndicator());

    final theme = Theme.of(context);
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  widget.api.session?.profession?.name ?? '',
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  formatWeek(showcase.weekStart),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                _LeaderCard(
                  title: showcase.leaderTitle,
                  leader: showcase.leader,
                  isMe: showcase.leader?.userId == widget.api.session?.userId,
                ),
                const SizedBox(height: 32),
                Text('Bu hafta sen', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                _MyStanding(showcase.me),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: FilledButton(
              onPressed: _starting ? null : _start,
              child: Text(_starting ? 'Sorular hazırlanıyor…' : 'Maça başla'),
            ),
          ),
        ),
      ],
    );
  }
}

class _LeaderCard extends StatelessWidget {
  const _LeaderCard({required this.title, required this.leader, required this.isMe});

  final String title;
  final LeaderboardEntry? leader;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const ink = Color(0xFF10261E);
    final text = theme.textTheme.apply(bodyColor: ink, displayColor: ink);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: leader == null ? theme.colorScheme.surfaceContainerHighest : gold,
        borderRadius: BorderRadius.circular(20),
      ),
      child: leader == null
          ? Text(
              '$title henüz belli değil. İlk puanı alan öne geçer.',
              style: theme.textTheme.titleMedium,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleSmall),
                const SizedBox(height: 12),
                Text(
                  leader!.displayName,
                  style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatScore(leader!.weeklyScore)} puan, ${leader!.matchesPlayed} maç'
                  '${isMe ? '. Zirvedesin!' : ''}',
                  style: text.titleMedium?.copyWith(fontFeatures: tabular),
                ),
              ],
            ),
    );
  }
}

class _MyStanding extends StatelessWidget {
  const _MyStanding(this.me);

  final Standing me;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (me.rank == null) {
      return Text(
        'Henüz maç tamamlamadın. İlk maçınla sıralamaya girersin.',
        style: theme.textTheme.bodyLarge,
      );
    }

    Widget figure(String value, String label) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            child: Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: tabular,
              ),
            ),
          ),
          Text(label, style: theme.textTheme.bodyMedium),
        ],
      ),
    );

    return Row(
      children: [
        figure('${me.rank}.', 'sıra'),
        figure(formatScore(me.weeklyScore), 'puan'),
        figure('${me.matchesPlayed}', 'maç'),
      ],
    );
  }
}
