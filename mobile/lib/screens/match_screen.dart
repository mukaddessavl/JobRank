import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../match/match_runner.dart';
import '../theme.dart';
import 'result_screen.dart';

class MatchScreen extends StatefulWidget {
  const MatchScreen({super.key, required this.api, required this.match});

  final ApiClient api;
  final StartedMatch match;

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  late final _runner = MatchRunner(widget.match);
  Timer? _timer;
  ApiException? _submitError;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) => _update(_runner.tick));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _update(VoidCallback action) {
    if (_runner.isFinished) return;
    setState(action);
    if (_runner.isFinished) {
      _timer?.cancel();
      _submit();
    }
  }

  Future<void> _submit() async {
    setState(() => _submitError = null);
    try {
      final result = await widget.api.submitMatch(widget.match.id, _runner.answers);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ResultScreen(match: widget.match, result: result),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _submitError = e);
    }
  }

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Maçtan çıkılsın mı?'),
        content: const Text('Süre işlemeye devam eder ve bu maç günlük hakkından düşer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Maça dön')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Çık')),
        ],
      ),
    );
    if ((leave ?? false) && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) => didPop ? null : _confirmLeave(),
    child: Scaffold(
      body: SafeArea(child: _runner.isFinished ? _buildSubmitting() : _buildQuestion()),
    ),
  );

  Widget _buildSubmitting() {
    final error = _submitError;
    // Yanıt yolda kaybolduysa maç kaydedilmiştir; tekrar göndermek sonucu getirmez.
    final saved = error?.code == 'match_already_submitted';
    final canRetry = error != null && !saved && error.code != 'match_expired';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (error == null) ...[
              const CircularProgressIndicator(),
              const SizedBox(height: 24),
              const Text('Puanın hesaplanıyor…'),
            ] else ...[
              Text(
                saved ? 'Maçın kaydedildi. Puanını ana sayfada görebilirsin.' : error.message,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              if (canRetry) ...[
                FilledButton(onPressed: _submit, child: const Text('Cevapları tekrar gönder')),
                const SizedBox(height: 8),
              ],
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Ana sayfaya dön'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildQuestion() {
    final theme = Theme.of(context);
    final question = _runner.question;
    final urgent = _runner.secondsLeft <= 5;
    final timeColor = urgent ? theme.colorScheme.error : theme.colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 20, 8),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Maçtan çık',
                icon: const Icon(Icons.close),
                onPressed: _confirmLeave,
              ),
              Expanded(
                child: Text(
                  'Soru ${_runner.index + 1} / ${widget.match.questions.length}',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Text(
                '${_runner.secondsLeft}',
                semanticsLabel: '${_runner.secondsLeft} saniye kaldı',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: timeColor,
                  fontWeight: FontWeight.w800,
                  fontFeatures: tabular,
                ),
              ),
            ],
          ),
        ),
        ExcludeSemantics(
          child: LinearProgressIndicator(
            value: _runner.timeFraction,
            minHeight: 6,
            color: timeColor,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
          ),
        ),
        Expanded(
          // Yeni soruda kaydırma konumu başa dönsün.
          child: ListView(
            key: ValueKey(question.id),
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                '${question.topic}, ${difficultyLabel(question.difficulty).toLowerCase()}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                question.text,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 24),
              for (final (index, option) in question.options.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: OutlinedButton(
                    onPressed: () => _update(() => _runner.answer(index)),
                    style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      minimumSize: const Size.fromHeight(60),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      foregroundColor: theme.colorScheme.onSurface,
                      textStyle: theme.textTheme.bodyLarge,
                    ),
                    child: Row(
                      children: [
                        Text(
                          'ABCD'[index],
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(child: Text(option)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
