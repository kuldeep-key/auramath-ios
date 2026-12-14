import 'package:flutter/material.dart';

// DEV SLICE (flag `build_loop`) — the town's art, DRAWN in code (no image
// assets). Warm cartoon-isometric look for "Maple Hill": shaded ground
// tiles, layered trees, little houses/shops with pitched roofs and soft
// shadows, a pond, and fenced foundations for not-yet-built plots. All
// functions draw in a LOCAL space whose origin (0,0) is the tile centre,
// matching the Flame components that call them.
//
// Apoorv's real sprites can still override per kind (see town_sprites.dart
// INJECTION POINT); these drawn defaults are meant to look good on their own.
abstract final class TownArt {
  // ---- palette ----------------------------------------------------------
  static const grassTop = Color(0xFFA6DE8E);
  static const grassBottom = Color(0xFF6FBE5B);
  static const grassSide = Color(0xFF4E9E43);
  static const grassBlade = Color(0x335B9E3F);

  static const pathTop = Color(0xFFEAD9A8);
  static const pathBottom = Color(0xFFD4BC82);
  static const pathSide = Color(0xFFB59656);

  static const waterTop = Color(0xFF9BD8F2);
  static const waterBottom = Color(0xFF5FB2DC);
  static const waterSide = Color(0xFF3E8FC0);
  static const waterRim = Color(0xFFCDEEFB);

  static const wallLight = Color(0xFFF3E4C6);
  static const wallShadow = Color(0xFFD8C49E);
  static const trunk = Color(0xFF8A5A33);
  static const canopyDark = Color(0xFF3E8E4F);
  static const canopyMid = Color(0xFF5BB96A);
  static const canopyLight = Color(0xFF86D98A);
  static const door = Color(0xFF7A4B2A);
  static const window = Color(0xFFBDE8FF);
  static const shadow = Color(0x33000000);

  static const roofRed = Color(0xFFE2574C);
  static const roofTeal = Color(0xFF3FB5A6);
  static const roofOrange = Color(0xFFEE9F3E);

  static const soilTop = Color(0xFFC9A273);
  static const soilRow = Color(0xFF8C5E36);
  static const post = Color(0xFF9B7A4E);

