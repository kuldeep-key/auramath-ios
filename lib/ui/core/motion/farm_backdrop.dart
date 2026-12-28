import 'package:flutter/material.dart';

import 'motion.dart';

/// The farm valley's open sky: pale blue fading to mist, two clouds
/// drifting across, and the green hills along the bottom. Behind [child]
/// and deaf to taps. The town home and the child's pairing screens stand
/// on it, so the first screens a child sees look like the town.
class FarmBackdrop extends StatelessWidget {
  const FarmBackdrop({super.key, required this.child, this.hills = 200});

  final Widget child;

  /// How tall the hills are; 0 leaves only the sky.
  final double hills;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const DecoratedBox(decoration: BoxDecoration(gradient: farmSky)),
      const IgnorePointer(child: ExcludeSemantics(child: _Clouds())),
      if (hills > 0)
        Positioned(
          left: -80,
          right: -80,
          bottom: -40,
          child: IgnorePointer(child: FarmHills(height: hills)),
        ),
      child,
    ],
  );
}

/// The valley's sky, top to bottom.
const farmSky = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFFAED6E8), Color(0xFFE9F4F1)],
);

/// Three rolling green hills, light at the back, deep at the front.
class FarmHills extends StatelessWidget {
  const FarmHills({super.key, this.height = 260});

  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: height,
      child: CustomPaint(painter: _HillsPainter()),
    ),
  );
}

class _HillsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    void hill(Color c, double top, double phase) {
      final p = Path()..moveTo(0, h);
      p.lineTo(0, top + 30 * phase);
      p.cubicTo(w * 0.25, top - 40, w * 0.45, top + 40, w * 0.65, top);
      p.cubicTo(w * 0.8, top - 30, w * 0.9, top + 10, w, top - 10 * phase);
      p
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(p, Paint()..color = c);
    }

    hill(const Color(0xFFB9D98A), h * 0.15, 1);
    hill(const Color(0xFF8CC363), h * 0.4, 0.4);
    hill(const Color(0xFF6FAE4A), h * 0.62, -0.6);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Two soft clouds crossing the sky, one every 70 s and one every 95 s;
/// still when the child's device asks for calm motion.
class _Clouds extends StatelessWidget {
  const _Clouds();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final calm = calmMotion(context);
      Widget cloud(double top, double scale, Duration period, double start) =>
          calm
          ? Positioned(
              top: top,
              left: c.maxWidth * start,
              child: _Cloud(scale: scale),
            )
          : Loop(
              period: period,
              builder: (context, t, child) {
                final span = c.maxWidth + 200 * scale;
                final x = ((start + t) % 1) * span - 160 * scale;
                return Stack(
                  children: [Positioned(top: top, left: x, child: child!)],
                );
              },
              child: _Cloud(scale: scale),
            );
      return RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            cloud(c.maxHeight * 0.07, 1, const Duration(seconds: 70), 0.15),
            cloud(c.maxHeight * 0.2, 0.7, const Duration(seconds: 95), 0.65),
          ],
        ),
      );
    },
  );
}

class _Cloud extends StatelessWidget {
  const _Cloud({required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 150 * scale,
    height: 56 * scale,
    child: CustomPaint(painter: _CloudPainter()),
  );
}

class _CloudPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final paint = Paint()..color = const Color(0xBFFFFFFF);
    canvas
      ..drawRRect(
        RRect.fromLTRBR(0, h * 0.45, w, h, Radius.circular(h * 0.3)),
        paint,
      )
      ..drawCircle(Offset(w * 0.35, h * 0.5), h * 0.38, paint)
      ..drawCircle(Offset(w * 0.62, h * 0.42), h * 0.42, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
