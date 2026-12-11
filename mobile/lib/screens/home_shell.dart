import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import 'champions_tab.dart';
import 'home_tab.dart';
import 'leaderboard_tab.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.api});

  final ApiClient api;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Çıkış yapılsın mı?'),
        content: const Text('Puanların hesabında kalır.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Vazgeç')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Çıkış yap')),
        ],
      ),
    );
    if (confirmed ?? false) await widget.api.logout();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(const ['JobRank', 'Haftalık sıralama', 'Şampiyonlar'][_tab]),
      actions: [
        IconButton(tooltip: 'Çıkış yap', icon: const Icon(Icons.logout), onPressed: _confirmLogout),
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
