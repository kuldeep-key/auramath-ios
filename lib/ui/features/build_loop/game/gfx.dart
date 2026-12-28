import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment, LinearGradient;

// Drawing helpers for the town, ported from the v5 demo's renderer: the
// isometric projection, the soft top-left-lit gradient every solid is
// filled with, and rounded polygons.

/// The town palette. The ground colours (grass, path, water, sand, haze)
/// are read off Apoorv's town mock of 15 Dec; the rest are the demo's.
abstract final class TownColors {
  static const grass = Color(0xFF72BF41);
  static const grassDk = Color(0xFF62B53D);
  static const meadow = Color(0xFF8ED35A);
  static const tuft = Color(0xFF3A8A2A);
  static const tuftLt = Color(0xFFB4E47C);
  static const dirt = Color(0xFFDDAE6E);
  static const dirtDk = Color(0xFFC2914F);
  static const soil = Color(0xFFB88A5C);
  static const soilDk = Color(0xFF93683F);
  static const water = Color(0xFFAED4DC);
  static const shore = Color(0xFFC9E3E8);
  static const haze = Color(0xFFA9C984);
  static const lawn = Color(0xFFA9DD7E);
  static const path = Color(0xFFF2DCB8);
  static const wood = Color(0xFFD79F63);
  static const woodDk = Color(0xFFA8743F);
  static const stone = Color(0xFFE4DED2);
  static const stoneDk = Color(0xFFBDB4A3);
  static const cream = Color(0xFFFFF1D6);
  static const butter = Color(0xFFFFE08A);
  static const roof = Color(0xFFEE7A5E);
  static const skyBlue = Color(0xFF7FB4FF);
  static const sun = Color(0xFFFFC94D);
  static const leaf = Color(0xFF5DBB63);
  static const leafDk = Color(0xFF3F9A4C);
  static const berry = Color(0xFFE86A92);
  static const plum = Color(0xFFA77BD0);
  static const ink = Color(0xFF23263A);
  // matte clay: the lightest the town goes is warm cream, never pure white
  // (J9 R2)
  static const white = Color(0xFFFFFAF0);
  static const blueprint = Color(0xFF5B8DEF);
  static const blueprintStroke = Color(0xFF3D73DB);
  static const sand = Color(0xFFE3CCA2);
  static const shadow = Color(0xFF3A2A1A);
}

/// World units → screen: a tile is 4 units; one unit is 8 px across and
/// 4 px down; height [z] lifts 11 px (the demo's `A`).
Offset iso(double a, double b, [double z = 0]) =>
    Offset((a - b) * 8, (a + b) * 4 - z * 11);

int _ch(double v) => v.round().clamp(0, 255);

/// Darken by multiplying each channel (the demo's `zr`).
Color shade(Color c, double t) => Color.fromARGB(
  255,
  _ch(c.r * 255 * t),
  _ch(c.g * 255 * t),
  _ch(c.b * 255 * t),
);

/// Lighten towards white (the demo's `Vr`).
Color tint(Color c, double t) {
  double f(double v) => v * 255 + (255 - v * 255) * t;
  return Color.fromARGB(255, _ch(f(c.r)), _ch(f(c.g)), _ch(f(c.b)));
}

/// Blend a → b (the demo's `Ri`).
Color mix(Color a, Color b, double n) => Color.fromARGB(
  255,
  _ch((a.r * (1 - n) + b.r * n) * 255),
  _ch((a.g * (1 - n) + b.g * n) * 255),
  _ch((a.b * (1 - n) + b.b * n) * 255),
);

/// The soft clay fill: lit from the top-left, a touch darker at the
/// bottom-right, in the shape's own bounds (the demo's `j`).
Paint clay(Color c, Rect bounds, {double alpha = 1}) {
  final g = LinearGradient(
    begin: const Alignment(-0.6, -1),
    end: const Alignment(0.6, 1),
    colors: [tint(c, 0.08), c, shade(c, 0.9)],
    stops: const [0, 0.55, 1],
  );
  final p = Paint()..shader = g.createShader(bounds);
  if (alpha < 1) p.color = Color.fromRGBO(0, 0, 0, alpha);
  return p;
}

