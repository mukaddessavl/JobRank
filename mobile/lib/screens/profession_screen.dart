import 'package:material_ui/material_ui.dart';

import '../admin/admin_entry.dart';
import '../api/api_client.dart';
import '../api/models.dart';
import '../widgets/dialogs.dart';
import '../widgets/logout.dart';
import '../widgets/status_views.dart';

/// Mesleği olmayan hesapların uygulamaya girmeden önce gördüğü ekran.
class ProfessionScreen extends StatefulWidget {
  const ProfessionScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<ProfessionScreen> createState() => _ProfessionScreenState();
}

class _ProfessionScreenState extends State<ProfessionScreen> {
  List<Profession>? _professions;
  ApiException? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_error != null) setState(() => _error = null);
    try {
      // Eski sürümden kalan oturumda meslek bilgisi yoktur; önce hesabı tazele.
      await widget.api.refreshAccount();
      final professions = await widget.api.professions();
      if (mounted) setState(() => _professions = professions);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _choose(Profession profession) async {
    final confirmed = await confirm(
      context,
      title: '${profession.name} seçilsin mi?',
      message:
          'Mesleğin sonradan değiştirilemez. Bu mesleğin sorularını çözer, sıralamada yer alırsın.',
      action: 'Seç',
    );
    if (!confirmed || !mounted) return;

    setState(() => _saving = true);
    try {
      await widget.api.chooseProfession(profession.id); // Başarılı olunca ana sayfa açılır.
    } on ApiException catch (e) {
      if (!mounted) return;
      showError(context, e);
      await _load();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Mesleğini seç'),
      actions: [
        AdminButton(
          api: widget.api,
          role: widget.api.session?.role ?? UserRole.player,
          onReturn: _load,
        ),
        LogoutButton(api: widget.api),
      ],
    ),
    body: switch ((_error, _professions)) {
      (final error?, _) => ErrorRetry(error: error, onRetry: _load),
      (_, null) => const Center(child: CircularProgressIndicator()),
      (_, final professions?) => RefreshIndicator(
        onRefresh: _load,
        child: professions.isEmpty
            ? CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverFillRemaining(
                    child: EmptyMessage(
                      widget.api.session?.role == UserRole.superAdmin
                          ? 'Henüz meslek yok. Sağ üstteki yönetim düğmesinden ilk mesleği ekle.'
                          : 'Henüz meslek eklenmemiş. Eklendiğinde burada görünecek.',
                    ),
                  ),
                ],
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  for (final profession in professions)
                    ListTile(
                      enabled: !_saving,
                      title: Text(profession.name),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _choose(profession),
                    ),
                ],
              ),
      ),
    },
  );
}
