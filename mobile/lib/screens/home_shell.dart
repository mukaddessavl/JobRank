import 'package:material_ui/material_ui.dart';

import '../admin/admin_entry.dart';
import '../api/api_client.dart';
import '../api/models.dart';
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
      title: Text(const ['JobRank', 'Haftalık sıralama', 'Şampiyonlar'][_tab]),
      actions: [
        AdminButton(api: widget.api, role: widget.session.role),
        LogoutButton(api: widget.api),
      ],
    ),
    // Sekme her açıldığında güncel veri yüklenir.
    body: switch (_tab) {
      0 => HomeTab(api: widget.api),
      1 => LeaderboardTab(api: widget.api),
      _ => ChampionsTab(api: widget.api),
    },
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (index) => setState(() => _tab = index),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Ana sayfa',
        ),
        NavigationDestination(
          icon: Icon(Icons.leaderboard_outlined),
          selectedIcon: Icon(Icons.leaderboard),
          label: 'Sıralama',
        ),
        NavigationDestination(
          icon: Icon(Icons.emoji_events_outlined),
          selectedIcon: Icon(Icons.emoji_events),
          label: 'Şampiyonlar',
        ),
      ],
    ),
  );
}
