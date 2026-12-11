import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../theme.dart';

/// Saha çizgilerini andıran halkalarla koyu yarışma zemini.
class Arena extends StatelessWidget {
  const Arena({
    super.key,
    required this.child,
    this.focus = const Alignment(1.1, -0.9),
    this.fadeTop = true,
  });

  final Widget child;

  /// Halkaların merkezi.
  final Alignment focus;

  /// Üstte aynı renkte başlık çubuğu varsa halkalar ona keskin bir çizgiyle değmesin.
  final bool fadeTop;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
    child: ColoredBox(
      color: pine,
      child: CustomPaint(
        painter: _RingsPainter(focus, fadeTop: fadeTop),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: onPine),
          child: IconTheme.merge(
            data: const IconThemeData(color: onPine),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter(this.focus, {required this.fadeTop});

  final Alignment focus;
  final bool fadeTop;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final center = focus.alongSize(size);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..color = onPine.withValues(alpha: 0.035);
    if (fadeTop) {
      paint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [onPine.withValues(alpha: 0), onPine.withValues(alpha: 0.07)],
        stops: const [0, 0.45],
      ).createShader(Offset.zero & size);
    }
    for (var i = 1; i <= 7; i++) {
      canvas.drawCircle(center, i * 62, paint);
    }
  }

  @override
  bool shouldRepaint(_RingsPainter oldDelegate) => oldDelegate.focus != focus;
}

/// Başlık çubuğu olmayan, kaydırılan sayfalarda durum çubuğunun zeminini koyu tutar.
class PineStatusBar extends StatelessWidget {
  const PineStatusBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
    child: ColoredBox(
      color: pine,
      child: SafeArea(
        bottom: false,
        child: ColoredBox(color: Theme.of(context).colorScheme.surface, child: child),
      ),
    ),
  );
}

/// Koyu alanın altına oturan, üst köşeleri yuvarlak içerik yüzeyinin başlangıcı.
class SheetEdge extends StatelessWidget {
  const SheetEdge({super.key});

  @override
  Widget build(BuildContext context) => Container(
    height: 28,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
    ),
  );
}

/// Üç basamaklı kürsü: uygulamanın işareti.
class JobRankMark extends StatelessWidget {
  const JobRankMark({super.key, this.size = 48, this.third = onPine});

  final double size;

  /// Üçüncü basamak; açık zeminde koyu verilmeli.
  final Color third;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 900),
    builder: (context, t, _) =>
        CustomPaint(size: Size.square(size), painter: _MarkPainter(t, third)),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.t, this.third);

  final double t;
  final Color third;

  @override
  void paint(Canvas canvas, Size size) {
    final gap = size.width * 0.08;
    final width = (size.width - 2 * gap) / 3;
    final bars = [(0.58, mint, 0.0), (1.0, gold, 0.2), (0.38, third, 0.4)];
    for (final (i, (height, color, delay)) in bars.indexed) {
      final grow = Curves.easeOutBack.transform(((t - delay) / 0.6).clamp(0.0, 1.0));
      final top = size.height * (1 - height * grow);
      canvas.drawRRect(
        RRect.fromLTRBR(
          i * (width + gap),
          top,
          i * (width + gap) + width,
          max(top, size.height),
          Radius.circular(width * 0.28),
        ),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => oldDelegate.t != t;
}

/// Adın baş harfleri. Renk kişiye göre sabittir.
class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 44, this.ring});

  static const _colors = [
    Color(0xFF9BE7C4), Color(0xFFFFD98A), Color(0xFFFFB3A6), //
    Color(0xFFA9D6F5), Color(0xFFD3C6F2), Color(0xFFCFE38F),
  ];

  final String name;
  final double size;
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final initials = words.take(2).map((w) => upperFirst(w.characters.first)).join();
    final hash = name.codeUnits.fold(7, (h, unit) => (h * 31 + unit) & 0x7fffffff);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _colors[hash % _colors.length],
          shape: BoxShape.circle,
          border: ring == null ? null : Border.all(color: ring!, width: size * 0.07),
        ),
        child: Text(
          initials,
          textScaler: TextScaler.noScaling,
          style: scoreStyle.copyWith(fontSize: size * 0.4, color: pine),
        ),
      ),
    );
  }
}

/// Zorluk: renkle değil, dolu çubuk sayısıyla.
class DifficultyBars extends StatelessWidget {
  const DifficultyBars(this.level, {super.key, required this.color, this.size = 16});

  /// 1 kolay, 3 zor.
  final int level;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: size,
      height: size,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 1; i <= 3; i++)
            Container(
              width: size * 0.25,
              height: size * (0.25 + 0.25 * i),
              decoration: BoxDecoration(
                color: i <= level ? color : color.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    ),
  );
}
