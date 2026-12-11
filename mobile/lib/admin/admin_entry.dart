import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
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
        children: [
          ListTile(
            leading: const Icon(Icons.work_outline),
            title: const Text('Meslekler'),
            subtitle: const Text('Ekle, düzenle, pasife al'),
            onTap: () => _open(context, ProfessionsScreen(api: api)),
          ),
          ListTile(
            leading: const Icon(Icons.quiz_outlined),
            title: const Text('Sorular'),
            subtitle: Text(profession?.name ?? 'Önce kendi mesleğini seçmelisin'),
            enabled: profession != null,
            onTap: () => _open(context, QuestionsScreen(api: api)),
          ),
          ListTile(
            leading: const Icon(Icons.group_outlined),
            title: const Text('Adminler'),
            subtitle: const Text('Kullanıcılara kendi mesleğinde soru yetkisi ver'),
            onTap: () => _open(context, UsersScreen(api: api)),
          ),
        ],
      ),
    );
  }
}
