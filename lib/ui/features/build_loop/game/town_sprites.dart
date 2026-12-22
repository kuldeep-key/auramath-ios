import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;

// The town's art: the demo's clay sprites (Apoorv's library), rasterised
// from the demo's own SVGs to WebP at build time (see assets/town). Each
// has an anchor (ox, oy) inside its (w, h) box, in the demo's units, so a
// sprite stands on the tile it belongs to exactly as in the demo.

class SpriteMeta {
  const SpriteMeta(this.file, this.ox, this.oy, this.w, this.h);
  final String file;
  final double ox, oy, w, h;
}

/// Where a clay figure's legs are in its picture, as parts of the picture
/// (0..1 across and down it), so they can be walked: where the hip line
/// is, where the two legs part, each leg's hip, how far a leg swings
/// between one step and the next (radians), and how much the swinging
/// foot leaves the ground.
class FigureRig {
  const FigureRig({
    required this.hip,
    required this.split,
    required this.farHip,
    required this.nearHip,
    required this.swing,
    this.lift = 0,
    this.still,
  });
  final double hip, split, swing, lift;
  final ui.Offset farHip, nearHip;

  /// A patch below the hip line that belongs to the body, not to a leg (a
  /// hand hanging by the hip): drawn where it is, over the legs.
  final ui.Rect? still;
}

class TownSprites {
  TownSprites._(this._meta);

  static const _root = 'assets/town/';
  final Map<String, SpriteMeta> _meta;
  final Map<String, ui.Image> _images = {};
  final Map<String, Future<ui.Image?>> _loading = {};

  static Future<TownSprites> open() async {
    final raw =
        jsonDecode(await rootBundle.loadString('${_root}data/sprites.json'))
            as Map<String, dynamic>;
    return TownSprites._({
      for (final e in raw.entries)
        e.key: SpriteMeta(
          e.value['f'] as String,
          (e.value['ox'] as num).toDouble(),
          (e.value['oy'] as num).toDouble(),
          (e.value['w'] as num).toDouble(),
          (e.value['h'] as num).toDouble(),
        ),
    });
  }

  bool has(String key) => _meta.containsKey(key);
  SpriteMeta? meta(String key) => _meta[key];
  String assetPath(String key) => '$_root${_meta[key]!.file}';

  /// The decoded image, or null while it loads (asking starts the load).
  ui.Image? image(String key) {
    final i = _images[key];
    if (i == null) load(key);
    return i;
  }

  Future<ui.Image?> load(String key) {
    final m = _meta[key];
    if (m == null) return Future.value();
    return _loading[key] ??= () async {
      try {
        final data = await rootBundle.load('$_root${m.file}');
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        return _images[key] = frame.image;
      } catch (_) {
        return null;
      }
    }();
  }

  Future<void> loadAll(Iterable<String> keys) => Future.wait(keys.map(load));

  /// Every sprite of one catalogue building (`cat-<art>` and its stages).
  Future<void> loadBuilding(String art) => loadAll(
    _meta.keys.where((k) => k == 'cat-$art' || k.startsWith('cat-$art-')),
  );

