import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../format.dart';

/// Sistemde "animasyonları kaldır" açıksa efektler oynatılmaz.
bool motionOff(BuildContext context) => MediaQuery.disableAnimationsOf(context);

/// İçeriği aşağıdan yukarı getirir. Ardışık [order] değerleri sırayla belirir.
class Reveal extends StatelessWidget {
  const Reveal({super.key, this.order = 0, required this.child});

  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (motionOff(context)) return child;
    final delay = min(order, 8) * 55;
    final total = delay + 380;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 22 * (1 - t)), child: child),
      ),
    );
  }
}

/// Sıfırdan (veya önceki değerden) sayarak gelen puan.
class CountUp extends StatelessWidget {
  const CountUp(this.value, {super.key, this.style, this.duration = 900, this.prefix = ''});

  final int value;
  final TextStyle? style;
  final int duration;
  final String prefix;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<int>(
    tween: IntTween(begin: 0, end: value),
    duration: motionOff(context) ? Duration.zero : Duration(milliseconds: duration),
    curve: Curves.easeOutCubic,
    builder: (context, shown, _) => Text(
      '$prefix${formatScore(shown)}',
      semanticsLabel: '$prefix$value',
      maxLines: 1,
      style: style,
    ),
  );
}

/// Yüklenirken içeriğin yerini tutan, hafifçe yanıp sönen kutular.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.rows = 6});

  final int rows;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.45,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Yükleniyor',
    child: FadeTransition(
      opacity: _pulse,
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        itemCount: widget.rows,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, _) => Container(
          height: 72,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    ),
  );
}

/// Ekranın üstünden bir kez dökülen konfeti.
class Confetti extends StatefulWidget {
  const Confetti({super.key, required this.colors});

  final List<Color> colors;

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..forward();
  final _random = Random();
  late final _pieces = [
    for (var i = 0; i < 90; i++)
      (
        x: _random.nextDouble(),
        delay: _random.nextDouble() * 0.3,
        speed: 0.75 + _random.nextDouble() * 0.6,
        sway: (_random.nextDouble() - 0.5) * 90,
        spin: _random.nextDouble() * 14,
        size: 6 + _random.nextDouble() * 7,
        color: widget.colors[i % widget.colors.length],
      ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => motionOff(context)
      ? const SizedBox.shrink()
      : IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: _ConfettiPainter(_controller, _pieces),
            ),
          ),
        );
}

typedef _Piece = ({
  double x,
  double delay,
  double speed,
  double sway,
  double spin,
  double size,
  Color color,
});

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.progress, this.pieces) : super(repaint: progress);

  final Animation<double> progress;
  final List<_Piece> pieces;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in pieces) {
      final t = (progress.value - p.delay) / (1 - p.delay) * p.speed;
      if (t <= 0 || progress.value == 1) continue;
      final fade = (1.6 * (1 - progress.value)).clamp(0.0, 1.0);
      canvas
        ..save()
        ..translate(p.x * size.width + sin(t * 7) * p.sway, -20 + t * t * size.height * 1.1)
        ..rotate(t * p.spin)
        // Dönerken incelip kalınlaşması kâğıt hissi verir.
        ..scale(1, cos(t * p.spin * 1.4).abs().clamp(0.2, 1.0))
        ..drawRect(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6),
          Paint()..color = p.color.withValues(alpha: fade),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) => false;
}
