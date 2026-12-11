import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../widgets/arena.dart';
import '../widgets/dialogs.dart';
import '../widgets/paged_list.dart';
import '../widgets/status_views.dart';
import 'admin_models.dart';
import 'search_field.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  String _search = '';
  int _version = 0;
  bool _saving = false;

  Future<void> _setAdmin(AdminUser user, {required bool isAdmin}) async {
    final profession = user.profession!.name;
    final confirmed = await confirm(
      context,
      title: isAdmin ? 'Admin yapılsın mı?' : 'Yetkisi alınsın mı?',
      message: isAdmin
          ? '${user.displayName}, $profession sorularını ekleyip silebilecek.'
          : '${user.displayName}, $profession sorularını artık yönetemeyecek.',
      action: isAdmin ? 'Admin yap' : 'Yetkiyi al',
    );
    if (!confirmed || !mounted) return;

    setState(() => _saving = true);
    try {
      await widget.api.setAdmin(user.id, isAdmin: isAdmin);
      if (mounted) setState(() => _version++);
    } on ApiException catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Adminler')),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: SearchField(
            hint: 'Ad veya e-posta ara',
            onSearch: (text) => setState(() => _search = text),
          ),
        ),
        Expanded(
          child: PagedList<AdminUser>(
            key: ValueKey((_version, _search)),
            emptyText: 'Eşleşen kullanıcı yok.',
            fetch: (page) => widget.api.adminUsers(page, search: _search),
            itemBuilder: (context, user) {
              final details = '${user.email}\n${user.profession?.name ?? 'Mesleğini seçmemiş'}';
              if (user.role == UserRole.superAdmin) {
                return ListTile(
                  leading: Avatar(user.displayName),
                  title: Text(user.displayName),
                  subtitle: Text(details),
                  isThreeLine: true,
                  trailing: const Icon(Icons.verified_user_rounded, semanticLabel: 'Süper admin'),
                );
              }
              return SwitchListTile(
                secondary: Avatar(user.displayName),
                title: Text(user.displayName),
                subtitle: Text(details),
                isThreeLine: true,
                value: user.role == UserRole.admin,
                onChanged: _saving || user.profession == null
                    ? null
                    : (value) => _setAdmin(user, isAdmin: value),
              );
            },
          ),
        ),
      ],
    ),
  );
}