Paint flat(Color c, [double alpha = 1]) =>
    Paint()..color = c.withValues(alpha: alpha);

/// A clay ball: a round thing lit from the top-left.
Paint ball(Color c, Offset centre, double r) => Paint()
  ..shader = Gradient.radial(
    centre + Offset(-r * 0.35, -r * 0.42),
    r * 1.55,
    [tint(c, 0.2), c, shade(c, 0.78)],
    const [0, 0.5, 1],
  );

/// A polygon with every corner rounded by [r] (the demo's `roundShape`).
Path roundPoly(List<Offset> pts, double r) {
  final path = Path();
  final n = pts.length;
  for (var i = 0; i < n; i++) {
    final p = pts[i];
    final prev = pts[(i - 1 + n) % n];
    final next = pts[(i + 1) % n];
    final d1 = (prev - p).distance;
    final d2 = (next - p).distance;
    if (d1 == 0 || d2 == 0) continue;
    final k = math.min(r, math.min(d1, d2) / 2);
    final a = p + (prev - p) / d1 * k;
    final b = p + (next - p) / d2 * k;
    if (i == 0) {
      path.moveTo(a.dx, a.dy);
    } else {
      path.lineTo(a.dx, a.dy);
    }
    path.quadraticBezierTo(p.dx, p.dy, b.dx, b.dy);
  }
  path.close();
  return path;
}

Path poly(List<Offset> pts) => Path()..addPolygon(pts, true);

void fillClay(Canvas canvas, Path path, Color c, {double alpha = 1}) =>
    canvas.drawPath(path, clay(c, path.getBounds(), alpha: alpha));

/// An isometric box at (x, y, z) of size (w, d, h) world units, in [c]
/// (the demo's `Kr`): a dark silhouette, then the right, front and top faces.
void isoBox(
  Canvas canvas,
  double x,
  double y,
  double z,
  double w,
  double d,
  double h,
  Color c,
) {
  final l = x + w, u = y + d, top = z + h;
  final f = [2.6, math.min(w, d) * 1.2, h * 11 * 0.3].reduce(math.min);
  canvas.drawPath(
    roundPoly([
      iso(x, y, top),
      iso(l, y, top),
      iso(l, y, z),
      iso(l, u, z),
      iso(x, u, z),
      iso(x, u, top),
    ], f + 1),
    flat(shade(c, 0.7)),
  );
  fillClay(
    canvas,
    roundPoly([iso(l, y, z), iso(l, u, z), iso(l, u, top), iso(l, y, top)], f),
    shade(c, 0.86),
  );
  fillClay(
    canvas,
    roundPoly([iso(x, u, z), iso(l, u, z), iso(l, u, top), iso(x, u, top)], f),
    shade(c, 0.74),
  );
  fillClay(
    canvas,
    roundPoly([
      iso(x, y, top),
      iso(l, y, top),
      iso(l, u, top),
      iso(x, u, top),
    ], f),
    tint(c, 0.06),
  );
}

/// The demo's seeded generator (a Lehmer LCG), so the scatter of trees and
/// tufts lands exactly where the demo puts it.
class Lcg {
  Lcg(this._n);
  int _n;
  double next() {
    _n = (_n * 16807) % 2147483647;
    return _n / 2147483647;
  }
}

double lerp(double a, double b, double t) => a + (b - a) * t;

/// The demo's easings.
abstract final class Ease {
  static double outCubic(double e) => 1 - math.pow(1 - e, 3).toDouble();
  static double inOutCubic(double e) =>
      e < 0.5 ? 4 * e * e * e : 1 - math.pow(-2 * e + 2, 3) / 2;
  static double outBack(double e) =>
      1 +
      2.70158 * math.pow(e - 1, 3).toDouble() +
      1.70158 * math.pow(e - 1, 2).toDouble();
}
