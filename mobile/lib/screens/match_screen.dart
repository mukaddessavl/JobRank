import 'dart:async';

import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../match/match_runner.dart';
import '../theme.dart';
import '../widgets/arena.dart';
import '../widgets/dialogs.dart';
import '../widgets/ledge_button.dart';
import '../widgets/motion.dart';
import 'result_screen.dart';

class MatchScreen extends StatefulWidget {
  const MatchScreen({super.key, required this.api, required this.match, this.onPlayAgain});

  final ApiClient api;
  final StartedMatch match;

  /// Sonuç ekranında yeni maç istenirse çağrılır.
  final VoidCallback? onPlayAgain;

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
    final before = _runner.secondsLeft;
    setState(action);
    if (_runner.isFinished) {
      _timer?.cancel();
      _submit();
    } else if (_runner.secondsLeft < before && _runner.secondsLeft <= 3) {
      HapticFeedback.selectionClick();
    }
  }

  void _answer(MatchQuestion question, int option) {
    // Ekrandan kayarak çıkan eski soruya dokunuş yeni soruyu cevaplamasın.
    if (_runner.isFinished || _runner.question.id != question.id) return;
    _update(() => _runner.answer(option));
  }

  Future<void> _submit() async {
    setState(() => _submitError = null);
    try {
      final result = await widget.api.submitMatch(widget.match.id, _runner.answers);
      if (!mounted) return;
      final onPlayAgain = widget.onPlayAgain;
      final again = await Navigator.of(context).pushReplacement<bool, void>(
        MaterialPageRoute(
          builder: (_) => ResultScreen(match: widget.match, result: result),
        ),
      );
      if (again ?? false) onPlayAgain?.call();
    } on ApiException catch (e) {
      if (mounted) setState(() => _submitError = e);
    }
  }

  Future<void> _confirmLeave() async {
    final leave = await confirm(
      context,
      title: 'Maçtan çıkılsın mı?',
      message: 'Süre işlemeye devam eder ve bu maç günlük hakkından düşer.',
      action: 'Çık',
      cancel: 'Maça dön',
    );
    if (leave && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) => didPop ? null : _confirmLeave(),
    child: Scaffold(
      body: Arena(
        fadeTop: false,
        focus: const Alignment(0.9, -0.92),
        child: Stack(
          fit: StackFit.expand,
          children: [
            SafeArea(child: _runner.isFinished ? _buildSubmitting() : _buildQuestion()),
            IgnorePointer(
              child: AnimatedOpacity(
                opacity: !_runner.isFinished && _runner.secondsLeft <= 5 ? 1 : 0,
                duration: const Duration(milliseconds: 300),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: coral, width: 5),
                    borderRadius: BorderRadius.circular(36),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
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
              const JobRankMark(size: 84),
              const SizedBox(height: 24),
              Text('Puanın hesaplanıyor…', style: scoreStyle.copyWith(fontSize: 26, color: onPine)),
            ] else ...[
              Text(
                saved ? 'Maçın kaydedildi. Puanını ana sayfada görebilirsin.' : error.message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, height: 1.4),
              ),
              const SizedBox(height: 24),
              if (canRetry) ...[
                LedgeButton(label: 'Cevapları tekrar gönder', onTap: _submit),
                const SizedBox(height: 8),
              ],
              TextButton(
                style: TextButton.styleFrom(foregroundColor: onPine),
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
    final question = _runner.question;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 20, 4),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Maçtan çık',
                icon: const Icon(Icons.close_rounded),
                onPressed: _confirmLeave,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Text(
                      'Soru ${_runner.index + 1} / ${widget.match.questions.length}',
                      style: scoreStyle.copyWith(fontSize: 20, color: onPine),
                    ),
                    _Progress(done: _runner.index, total: widget.match.questions.length),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              _Countdown(_runner),
            ],
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: motionOff(context) ? Duration.zero : const Duration(milliseconds: 420),
            // Önce seçilen şık altın rengiyle kısa süre görünür, sonra sorular yer değiştirir.
            switchInCurve: const Interval(0.45, 1, curve: Curves.easeOutCubic),
            switchOutCurve: const Interval(0, 0.55, curve: Curves.easeInCubic),
            layoutBuilder: (current, previous) =>
                Stack(fit: StackFit.expand, children: [...previous, ?current]),
            transitionBuilder: (child, animation) {
              final entering = child.key == ValueKey(question.id);
              return SlideTransition(
                position: Tween(
                  begin: Offset(entering ? 0.35 : -0.35, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: FadeTransition(opacity: animation, child: child),
              );
            },
            child: _QuestionView(
              key: ValueKey(question.id),
              question: question,
              onAnswer: (option) => _answer(question, option),
            ),
          ),
        ),
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      spacing: 4,
      children: [
        for (var i = 0; i < total; i++)
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 6,
              decoration: BoxDecoration(
                color: i < done ? mint : (i == done ? onPine : pineRaised),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Halka sayaç. Her karede yeniden çizilir, ekranın geri kalanını yenilemez.
class _Countdown extends StatefulWidget {
  const _Countdown(this.runner);

  final MatchRunner runner;

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> with SingleTickerProviderStateMixin {
  late final _frames = AnimationController(vsync: this, duration: const Duration(seconds: 1))
    ..repeat();

  @override
  void dispose() {
    _frames.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: _frames,
      builder: (context, _) {
        final left = widget.runner.timeFraction * widget.runner.match.secondsPerQuestion;
        final urgent = left <= 5;
        // Son beş saniyede her saniye başında büyüyüp oturur.
        final beat = urgent && !motionOff(context) ? pow(left - left.floor(), 4).toDouble() : 0.0;
        return Transform.scale(
          scale: 1 + beat * 0.14,
          child: CustomPaint(
            painter: _RingPainter(widget.runner.timeFraction, urgent ? coral : mint),
            child: SizedBox.square(
              dimension: 68,
              child: Center(
                child: Text(
                  '${widget.runner.secondsLeft}',
                  semanticsLabel: '${widget.runner.secondsLeft} saniye kaldı',
                  textScaler: TextScaler.noScaling,
                  style: scoreStyle.copyWith(
                    fontSize: 30,
                    color: urgent ? coral : onPine,
                    fontFeatures: tabular,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.fraction, this.color);

  final double fraction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(4);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawArc(rect, 0, 2 * pi, false, paint..color = pineRaised)
      ..drawArc(rect, -pi / 2, 2 * pi * fraction, false, paint..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.fraction != fraction || oldDelegate.color != color;
}

class _QuestionView extends StatefulWidget {
  const _QuestionView({super.key, required this.question, required this.onAnswer});

  final MatchQuestion question;
  final ValueChanged<int> onAnswer;

  @override
  State<_QuestionView> createState() => _QuestionViewState();
}

class _QuestionViewState extends State<_QuestionView> {
  int? _picked;

  void _pick(int option) {
    // Soru ekrandan kayarken seçilen şık altın rengi kalır.
    setState(() => _picked = option);
    widget.onAnswer(option);
  }

  @override
  Widget build(BuildContext context) {
    final question = widget.question;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Row(
          spacing: 8,
          children: [
            DifficultyBars(difficulties.indexOf(question.difficulty) + 1, color: gold),
            Expanded(
              child: Text(
                '${question.topic}, ${difficultyLabel(question.difficulty).toLowerCase()}',
                style: const TextStyle(fontSize: 15, color: onPineMuted),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          question.text,
          style: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w700,
            height: 1.35,
            color: onPine,
          ),
        ),
        const SizedBox(height: 28),
        for (final (index, option) in question.options.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Reveal(
              order: index + 1,
              child: _Option(
                letter: 'ABCD'[index],
                text: option,
                picked: _picked == index,
                onTap: () => _pick(index),
              ),
            ),
          ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.letter,
    required this.text,
    required this.picked,
    required this.onTap,
  });

  final String letter;
  final String text;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LedgeSurface(
    onTap: onTap,
    color: picked ? gold : pineRaised,
    edge: picked ? goldEdge : pineEdge,
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: picked ? pine : pine.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            letter,
            textScaler: TextScaler.noScaling,
            style: scoreStyle.copyWith(fontSize: 20, color: picked ? gold : mint),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 17,
              height: 1.3,
              fontWeight: FontWeight.w500,
              color: picked ? pine : onPine,
            ),
          ),
        ),
      ],
    ),
  );
}
