import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../theme.dart';
import '../widgets/motion.dart';
import 'professions_screen.dart';
import 'questions_screen.dart';
import 'users_screen.dart';

/// Oyunculara hiçbir şey göstermez. Yetkiyi asıl denetleyen sunucudur.
class AdminButton extends StatelessWidget {
  const AdminButton({super.key, required this.api, required this.role, this.onReturn});

  final ApiClient api;
  final UserRole role;
  final VoidCallback? onReturn;

  @override
  Widget build(BuildContext context) => role == UserRole.player
      ? const SizedBox.shrink()
      : IconButton(
          tooltip: 'Yönetim',
          icon: const Icon(Icons.admin_panel_settings_outlined),
          onPressed: () async {
            await _open(
              context,
              role == UserRole.superAdmin ? _AdminMenu(api: api) : QuestionsScreen(api: api),
            );
            onReturn?.call();
          },
        );
}

Future<void> _open(BuildContext context, Widget screen) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

class _AdminMenu extends StatelessWidget {
  const _AdminMenu({required this.api});

  final ApiClient api;

  @override
  Widget build(BuildContext context) {
    final profession = api.session?.profession;
    return Scaffold(
      appBar: AppBar(title: const Text('Yönetim')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _MenuCard(
            order: 0,
            icon: Icons.work_rounded,
            color: mint,
            title: 'Meslekler',
            subtitle: 'Ekle, düzenle, pasife al',
            onTap: () => _open(context, ProfessionsScreen(api: api)),
          ),
          _MenuCard(
            order: 1,
            icon: Icons.quiz_rounded,
            color: gold,
            title: 'Sorular',
            subtitle: profession?.name ?? 'Önce kendi mesleğini seçmelisin',
            onTap: profession == null ? null : () => _open(context, QuestionsScreen(api: api)),
          ),
          _MenuCard(
            order: 2,
            icon: Icons.group_rounded,
            color: coral,
            title: 'Adminler',
            subtitle: 'Kullanıcılara kendi mesleğinde soru yetkisi ver',
            onTap: () => _open(context, UsersScreen(api: api)),
          ),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.order,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final int order;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Reveal(
      order: order,
      child: Card(
        child: ListTile(
          enabled: onTap != null,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          leading: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: onTap == null ? Theme.of(context).colorScheme.surfaceContainerHigh : color,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: pine, size: 28),
          ),
          title: Text(title, style: scoreStyle.copyWith(fontSize: 22)),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        ),
      ),
    ),
  );
}
