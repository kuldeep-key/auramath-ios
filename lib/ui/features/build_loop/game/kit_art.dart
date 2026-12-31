import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'gfx.dart';

// The town's scenery, drawn in code after Apoorv's town mock of 15 Dec:
// soft clay trees, round bushes, flower beds, little flowers, stepping
// stones and lamps. Each is drawn once into a picture, standing on its
// own base point, and stamped wherever the town wants one.
//
// A stand-in: the mock is one flat picture, so none of this could be cut
// out of it. When the real files come, a kind that has a sprite can be
// drawn from that instead.

class KitArt {
  final _pictures = <String, ui.Picture>{};

  static const kinds = [
    'tree-a',
    'tree-b',
    'tree-c',
    'bush-a',
    'bush-b',
    'bush-c',
    'bed-a',
    'bed-b',
    'flowers-a',
    'flowers-b',
    'stones',
    'lamp',
    'grass-a',
    'grass-b',
  ];

  /// Draws [kind] standing on [at]. [far] is the same thing through the
  /// haze over land nobody has explored; [lean] tips it about its foot
  /// (a tree in a breeze), in radians.
  void draw(
    Canvas canvas,
    String kind,
    Offset at, {
    bool far = false,
    double lean = 0,
  }) {
    final picture = _pictures['$kind${far ? '~' : ''}'] ??= _record(kind, far);
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (lean != 0) canvas.rotate(lean);
    canvas.drawPicture(picture);
    canvas.restore();
  }

  ui.Picture _record(String kind, bool far) {
    final rec = ui.PictureRecorder();
    _Pen(Canvas(rec), far).draw(kind);
    return rec.endRecording();
  }
}

const _trunk = Color(0xFF8A5A2B);
const _leaf = Color(0xFF57A548);
const _leafDk = Color(0xFF3F8F3F);
const _leafLt = Color(0xFF6FBB56);
const _bush = Color(0xFF3F9645);
const _bushLt = Color(0xFF4FA64A);
const _soil = Color(0xFF8A5A35);
const _soilDk = Color(0xFF6E4526);
const _stone = Color(0xFFEADCC2);
const _stoneDk = Color(0xFFC9B99A);
const _post = Color(0xFF4B5456);
const _lantern = Color(0xFFD9654A);
const _petals = [
  Color(0xFFF06C8E),
  Color(0xFFFFC94D),
  Color(0xFFFFF3DC),
  Color(0xFFA77BD0),
  Color(0xFFF08A4B),
];

class _Pen {
  _Pen(this.g, this.far);
  final Canvas g;
  final bool far;

  Color _c(Color c) => far ? mix(c, TownColors.haze, 0.55) : c;

  void _shadow(double w, double h, [double dx = 0]) => g.drawOval(
    Rect.fromCenter(center: Offset(dx, 0.5), width: w, height: h),
    flat(const Color(0xFF2F6B1F), far ? 0.1 : 0.26),
  );

  void _ball(double x, double y, double r, Color c) =>
      g.drawCircle(Offset(x, y), r, ball(_c(c), Offset(x, y), r));

  void draw(String kind) => switch (kind) {
    'tree-a' => _tree(const [
      (-7.5, -29.0, 11.5, _leafDk),
      (7.0, -27.0, 11.0, _leaf),
      (0.0, -39.0, 13.0, _leaf),
      (-3.0, -42.0, 8.0, _leafLt),
    ]),
    'tree-b' => _tree(const [
      (-8.5, -31.0, 12.5, _leafDk),
      (9.0, -32.0, 12.0, _leafDk),
      (0.5, -34.0, 12.0, _leaf),
      (1.0, -46.0, 13.5, _leaf),
      (-3.0, -49.0, 8.5, _leafLt),
    ], tall: 26),
    'tree-c' => _tree(const [
      (6.0, -24.0, 9.0, _leafDk),
      (-1.0, -30.0, 12.5, _leaf),
      (-4.0, -33.0, 7.5, _leafLt),
    ], tall: 19),
    'bush-a' => _bushes(const [(0.0, -5.5, 7.0, _bush)]),
    'bush-b' => _bushes(const [
      (-4.2, -4.6, 5.8, _bush),
      (4.0, -5.6, 6.6, _bushLt),
    ]),
    'bush-c' => _bushes(const [
      (-6.0, -4.0, 5.4, _bush),
      (6.0, -4.2, 5.4, _bush),
      (0.0, -7.0, 6.8, _bushLt),
    ]),
    'bed-a' => _bed(10, const [
      (-5.5, -3.0, 0),
      (-1.5, -5.2, 1),
      (3.0, -4.6, 3),
      (6.0, -2.4, 2),
      (1.0, -1.6, 4),
      (-3.0, -0.6, 2),
    ]),
    'bed-b' => _bed(7.5, const [
      (-3.6, -2.6, 1),
      (0.4, -4.4, 0),
      (3.8, -2.4, 3),
      (0.2, -1.0, 2),
    ]),
    'flowers-a' => _flowers(const [
      (-3.2, 0.0, 0),
      (0.0, -1.2, 1),
      (3.4, 0.4, 3),
    ]),
    'flowers-b' => _flowers(const [
      (-2.0, 0.2, 2),
      (1.8, -0.8, 0),
      (4.6, 0.6, 4),
    ]),
    'stones' => _stones(),
    'lamp' => _lamp(),
    // tufts of long grass, for the cows to graze
    'grass-a' => _grass(const [
      (-4.0, -0.3),
      (-1.6, -0.6),
      (0.6, 0.0),
      (2.8, -0.4),
      (4.6, 0.2),
    ]),
    'grass-b' => _grass(const [(-2.6, 0.0), (0.0, -0.5), (2.4, 0.1)]),
    _ => null,
  };

