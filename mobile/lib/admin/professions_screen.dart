import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../widgets/arena.dart';
import '../widgets/motion.dart';
import '../widgets/status_views.dart';
import 'admin_form.dart';
import 'admin_models.dart';

class ProfessionsScreen extends StatefulWidget {
  const ProfessionsScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<ProfessionsScreen> createState() => _ProfessionsScreenState();
}

class _ProfessionsScreenState extends State<ProfessionsScreen> {
  List<AdminProfession>? _items;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_error != null) setState(() => _error = null);
    try {
      final items = await widget.api.adminProfessions();
      if (mounted) setState(() => _items = items);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _edit([AdminProfession? profession]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _ProfessionForm(api: widget.api, profession: profession),
      ),
    );
    if (changed ?? false) await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Meslekler')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _edit,
      icon: const Icon(Icons.add),
      label: const Text('Meslek ekle'),
    ),
    body: switch ((_error, _items)) {
      (final error?, _) => ErrorRetry(error: error, onRetry: _load),
      (_, null) => const Skeleton(),
      (_, []) => const EmptyMessage('Henüz meslek yok. Kullanıcıların seçebilmesi için ekle.'),
      (_, final items?) => RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            for (final (index, p) in items.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Reveal(
                  order: index,
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      leading: Avatar(p.name),
                      title: Text(
                        p.isActive ? p.name : '${p.name} (pasif)',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${p.userCount} kullanıcı, ${p.questionCount} aktif soru'
                        '${p.isPlayable ? '' : '. Oynamak için soru yetersiz.'}',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _edit(p),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    },
  );
}

class _ProfessionForm extends StatefulWidget {
  const _ProfessionForm({required this.api, this.profession});

  final ApiClient api;
  final AdminProfession? profession;

  @override
  State<_ProfessionForm> createState() => _ProfessionFormState();
}

class _ProfessionFormState extends State<_ProfessionForm> {
  late final _name = TextEditingController(text: widget.profession?.name);
  late final _title = TextEditingController(text: widget.profession?.leaderTitle);
  late bool _active = widget.profession?.isActive ?? true;

  @override
  void dispose() {
    _name.dispose();
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.profession?.id;
    return AdminForm(
      title: id == null ? 'Meslek ekle' : 'Mesleği düzenle',
      deletePrompt: 'Meslek kalıcı olarak silinir.',
      onDelete: id == null ? null : () => widget.api.deleteProfession(id),
      onSave: () => widget.api.saveProfession(
        id: id,
        name: _name.text.trim(),
        leaderTitle: _title.text.trim(),
        isActive: _active,
      ),
      builder: (markChanged) => [
        TextFormField(
          controller: _name,
          maxLength: 60,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Meslek adı'),
          validator: minLength(2),
        ),
        TextFormField(
          controller: _title,
          maxLength: 80,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Birincinin unvanı',
            helperText: 'Örneğin: Haftanın Yazılım Mühendisi',
          ),
          validator: minLength(3),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Yeni kullanıcılar seçebilsin'),
          subtitle: const Text('Kapatılırsa mevcut kullanıcıları oynamaya devam eder.'),
          value: _active,
          onChanged: (value) {
            setState(() => _active = value);
            markChanged();
          },
        ),
      ],
    );
  }
}
