import '../api/models.dart';

/// Turun saatten bağımsız test edilebilen kuralları.
///
/// Süreler duvar saatinden ölçülür; uygulama arka plana alınsa da geri sayım durmaz.
class MatchRunner {
  MatchRunner(this.match, {DateTime Function()? clock}) : _now = clock ?? DateTime.now {
    _deadline = _now().add(match.timeLeft - _submitMargin);
    _questionStartedAt = _now();
  }

  /// Cevapların sunucuya süre dolmadan ulaşması için bırakılan pay.
  static const _submitMargin = Duration(seconds: 15);

  /// Çift dokunuşun bir sonraki soruyu da cevaplamasını önler.
  static const _tapGuard = Duration(milliseconds: 300);

  final StartedMatch match;
  final DateTime Function() _now;
  final List<MatchAnswer> answers = [];

  late final DateTime _deadline;
  late DateTime _questionStartedAt;
  bool _outOfTime = false;

  int get index => answers.length;
  bool get isFinished => _outOfTime || answers.length == match.questions.length;
  MatchQuestion get question => match.questions[index];

  Duration get _elapsed => _now().difference(_questionStartedAt);
  Duration get _limit => Duration(seconds: match.secondsPerQuestion);

  /// 1.0'dan 0.0'a iner.
  double get timeFraction => (1 - _elapsed.inMilliseconds / _limit.inMilliseconds).clamp(0.0, 1.0);

  int get secondsLeft => (timeFraction * match.secondsPerQuestion).ceil();

  void answer(int option) {
    if (isFinished || _elapsed < _tapGuard) return;
    tick(); // Süre dolduktan sonra gelen dokunuş sayılmaz.
    if (isFinished || _elapsed < _tapGuard) return;
    _record(option);
  }

  /// Süresi dolan soruyu boş geçer. Arayüz tarafından düzenli çağrılır.
  void tick() {
    if (isFinished) return;
    if (!_now().isBefore(_deadline)) {
      _outOfTime = true; // Kalan sorular gönderilmez; sunucu onları boş sayar.
    } else if (_elapsed >= _limit) {
      _record(null);
    }
  }

  void _record(int? option) {
    answers.add(
      MatchAnswer(
        questionId: question.id,
        selectedOption: option,
        seconds: _elapsed.inSeconds.clamp(0, match.secondsPerQuestion),
      ),
    );
    _questionStartedAt = _now();
  }
}