  // ---- helpers ----------------------------------------------------------
  static Offset _up(Offset p, double d) => Offset(p.dx, p.dy - d);
  static Path _poly(List<Offset> pts) {
    final p = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final o in pts.skip(1)) {
      p.lineTo(o.dx, o.dy);
    }
    return p..close();
  }

  /// A soft elliptical ground shadow centred at [c].
  static void _shadow(Canvas canvas, Offset c, double rx, double ry) {
    canvas.drawOval(
      Rect.fromCenter(center: c, width: rx * 2, height: ry * 2),
      Paint()
        ..color = shadow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
  }

  // ---- ground tiles -----------------------------------------------------
  /// [corners] are [top, right, bottom, left] (Offsets) of the tile top
  /// face, around the local origin.
  static void tile(
    Canvas canvas,
    List<Offset> corners, {
    required Color top,
    required Color bottom,
    required Color side,
    double depth = 8,
  }) {
    final t = corners[0], r = corners[1], b = corners[2], l = corners[3];
    final down = Offset(0, depth);
    // two front side faces (left and right), going down from the front
    // edges; the right one a touch darker for depth
    canvas
      ..drawPath(
        _poly([l, b, b + down, l + down]),
        Paint()..color = side,
      )
      ..drawPath(
        _poly([b, r, r + down, b + down]),
        Paint()..color = Color.alphaBlend(const Color(0x22000000), side),
      );
    // top face with a soft vertical gradient
    final rect = Rect.fromLTRB(l.dx, t.dy, r.dx, b.dy);
    canvas.drawPath(
      _poly([t, r, b, l]),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ).createShader(rect),
    );
  }

  static void grass(Canvas canvas, List<Offset> corners) {
    tile(canvas, corners, top: grassTop, bottom: grassBottom, side: grassSide);
    // a few blades for texture
    final blade = Paint()
      ..color = grassBlade
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (final o in const [Offset(-10, 2), Offset(8, -2), Offset(0, 6)]) {
      canvas.drawLine(o, Offset(o.dx, o.dy - 5), blade);
    }
  }

  static void path(Canvas canvas, List<Offset> corners) =>
      tile(canvas, corners, top: pathTop, bottom: pathBottom, side: pathSide);

  static void water(Canvas canvas, List<Offset> corners) {
    tile(
      canvas,
      corners,
      top: waterTop,
      bottom: waterBottom,
      side: waterSide,
      depth: 6,
    );
    final t = corners[0], r = corners[1], l = corners[3];
    // a bright rim along the top two edges, and a little sparkle
    canvas.drawPath(
      Path()
        ..moveTo(l.dx, l.dy)
        ..lineTo(t.dx, t.dy)
        ..lineTo(r.dx, r.dy),
      Paint()
        ..color = waterRim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    final sparkle = Paint()
      ..color = waterRim
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawArc(Rect.fromCircle(center: const Offset(-6, 2), radius: 5),
          3.6, 1.2, false, sparkle)
      ..drawArc(Rect.fromCircle(center: const Offset(8, -2), radius: 4),
          3.6, 1.2, false, sparkle);
  }

  // ---- props ------------------------------------------------------------
  /// A rounded, layered tree sitting on the tile at the local origin.
  static void tree(Canvas canvas) {
    _shadow(canvas, const Offset(0, 6), 16, 6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, -6), width: 7, height: 20),
        const Radius.circular(3),
      ),
      Paint()..color = trunk,
    );
    void blob(Offset c, double r, Color col) =>
        canvas.drawCircle(c, r, Paint()..color = col);
    blob(const Offset(0, -26), 16, canopyDark);
    blob(const Offset(-8, -22), 11, canopyMid);
    blob(const Offset(8, -24), 10, canopyMid);
    blob(const Offset(-3, -30), 8, canopyLight);
  }

  // ---- buildings --------------------------------------------------------
  /// An isometric little house on the tile footprint [corners]
  /// ([top,right,bottom,left]), with a pitched hip roof in [roof]. [grow]
  /// 0→1 scales the building up for the build-on-complete pop.
  static void house(
    Canvas canvas,
    List<Offset> corners, {
    required Color roof,
    double grow = 1,
    bool shop = false,
  }) {
    canvas.save();
    canvas.scale(grow.clamp(0.0, 1.0));
    final t = corners[0], r = corners[1], b = corners[2], l = corners[3];
    final wallH = shop ? 30.0 : 24.0;
    final roofH = shop ? 20.0 : 18.0;
    _shadow(canvas, Offset(b.dx + 4, b.dy + 2), 30, 10);

    // walls: front-left (light) and front-right (shadow)
    canvas
      ..drawPath(
        _poly([l, b, _up(b, wallH), _up(l, wallH)]),
        Paint()..color = wallLight,
      )
      ..drawPath(
        _poly([b, r, _up(r, wallH), _up(b, wallH)]),
        Paint()..color = wallShadow,
      );

    // door on the front-left face, a window on the front-right face
    final doorMid = Offset.lerp(l, b, 0.5)!;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(doorMid.dx - 5, doorMid.dy - wallH + 2, 10, wallH - 4),
        topLeft: const Radius.circular(5),
        topRight: const Radius.circular(5),
      ),
      Paint()..color = door,
    );
    final winMid = Offset.lerp(b, r, 0.5)!;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(winMid.dx, winMid.dy - wallH * 0.6),
          width: 11,
          height: 10,
        ),
        const Radius.circular(2),
      ),
      Paint()
        ..color = window
        ..style = PaintingStyle.fill,
    );

    if (shop) {
      // a bright awning/sign band across the front
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(doorMid.dx - 10, doorMid.dy - wallH - 1, 34, 7),
          const Radius.circular(3),
        ),
        Paint()..color = roofOrange,
      );
    }

    // roof: hip roof — the top-face corners raised by wallH, apex above centre
    final tr = _up(t, wallH), rr = _up(r, wallH);
    final br = _up(b, wallH), lr = _up(l, wallH);
    final apex = Offset((tr.dx + br.dx) / 2, (tr.dy + br.dy) / 2 - roofH);
    final roofDark = Color.alphaBlend(const Color(0x33000000), roof);
    final roofLight = Color.alphaBlend(const Color(0x33FFFFFF), roof);
    canvas
      // back faces first
      ..drawPath(_poly([tr, rr, apex]), Paint()..color = roofDark)
      ..drawPath(_poly([lr, tr, apex]), Paint()..color = roofDark)
      // front faces on top
      ..drawPath(_poly([rr, br, apex]), Paint()..color = roofLight)
      ..drawPath(_poly([br, lr, apex]), Paint()..color = roof);

    if (!shop) {
      // a little chimney on the back-right roof slope
      canvas.drawRect(
        Rect.fromLTWH(rr.dx - 10, apex.dy + 2, 6, 12),
        Paint()..color = wallShadow,
      );
    }
    canvas.restore();
  }

  /// A tilled farm patch on [corners]: soil diamond, planted rows of
  /// sprouts, and a low fence. Decorative scenery.
  static void farm(Canvas canvas, List<Offset> corners) {
    final t = corners[0], r = corners[1], b = corners[2], l = corners[3];
    canvas.drawPath(_poly([t, r, b, l]), Paint()..color = soilTop);
    // furrow rows parallel to the left edge
    final row = Paint()
      ..color = soilRow
      ..strokeWidth = 2;
    for (final f in const [0.3, 0.5, 0.7]) {
      final a = Offset.lerp(l, t, f)!;
      final c = Offset.lerp(b, r, f)!;
      canvas.drawLine(a, c, row);
      // sprouts along the row
      final sprout = Paint()
        ..color = canopyMid
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      for (final g in const [0.3, 0.6, 0.85]) {
        final s = Offset.lerp(a, c, g)!;
        canvas.drawLine(s, Offset(s.dx, s.dy - 5), sprout);
      }
    }
    // four corner fence posts
    for (final p in [t, r, b, l]) {
      canvas.drawRect(
        Rect.fromCenter(center: Offset(p.dx, p.dy - 4), width: 3, height: 8),
        Paint()..color = post,
      );
    }
  }

  /// A not-yet-built plot: a flat foundation with wooden corner posts and a
  /// dashed top outline (the "to build" state).
  static void foundation(Canvas canvas, List<Offset> corners) {
    final t = corners[0], r = corners[1], b = corners[2], l = corners[3];
    canvas.drawPath(
      _poly([t, r, b, l]),
      Paint()..color = const Color(0xFFC9B38A),
    );
    // dashed outline
    final dash = Paint()
      ..color = post
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final edges = [
      [t, r],
      [r, b],
      [b, l],
      [l, t],
    ];
    for (final e in edges) {
      const seg = 6;
      final v = e[1] - e[0];
      final len = v.distance;
      final dir = v / len;
      for (double d = 0; d < len; d += seg * 2) {
        final a = e[0] + dir * d;
        final c = e[0] + dir * (d + seg).clamp(0, len);
        canvas.drawLine(a, c, dash);
      }
    }
    // corner posts, slightly raised
    for (final p in [t, r, b, l]) {
      canvas.drawRect(
        Rect.fromLTWH(p.dx - 2, p.dy - 10, 4, 12),
        Paint()..color = post,
      );
    }
  }
}
