import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../widgets/dialogs.dart';
import '../widgets/ledge_button.dart';
import '../widgets/status_views.dart';

FormFieldValidator<String> minLength(int length) =>
    (value) => (value ?? '').trim().length >= length ? null : 'En az $length karakter yaz.';

/// Kaydet, sil ve kaydedilmemiş değişiklik uyarısı ortak olan form sayfası.
/// Kayıt değiştiyse sayfa `true` ile kapanır.
class AdminForm extends StatefulWidget {
  const AdminForm({
    super.key,
    required this.title,
    required this.builder,
    required this.onSave,
    required this.deletePrompt,
    this.onDelete,
  });

  final String title;

  /// Metin alanları değişikliği kendiliğinden bildirir; diğer alanlar [markChanged] çağırır.
  final List<Widget> Function(VoidCallback markChanged) builder;
  final Future<void> Function() onSave;
  final String deletePrompt;
  final Future<void> Function()? onDelete;

  @override
  State<AdminForm> createState() => _AdminFormState();
}

class _AdminFormState extends State<AdminForm> {
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  bool _changed = false;

  void _markChanged() {
    if (!_changed) setState(() => _changed = true);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await confirm(
      context,
      title: 'Silinsin mi?',
      message: widget.deletePrompt,
      action: 'Sil',
    );
    if (confirmed) await _run(widget.onDelete!);
  }

  Future<void> _confirmLeave() async {
    final leave = await confirm(
      context,
      title: 'Kaydetmeden çıkılsın mı?',
      message: 'Yaptığın değişiklikler kaybolur.',
      action: 'Çık',
      cancel: 'Düzenlemeye dön',
    );
    if (leave && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PopScope<bool>(
    canPop: !_changed && !_busy,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !_busy) _confirmLeave();
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (widget.onDelete != null)
            IconButton(
              tooltip: 'Sil',
              icon: const Icon(Icons.delete_outline),
              onPressed: _busy ? null : _delete,
            ),
        ],
      ),
      body: Form(
        key: _form,
        onChanged: _markChanged,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: widget.builder(_markChanged),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
          child: LedgeButton(
            onTap: _busy
                ? null
                : () {
                    if (_form.currentState!.validate()) _run(widget.onSave);
                  },
            label: _busy ? 'Kaydediliyor…' : 'Kaydet',
          ),
        ),
      ),
    ),
  );
}