  void _tree(List<(double, double, double, Color)> crown, {double tall = 23}) {
    _shadow(30, 11);
    final trunk = roundPoly([
      const Offset(-3.6, 0),
      Offset(-2.3, -tall),
      Offset(2.3, -tall),
      const Offset(3.9, 0),
    ], 1.6);
    g.drawPath(trunk, clay(_c(_trunk), trunk.getBounds()));
    for (final (x, y, r, c) in crown) {
      _ball(x, y, r, c);
    }
  }

  void _bushes(List<(double, double, double, Color)> domes) {
    _shadow(domes.length * 7.0 + 9, 6);
    for (final (x, y, r, c) in domes) {
      _ball(x, y, r, c);
    }
  }

  void _bed(double half, List<(double, double, int)> blooms) {
    final under = Rect.fromCenter(
      center: const Offset(0, -0.4),
      width: half * 2,
      height: half * 1.1,
    );
    g.drawOval(under, flat(_c(_soilDk)));
    final top = under.shift(const Offset(0, -2));
    g.drawOval(top, clay(_c(_soil), top));
    for (final (x, y, n) in blooms) {
      _ball(x, y - 2.4, 2.5, _petals[n]);
    }
  }

  void _flowers(List<(double, double, int)> blooms) {
    final stem = Paint()
      ..color = _c(_leafDk)
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round;
    for (final (x, y, n) in blooms) {
      g.drawLine(Offset(x, y), Offset(x, y - 4.2), stem);
      _ball(x, y - 5, 1.8, _petals[n]);
    }
  }

  void _stones() {
    for (final (x, y, w) in const [(-4.5, -0.5, 9.0), (5.0, 2.4, 8.0)]) {
      final r = Rect.fromCenter(
        center: Offset(x, y),
        width: w,
        height: w * 0.54,
      );
      g.drawOval(r.shift(const Offset(0, 1.1)), flat(_c(_stoneDk)));
      g.drawOval(r, clay(_c(_stone), r));
    }
  }

  /// Blades fanning out from a foot at each (x, y): taller in the
  /// middle, a darker and a lighter green, so a tuft has some depth.
  void _grass(List<(double, double)> feet) {
    _shadow(feet.length * 2.6 + 6, 3.2);
    for (final (k, (x, y)) in feet.indexed) {
      final h = 7.5 - (x.abs() * 0.45) + (k.isEven ? 1.2 : 0);
      final lean = x * 0.18 + (k.isEven ? -0.8 : 0.8);
      final blade = Path()
        ..moveTo(x - 1.3, y)
        ..quadraticBezierTo(x - 0.6, y - h * 0.6, x + lean, y - h)
        ..quadraticBezierTo(x + 0.4, y - h * 0.55, x + 1.3, y)
        ..close();
      g.drawPath(
        blade,
        flat(_c(k.isEven ? const Color(0xFF3E9A3A) : const Color(0xFF5DB64A))),
      );
    }
  }

  void _lamp() {
    _shadow(9, 3.6);
    final base = Rect.fromCenter(
      center: const Offset(0, -0.6),
      width: 6,
      height: 3,
    );
    g.drawOval(base, flat(_c(shade(_post, 0.8))));
    final post = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-1.3, -22, 2.6, 21.6),
      const Radius.circular(1.3),
    );
    g.drawRRect(post, clay(_c(_post), post.outerRect));
    final cap = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-3.5, -29.5, 7, 8.4),
      const Radius.circular(3),
    );
    g.drawRRect(cap, clay(_c(_lantern), cap.outerRect));
    g.drawCircle(const Offset(0, -30.4), 1.3, flat(_c(shade(_lantern, 0.86))));
  }
}