  /// Draws a figure standing on [at]: turned by [face] (1 as drawn, -1
  /// the other way, between the two a paper-thin turn), leaning by [tilt]
  /// about its feet, and, with a [rig], its legs at [stride] of a step.
  ///
  /// The legs are the one picture's own, moved: below the hip the figure
  /// is cut into its two legs, and each swings whole from its hip, as a
  /// leg does. At 1 they are as drawn (one foot forward); at 0 they pass;
  /// at -1 the other foot is forward.
  void drawFigure(
    ui.Canvas canvas,
    String key,
    ui.Offset at,
    double unit, {
    double face = 1,
    double tilt = 0,
    double? stride,
    FigureRig? rig,
    double opacity = 1,
    ui.BlendMode blend = ui.BlendMode.srcOver,
  }) {
    if (opacity <= 0) return;
    final m = _meta[key];
    final img = image(key);
    if (m == null || img == null) return;
    // never edge-on: a figure of no width is a flicker
    final f = face.abs() < 0.14 ? (face < 0 ? -0.14 : 0.14) : face;
    final w = m.w * unit, h = m.h * unit;
    final left = -m.ox * unit, top = -m.oy * unit;
    final iw = img.width.toDouble(), ih = img.height.toDouble();
    final paint = ui.Paint()
      ..filterQuality = ui.FilterQuality.medium
      ..color = ui.Color.fromRGBO(0, 0, 0, opacity.clamp(0.0, 1.0))
      ..blendMode = blend;
    // a part of the picture, where it belongs on the figure
    void part(double x0, double y0, double x1, double y1) =>
        canvas.drawImageRect(
          img,
          ui.Rect.fromLTRB(iw * x0, ih * y0, iw * x1, ih * y1),
          ui.Rect.fromLTRB(
            left + w * x0,
            top + h * y0,
            left + w * x1,
            top + h * y1,
          ),
          paint,
        );
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (tilt != 0) canvas.rotate(tilt);
    canvas.scale(f, 1);
    if (stride == null || rig == null) {
      part(0, 0, 1, 1);
      canvas.restore();
      return;
    }
    // how far through the change of feet: 0 as drawn, 1 the other way
    final across = (1 - stride) / 2;
    void leg(ui.Offset hip, double x0, double x1, double turn, double drop) {
      final px = left + w * hip.dx, py = top + h * hip.dy;
      canvas.save();
      canvas.translate(px, py + h * drop * across);
      canvas.rotate(turn * across);
      canvas.translate(-px, -py);
      part(x0, rig.hip, x1, 1);
      canvas.restore();
    }

    // the far leg, then the near one over it, then the body over both
    // hips: the back leg swings forward and lifts, the front one swings
    // back and comes down
    leg(rig.farHip, 0, rig.split, -rig.swing, -rig.lift);
    leg(rig.nearHip, rig.split, 1, rig.swing, rig.lift);
    part(0, 0, 1, rig.hip);
    if (rig.still case final s?) part(s.left, s.top, s.right, s.bottom);
    canvas.restore();
  }

  /// Draws [key] with its anchor at [at], [unit] screen px per sprite unit.
  /// [scaleY] stretches it about the anchor (a wall that is 2.4 tall);
  /// [flipX] turns it to face the other way, about the anchor.
  void draw(
    ui.Canvas canvas,
    String key,
    ui.Offset at,
    double unit, {
    double scaleY = 1,
    double alpha = 1,
    bool flipX = false,
  }) {
    final m = _meta[key];
    final img = image(key);
    if (m == null || img == null) return;
    if (flipX) {
      canvas.save();
      canvas.translate(at.dx, 0);
      canvas.scale(-1, 1);
      canvas.translate(-at.dx, 0);
    }
    final dst = ui.Rect.fromLTWH(
      at.dx - m.ox * unit,
      at.dy - m.oy * unit * scaleY,
      m.w * unit,
      m.h * unit * scaleY,
    );
    final paint = ui.Paint()..filterQuality = ui.FilterQuality.medium;
    if (alpha < 1) paint.color = ui.Color.fromRGBO(0, 0, 0, alpha);
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      dst,
      paint,
    );
    if (flipX) canvas.restore();
  }

  /// The on-screen box [draw] would fill.
  ui.Rect bounds(String key, ui.Offset at, double unit, {double scaleY = 1}) {
    final m = _meta[key];
    if (m == null) return ui.Rect.fromLTWH(at.dx, at.dy, 0, 0);
    return ui.Rect.fromLTWH(
      at.dx - m.ox * unit,
      at.dy - m.oy * unit * scaleY,
      m.w * unit,
      m.h * unit * scaleY,
    );
  }
}
