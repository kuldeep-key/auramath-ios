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
