import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../theme/tokens.dart';

/// A mark on a bar besides its colour (NFR-03, audit 1 Dec): bar A's
/// stripes and bar B's dots, with the grown-up's "Patterns on the bars".
enum BarPattern { none, stripes, dots }

/// One bar of the model: rounded on top, square-ish at the base, with an
/// inset shade along the bottom and the prototype's soft light stripe
/// (`.bar::after`: 8 wide, 12 in, white at 35 %). Figma: Prototype parts › Bar.
class Bar extends StatelessWidget {
  const Bar({
    super.key,
    required this.color,
    this.child,
    this.across = false,
    this.childAlignment = Alignment.center,
    this.pattern = BarPattern.none,
  });

  final Color color;
  final Widget? child;

  /// Lying across (a weight story): rounded on the right, the stripe along.
  final bool across;

  /// Where [child] sits: the prototype puts B's "? cm" near the top.
  final Alignment childAlignment;

  /// Drawn over the colour, so the two bars differ without it.
  final BarPattern pattern;

  static const _stripe = Color(0x59FFFFFF);

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: pattern == BarPattern.none ? Clip.none : Clip.antiAlias,
    decoration: BoxDecoration(
      color: color,
      borderRadius: across
          ? const BorderRadius.horizontal(
              left: Radius.circular(AuraRadii.barBottom),
              right: Radius.circular(AuraRadii.barTop),
            )
          : const BorderRadius.vertical(
              top: Radius.circular(AuraRadii.barTop),
              bottom: Radius.circular(AuraRadii.barBottom),
            ),
    ),
    foregroundDecoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AuraColors.barShade, width: 6)),
    ),
    child: LayoutBuilder(
      builder: (context, box) {
        // the stripe only where there's room for it
        final stripe = across
            ? box.maxWidth > 40 && box.maxHeight > 24
            : box.maxHeight > 36 && box.maxWidth > 28;
        return Stack(
          fit: StackFit.expand,
          children: [
            if (pattern != BarPattern.none)
              CustomPaint(
                key: ValueKey('pattern-${pattern.name}'),
                painter: _PatternPainter(pattern),
              ),
            if (stripe)
              Positioned(
                left: across ? 10 : 12,
                top: 10,
                right: across ? 16 : null,
                bottom: across ? null : 16,
                width: across ? null : 8,
                height: across ? 8 : null,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _stripe,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            if (child case final c?) Align(alignment: childAlignment, child: c),
          ],
        );
      },
    ),
  );
}

/// Bar A's diagonal stripes or bar B's dots over the colour: dark stripes
/// (white ones vanish on yellow), white dots, each every 10 pt.
class _PatternPainter extends CustomPainter {
  _PatternPainter(this.pattern);

  final BarPattern pattern;

  @override
  void paint(Canvas canvas, Size size) {
    switch (pattern) {
      case BarPattern.none:
        return;
      case BarPattern.stripes:
        final paint = Paint()
          ..color = const Color(0x383A2600)
          ..strokeWidth = 3;
        for (var x = -size.height; x < size.width; x += 10) {
          canvas.drawLine(
            Offset(x, size.height),
            Offset(x + size.height, 0),
            paint,
          );
        }
      case BarPattern.dots:
        final paint = Paint()..color = const Color(0x66FFFFFF);
        for (var y = 5.0; y < size.height; y += 10) {
          for (var x = 5.0; x < size.width; x += 10) {
            canvas.drawCircle(Offset(x, y), 2, paint);
          }
        }
    }
  }

  @override
  bool shouldRepaint(_PatternPainter old) => old.pattern != pattern;
}

/// A dashed drop zone with a quiet label. Figma: Prototype parts › Bar slot.
/// While a piece is on its way ([waiting]) it pulses blue (1.1 s); with the
/// piece over it ([hot]) it grows a touch and its edge goes solid.
class DashedSlot extends StatelessWidget {
  const DashedSlot({
    super.key,
    required this.label,
    this.waiting = false,
    this.hot = false,
  });

  final String label;
  final bool waiting;
  final bool hot;

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: hot && !calmMotion(context) ? 1.05 : 1,
    duration: const Duration(milliseconds: 300),
    child: Loop(
      key: ValueKey(waiting && !hot),
      period: const Duration(milliseconds: 1100),
      times: waiting && !hot ? null : 0,
      builder: (context, t, child) {
        final k = waiting && !hot ? halfway(t) : 0.0;
        final on = waiting || hot;
        return CustomPaint(
          painter: _DashPainter(
            on ? AuraColors.blue : AuraColors.blueInk,
            solid: hot,
          ),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: hot
                  ? Color.alphaBlend(
                      AuraColors.blue.withValues(alpha: 0.18),
                      AuraColors.white,
                    )
                  : Color.lerp(
                      on ? AuraColors.blueTint : AuraColors.soft,
                      Color.alphaBlend(
                        AuraColors.blue.withValues(alpha: 0.12),
                        AuraColors.white,
                      ),
                      k,
                    ),
              borderRadius: BorderRadius.circular(AuraRadii.barTop),
              boxShadow: [
                if (k > 0)
                  BoxShadow(
                    color: AuraColors.blue.withValues(alpha: 0.10 * k),
                    spreadRadius: 6 * k,
                  ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: AuraText.slotLabel,
      ),
    ),
  );
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color, {this.solid = false});

  final Color color;
  final bool solid;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(AuraRadii.barTop),
    );
    final paint = Paint()
      ..color = color.withValues(alpha: solid ? 1 : 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = solid ? 3 : 2.5;
    if (solid) return canvas.drawRRect(rrect, paint);
    for (final metric in (Path()..addRRect(rrect)).computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 12) {
        canvas.drawPath(metric.extractPath(d, d + 7), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) =>
      old.color != color || old.solid != solid;
}
