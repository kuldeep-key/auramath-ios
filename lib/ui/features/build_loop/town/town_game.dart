import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/text.dart';
import 'package:flutter/material.dart';

import 'iso.dart';
import 'plot_component.dart';
import 'town_sprites.dart';

/// The isometric town — "Maple Hill" — rendered with Flame. A grid of
/// ground tiles (grass, a path, water, trees) with building plots the child
/// taps to open a job. Pan with a drag, pinch to zoom. All art is
/// placeholder (see town_sprites.dart); the solve loop and content are the
/// existing build_loop ones.
class TownGame extends FlameGame with ScaleDetector {
  TownGame({
    required this.plots,
    required this.isBuilt,
    required this.onTapPlot,
  });

  /// (jobId, col, row) for each building plot.
  final List<({String jobId, int col, int row})> plots;
  final bool Function(String jobId) isBuilt;
  final void Function(String jobId) onTapPlot;

  final _iso = const Iso();
  final _plotComponents = <String, PlotComponent>{};

  static const _cols = 6;
  static const _rows = 6;
  // the town's ground plan; a tree sits on a few grass cells
  static const _trees = {(0, 0), (5, 0), (0, 4), (4, 5), (5, 5)};
  static const _pathCol = 2;
  static const _waterRow = 5;

  double _startZoom = 1;

  @override
  Color backgroundColor() => const Color(0xFF9AD7EC); // sky

  @override
  Future<void> onLoad() async {
    final plotCells = {for (final p in plots) (p.col, p.row): p.jobId};
    for (var row = 0; row < _rows; row++) {
      for (var col = 0; col < _cols; col++) {
        if (plotCells.containsKey((col, row))) continue;
        final ground = col == _pathCol
            ? Ground.path
            : row == _waterRow
            ? Ground.water
            : Ground.grass;
        final art = (_trees.contains((col, row)) && ground == Ground.grass)
            ? grassWithTree()
            : tileArt(ground);
        world.add(
          _TileComponent(art: art, iso: _iso)
            ..position = _iso.centre(col, row)
            ..priority = col + row,
        );
      }
    }
    for (final p in plots) {
      final plot = PlotComponent(
        jobId: p.jobId,
        iso: _iso,
        onTapPlot: onTapPlot,
        startBuilt: isBuilt(p.jobId),
      )
        ..position = _iso.centre(p.col, p.row)
        ..priority = (p.col + p.row) * 10 + 5;
      _plotComponents[p.jobId] = plot;
      world.add(plot);
    }
    // frame the town
    camera.viewfinder.position = _iso.centre((_cols - 1) ~/ 2, _rows ~/ 2);
    camera.viewfinder.zoom = 1.6;
  }

  /// Re-read built state (after a job is solved and the town comes back).
  void refreshPlots() {
    for (final entry in _plotComponents.entries) {
      entry.value.built = isBuilt(entry.key);
    }
  }

  // ---- pan & zoom -------------------------------------------------------
  @override
  void onScaleStart(ScaleStartInfo info) {
    _startZoom = camera.viewfinder.zoom;
  }

  @override
  void onScaleUpdate(ScaleUpdateInfo info) {
    final scale = info.scale.global.x;
    if ((scale - 1).abs() > 0.01) {
      camera.viewfinder.zoom = (_startZoom * scale).clamp(0.6, 3.5);
    } else {
      // a one-finger drag pans: move the camera opposite the gesture
      final delta = info.delta.global;
      camera.viewfinder.position +=
          Vector2(-delta.x, -delta.y) / camera.viewfinder.zoom;
    }
  }
}

/// One ground tile: a flat isometric diamond with a thin side, and an
/// optional prop glyph (tree, water sparkle).
class _TileComponent extends PositionComponent {
  _TileComponent({required this.art, required this.iso});

  final TileArt art;
  final Iso iso;

  late final _corners = iso.diamond(Vector2.zero());
  final _glyphPaint = TextPaint(style: const TextStyle(fontSize: 22));

  @override
  void render(Canvas canvas) {
    final top = _corners[0];
    final right = _corners[1];
    final bottom = _corners[2];
    final left = _corners[3];
    const depth = 8.0;
    final side = Paint()..color = art.side;
    canvas
      ..drawPath(
        Path()
          ..moveTo(left.x, left.y)
          ..lineTo(bottom.x, bottom.y)
          ..lineTo(right.x, right.y)
          ..lineTo(right.x, right.y + depth)
          ..lineTo(bottom.x, bottom.y + depth)
          ..lineTo(left.x, left.y + depth)
          ..close(),
        side,
      )
      ..drawPath(
        Path()
          ..moveTo(top.x, top.y)
          ..lineTo(right.x, right.y)
          ..lineTo(bottom.x, bottom.y)
          ..lineTo(left.x, left.y)
          ..close(),
        Paint()..color = art.top,
      );
    // INJECTION POINT: when art.sprite != null, draw the sprite instead.
    final glyph = art.glyph;
    if (glyph != null) {
      _glyphPaint.render(canvas, glyph, Vector2(0, -6), anchor: Anchor.center);
    }
  }
}
