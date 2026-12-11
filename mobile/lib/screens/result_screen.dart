import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/arena.dart';
import '../widgets/ledge_button.dart';
import '../widgets/motion.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.match, required this.result});

  final StartedMatch match;
  final MatchResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final questions = {for (final question in match.questions) question.id: question};

    final total = match.questions.length;
    final ratio = total == 0 ? 0.0 : result.correctCount / total;
    final canReplay = match.remainingMatchesToday > 0;

    return Scaffold(
      body: PineStatusBar(
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      Arena(
                        focus: Alignment.topCenter,
                        child: SafeArea(
                          bottom: false,
                          child: Column(
                            children: [
                              const SizedBox(height: 28),
                              Text(switch (ratio) {
                                >= 0.9 => 'Kusursuza yakın!',
                                >= 0.7 => 'Harika maç!',
                                >= 0.4 => 'Fena değil!',
                                _ => 'Bir sonrakinde!',
                              }, style: scoreStyle.copyWith(fontSize: 26, color: onPineMuted)),
                              CountUp(
                                result.score,
                                duration: 1300,
                                style: scoreStyle.copyWith(
                                  fontSize: 92,
                                  color: mint,
                                  fontFeatures: tabular,
                                ),
                              ),
                              const Text(
                                'puan',
                                style: TextStyle(fontSize: 18, color: onPineMuted),
                              ),
                              const SizedBox(height: 20),
                              _AnswerStrip(result.answers),
                              const SizedBox(height: 10),
                              Text(
                                '$total soruda ${result.correctCount} doğru',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 24),
                              const SheetEdge(),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 10,
                          children: [
                            Row(
                              spacing: 10,
                              children: [
                                _Total(
                                  label: 'Haftalık puan',
                                  value: formatScore(result.weeklyScore),
                                ),
                                if (result.weeklyRank case final rank?)
                                  _Total(label: 'Sıran', value: '$rank.', highlight: rank == 1),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 14, 4, 2),
                              child: Text('Cevapların', style: theme.textTheme.headlineSmall),
                            ),
                            for (final (index, answer) in result.answers.indexed)
                              Reveal(
                                order: index + 1,
                                child: Card(
                                  child: _AnswerTile(
                                    number: index + 1,
                                    question: questions[answer.questionId]!,
                                    answer: answer,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: Column(
                      children: [
                        LedgeButton(
                          label: canReplay ? 'Tekrar oyna' : 'Ana sayfaya dön',
                          icon: canReplay ? Icons.bolt_rounded : null,
                          onTap: () => Navigator.of(context).pop(canReplay),
                        ),
                        const SizedBox(height: 4),
                        if (canReplay)
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(false),
                            child: const Text('Ana sayfaya dön'),
                          ),
                        Text(
                          canReplay
                              ? 'Bugün ${match.remainingMatchesToday} maç hakkın daha var.'
                              : 'Bugünkü maç hakların bitti.',
                          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (ratio >= 0.7)
              const Positioned.fill(child: Confetti(colors: [mint, gold, coral, onPine])),
          ],
        ),
      ),
    );
  }
}

/// Her soru için sırayla beliren doğru, yanlış işareti.
class _AnswerStrip extends StatelessWidget {
  const _AnswerStrip(this.answers);

  final List<AnswerResult> answers;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (i, answer) in answers.indexed)
          Reveal(
            order: i,
            child: Container(
              width: 27,
              height: 27,
              decoration: BoxDecoration(
                color: answer.isCorrect ? mint : pineRaised,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                answer.isCorrect ? Icons.check_rounded : Icons.close_rounded,
                size: 19,
                color: answer.isCorrect ? pine : coral,
              ),
            ),
          ),
      ],
    ),
  );
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value, this.highlight = false});

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Card(
        color: highlight ? gold : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: highlight ? pine : scheme.onSurfaceVariant)),
              const SizedBox(height: 2),
              Text(
                value,
                style: scoreStyle.copyWith(
                  fontSize: 30,
                  fontFeatures: tabular,
                  color: highlight ? pine : scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnswerTile extends StatelessWidget {
  const _AnswerTile({required this.number, required this.question, required this.answer});

  final int number;
  final MatchQuestion question;
  final AnswerResult answer;

  String get _breakdown => [
    '${answer.basePoints} temel',
    if (answer.speedBonus > 0) '${answer.speedBonus} hız',
    if (answer.streakBonus > 0) '${answer.streakBonus} seri',
  ].join(' + ');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = answer.selectedOption;

    Widget line(String label, String value) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );

    return ExpansionTile(
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      leading: Icon(
        answer.isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
        color: answer.isCorrect ? theme.colorScheme.primary : theme.colorScheme.error,
        semanticLabel: answer.isCorrect ? 'Doğru' : 'Yanlış',
      ),
      title: Text('$number. ${question.text}', maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(answer.isCorrect ? '+${answer.totalPoints} puan' : '0 puan'),
      children: [
        if (question.text.length > 60) line('Soru', question.text),
        if (!answer.isCorrect)
          line('Senin cevabın', selected == null ? 'Süre doldu' : question.options[selected]),
        line('Doğru cevap', question.options[answer.correctOption]),
        if (answer.isCorrect) line('Puan', _breakdown),
        Text(answer.explanation),
      ],
    );
  }
}
