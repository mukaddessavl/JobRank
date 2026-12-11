import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../admin/admin_entry.dart';
import '../api/api_client.dart';
import '../api/models.dart';
import '../widgets/arena.dart';
import '../widgets/logout.dart';
import 'champions_tab.dart';
import 'home_tab.dart';
import 'leaderboard_tab.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.api, required this.session});

  final ApiClient api;
  final AuthSession session;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Row(
        children: [
          if (_tab == 0) ...[const JobRankMark(size: 24), const SizedBox(width: 10)],
          Text(const ['JobRank', 'Haftalık sıralama', 'Şampiyonlar'][_tab]),
        ],
      ),
      actions: [
        AdminButton(api: widget.api, role: widget.session.role),
        LogoutButton(api: widget.api),
      ],
    ),
    // Sekme her açıldığında güncel veri yüklenir.
    body: AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.expand, children: [...previous, ?current]),
      child: KeyedSubtree(
        key: ValueKey(_tab),
        child: switch (_tab) {
          0 => HomeTab(api: widget.api),
          1 => LeaderboardTab(api: widget.api),
          _ => ChampionsTab(api: widget.api),
        },
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (index) {
        HapticFeedback.selectionClick();
        setState(() => _tab = index);
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Ana sayfa',
        ),
        NavigationDestination(
          icon: Icon(Icons.leaderboard_outlined),
          selectedIcon: Icon(Icons.leaderboard_rounded),
          label: 'Sıralama',
        ),
        NavigationDestination(
          icon: Icon(Icons.emoji_events_outlined),
          selectedIcon: Icon(Icons.emoji_events_rounded),
          label: 'Şampiyonlar',
        ),
      ],
    ),
  );
}
