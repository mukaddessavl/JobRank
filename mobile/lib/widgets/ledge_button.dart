import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Altında kalınlığı olan, basınca çöken yüzey.
class LedgeSurface extends StatefulWidget {
  const LedgeSurface({
    super.key,
    required this.onTap,
    required this.child,
    this.color = mint,
    this.edge = mintEdge,
    this.radius = 18,
    this.depth = 5,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
  });

  /// Null ise devre dışıdır.
  final VoidCallback? onTap;
  final Widget child;
  final Color color;
  final Color edge;
  final double radius;
  final double depth;
  final EdgeInsets padding;

  @override
  State<LedgeSurface> createState() => _LedgeSurfaceState();
}

class _LedgeSurfaceState extends State<LedgeSurface> {
  static const _press = Duration(milliseconds: 70);
  bool _down = false;

  void _set(bool down) {
    if (widget.onTap != null && _down != down) setState(() => _down = down);
  }

  void _tap() {
    HapticFeedback.lightImpact();
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.radius);
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: enabled ? _tap : null,
        child: Stack(
          children: [
            Positioned.fill(
              top: widget.depth,
              child: DecoratedBox(
                decoration: BoxDecoration(color: widget.edge, borderRadius: radius),
              ),
            ),
            AnimatedPadding(
              duration: _press,
              padding: EdgeInsets.only(
                top: _down ? widget.depth : 0,
                bottom: _down ? 0 : widget.depth,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 60),
                width: double.infinity,
                padding: widget.padding,
                decoration: BoxDecoration(color: widget.color, borderRadius: radius),
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ekranın ana eylemi.
class LedgeButton extends StatelessWidget {
  const LedgeButton({super.key, required this.label, required this.onTap, this.icon});

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final scheme = Theme.of(context).colorScheme;
    final ink = enabled ? pine : scheme.onSurfaceVariant;
    return LedgeSurface(
      onTap: onTap,
      color: enabled ? mint : scheme.surfaceContainerHigh,
      edge: enabled ? mintEdge : scheme.surfaceContainerHighest,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[Icon(icon, color: ink, size: 26), const SizedBox(width: 8)],
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: scoreStyle.copyWith(fontSize: 21, color: ink),
            ),
          ),
        ],
      ),
    );
  }
}
