import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../format.dart';
import '../theme.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.match, required this.result});

  final StartedMatch match;
  final MatchResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final questions = {for (final question in match.questions) question.id: question};

    return Scaffold(
      appBar: AppBar(title: const Text('Maç sonucu')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  '${formatScore(result.score)} puan',
                  style: theme.textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.primary,
                    fontFeatures: tabular,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${result.answers.length} soruda ${result.correctCount} doğru. '
                  'Haftalık puanın ${formatScore(result.weeklyScore)}'
                  '${result.weeklyRank == null ? '' : ', sıran ${result.weeklyRank}'}.',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  match.remainingMatchesToday == 0
                      ? 'Bugünkü maç hakların bitti.'
                      : 'Bugün ${match.remainingMatchesToday} maç hakkın daha var.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                for (final (index, answer) in result.answers.indexed)
                  _AnswerTile(
                    number: index + 1,
                    question: questions[answer.questionId]!,
                    answer: answer,
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Ana sayfaya dön'),
              ),
            ),
          ),
        ],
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
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(left: 40, bottom: 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      leading: Icon(
        answer.isCorrect ? Icons.check_circle : Icons.cancel,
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
