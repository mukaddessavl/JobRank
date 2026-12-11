import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../theme.dart';
import '../widgets/arena.dart';
import '../widgets/ledge_button.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();

  bool _registering = false;
  bool _busy = false;
  bool _showPassword = false;
  String? _error;

  List<Profession>? _professions;
  String? _professionsError;
  int? _professionId;

  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _loadProfessions() async {
    setState(() => _professionsError = null);
    try {
      final professions = await widget.api.professions();
      if (!mounted) return;
      setState(() {
        _professions = professions;
        if (!professions.any((p) => p.id == _professionId)) _professionId = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _professionsError = e.message);
    }
  }

  void _toggleMode() {
    setState(() {
      _registering = !_registering;
      _error = null;
    });
    if (_registering) _loadProfessions();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (_registering && _professions == null) return; // Liste yüklenmeden meslek seçilemez.
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final email = _email.text.trim();
      if (_registering) {
        await widget.api.register(email, _name.text.trim(), _password.text, _professionId);
      } else {
        await widget.api.login(email, _password.text);
      }
      TextInput.finishAutofillContext();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
      // Form açıkken meslek listesi değişmiş.
      if (e.code case 'profession_required' || 'profession_unavailable') await _loadProfessions();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Parolanı yaz.';
    if (!_registering) return null;
    // API'deki Identity kurallarının aynısı.
    final valid =
        password.length >= 8 &&
        password.contains(RegExp('[A-Z]')) &&
        password.contains(RegExp('[a-z]')) &&
        password.contains(RegExp('[0-9]'));
    return valid ? null : 'En az 8 karakter; büyük harf, küçük harf ve rakam içermeli.';
  }

  Widget _professionField(ThemeData theme) => switch (_professions) {
    _ when _professionsError != null => Row(
      children: [
        Expanded(
          child: Text(
            'Meslekler yüklenemedi. $_professionsError',
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ),
        TextButton(onPressed: _loadProfessions, child: const Text('Tekrar dene')),
      ],
    ),
    null => const InputDecorator(
      decoration: InputDecoration(labelText: 'Meslek'),
      child: Text('Yükleniyor…'),
    ),
    [] => const Text('Henüz meslek eklenmemiş. Mesleğini hesabını açtıktan sonra seçeceksin.'),
    final professions => DropdownButtonFormField<int>(
      initialValue: _professionId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Meslek',
        helperText: 'Sonradan değiştirilemez.',
      ),
      items: [
        for (final p in professions)
          DropdownMenuItem(
            value: p.id,
            child: Text(p.name, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (id) => setState(() => _professionId = id),
      validator: (id) => id == null ? 'Mesleğini seç.' : null,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: PineStatusBar(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _hero(context)),
            SliverToBoxAdapter(
              child: SafeArea(
                top: false,
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Form(
                        key: _form,
                        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                        child: AutofillGroup(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                _registering ? 'Hesabını oluştur' : 'Tekrar hoş geldin',
                                style: theme.textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 20),
                              TextFormField(
                                controller: _email,
                                decoration: const InputDecoration(labelText: 'E-posta'),
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: const [AutofillHints.email],
                                autocorrect: false,
                                textInputAction: TextInputAction.next,
                                validator: (value) =>
                                    RegExp(r'^\S+@\S+$').hasMatch((value ?? '').trim())
                                    ? null
                                    : 'Geçerli bir e-posta adresi yaz.',
                              ),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                                alignment: Alignment.topCenter,
                                child: !_registering
                                    ? const SizedBox(width: double.infinity)
                                    : Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          const SizedBox(height: 16),
                                          TextFormField(
                                            controller: _name,
                                            decoration: const InputDecoration(
                                              labelText: 'Görünen ad',
                                              helperText: 'Sıralamada herkes bu adı görür.',
                                            ),
                                            maxLength: 40,
                                            textCapitalization: TextCapitalization.words,
                                            textInputAction: TextInputAction.next,
                                            validator: (value) => (value ?? '').trim().length >= 3
                                                ? null
                                                : 'En az 3 karakter yaz.',
                                          ),
                                          const SizedBox(height: 16),
                                          _professionField(theme),
                                        ],
                                      ),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _password,
                                decoration: InputDecoration(
                                  labelText: 'Parola',
                                  errorMaxLines: 2,
                                  suffixIcon: IconButton(
                                    tooltip: _showPassword ? 'Parolayı gizle' : 'Parolayı göster',
                                    icon: Icon(
                                      _showPassword ? Icons.visibility_off : Icons.visibility,
                                    ),
                                    onPressed: () => setState(() => _showPassword = !_showPassword),
                                  ),
                                ),
                                obscureText: !_showPassword,
                                autofillHints: [
                                  _registering ? AutofillHints.newPassword : AutofillHints.password,
                                ],
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                validator: _validatePassword,
                              ),
                              if (_error case final error?) ...[
                                const SizedBox(height: 16),
                                Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    error,
                                    style: TextStyle(color: theme.colorScheme.error),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 24),
                              LedgeButton(
                                label: _busy
                                    ? 'Bir saniye…'
                                    : (_registering ? 'Hesap oluştur' : 'Giriş yap'),
                                onTap: _busy ? null : _submit,
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: _busy ? null : _toggleMode,
                                child: Text(
                                  _registering
                                      ? 'Hesabım var, giriş yap'
                                      : 'Hesabım yok, hesap oluştur',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Form kısaysa ekranın altına oturur, uzunsa formun ardından gelir.
            SliverFillRemaining(
              hasScrollBody: false,
              child: SafeArea(
                top: false,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                    child: Text(
                      'Powered by Shepidi Tech',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hero(BuildContext context) => Arena(
    child: SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 44, 24, 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const JobRankMark(size: 64),
                const SizedBox(height: 20),
                Text('JobRank', style: scoreStyle.copyWith(fontSize: 52, color: onPine)),
                const SizedBox(height: 6),
                const Text(
                  '10 soru, soru başına 20 saniye. Mesleğinde haftanın birincisi sen ol.',
                  style: TextStyle(fontSize: 17, height: 1.4, color: onPineMuted),
                ),
              ],
            ),
          ),
          const SheetEdge(),
        ],
      ),
    ),
  );
}
