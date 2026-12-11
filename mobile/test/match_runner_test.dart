import 'package:flutter_test/flutter_test.dart';
import 'package:jobrank/api/models.dart';
import 'package:jobrank/match/match_runner.dart';

void main() {
  late DateTime now;
  void wait(int ms) => now = now.add(Duration(milliseconds: ms));

  MatchRunner start({int timeLeft = 260}) {
    now = DateTime(2026, 12, 11, 12);
    return MatchRunner(
      StartedMatch(
        id: 'm',
        timeLeft: Duration(seconds: timeLeft),
        secondsPerQuestion: 20,
        remainingMatchesToday: 4,
        questions: [
          for (var i = 1; i <= 10; i++)
            MatchQuestion(id: i, category: '', difficulty: '', text: '', options: const ['a', 'b']),
        ],
      ),
      clock: () => now,
    );
  }

  test('cevap süresi aşağı yuvarlanır ve sonraki soruya geçilir', () {
    final runner = start();
    wait(6900);
    runner.answer(1);
    expect(runner.index, 1);
    expect(runner.answers.single.toJson(), {
      'questionId': 1,
      'selectedOption': 1,
      'responseTimeSeconds': 6,
    });
    expect(runner.secondsLeft, 20);
  });

  test('süre dolunca soru boş geçer', () {
    final runner = start();
    wait(19900);
    runner.tick();
    expect(runner.index, 0);
    wait(100);
    runner.tick();
    expect(runner.answers.single.selectedOption, isNull);
    expect(runner.answers.single.seconds, 20);
  });

  test('süre dolduktan sonraki dokunuş sonraki soruyu cevaplamaz', () {
    final runner = start();
    wait(20050);
    runner.answer(0);
    expect(runner.answers.single.selectedOption, isNull);
  });

  test('çift dokunuş tek soruyu cevaplar', () {
    final runner = start();
    wait(3000);
    runner.answer(0);
    wait(100);
    runner.answer(0);
    expect(runner.answers, hasLength(1));
  });

  test('maç süresi biterken eldeki cevaplarla tamamlanır', () {
    final runner = start(timeLeft: 30);
    wait(5000);
    runner.answer(0);
    wait(10000);
    runner.tick();
    expect(runner.isFinished, isTrue);
    expect(runner.answers, hasLength(1));
  });

  test('on cevaptan sonra biter', () {
    final runner = start();
    for (var i = 0; i < 10; i++) {
      wait(2000);
      runner.answer(0);
    }
    expect(runner.isFinished, isTrue);
  });
}
