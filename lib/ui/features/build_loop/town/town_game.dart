import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'iso.dart';
import 'plot_component.dart';
import 'town_art.dart';
import 'town_sprites.dart';

/// The isometric town — "Maple Hill" — drawn in code with Flame. A laid-out
/// village: grass with winding dirt paths, a pond, a farm patch and trees,
/// and building plots the child taps to open a job. Pan with a drag, pinch
/// to zoom. All art is drawn (town_art.dart); content and the solve loop are
/// the existing build_loop ones.
class TownGame extends FlameGame with ScaleDetector {
  TownGame({
    required this.plots,
    required this.isBuilt,
    required this.onTapPlot,
  });

  final List<({String jobId, int col, int row})> plots;
  final bool Function(String jobId) isBuilt;
  final void Function(String jobId) onTapPlot;

  final _iso = const Iso();
  final _plotComponents = <String, PlotComponent>{};
  // every tile shares the same local diamond (each is positioned by centre)
  late final List<Offset> _diamond = [
    for (final v in _iso.diamond(Vector2.zero())) Offset(v.x, v.y),
  ];

  static const _cols = 8;
  static const _rows = 8;
  // a small village plan
  static const _water = {(6, 5), (7, 5), (6, 6), (7, 6), (7, 7)};
  static const _paths = {
    (3, 1), (3, 2), (3, 3), (3, 4), (3, 5),
    (4, 3), (5, 3), (2, 3), (3, 6),
  };
  static const _trees = {(0, 0), (1, 5), (6, 1), (0, 6), (5, 6), (1, 1)};
  static const _farm = (6, 2);

  double _startZoom = 1;

  @override
  Color backgroundColor() => const Color(0xFF9AD7EC); // sky

  @override
  Future<void> onLoad() async {
    final plotCells = {for (final p in plots) (p.col, p.row): p.jobId};
    for (var row = 0; row < _rows; row++) {
      for (var col = 0; col < _cols; col++) {
        if (plotCells.containsKey((col, row))) continue;
        final depth = col + row;
        final ground = _water.contains((col, row))
            ? Ground.water
            : _paths.contains((col, row))
            ? Ground.path
            : Ground.grass;
        world.add(
          _SceneTile(
            corners: _diamond,
            ground: ground,
            tree: _trees.contains((col, row)),
            farm: (col, row) == _farm,
          )
            ..position = _iso.centre(col, row)
            ..priority = depth * 10,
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
    camera.viewfinder.position = _iso.centre(_cols ~/ 2, _rows ~/ 2);
    camera.viewfinder.zoom = 1.4;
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
      final delta = info.delta.global;
      camera.viewfinder.position +=
          Vector2(-delta.x, -delta.y) / camera.viewfinder.zoom;
    }
  }
}

/// One cell of the town: its ground tile, plus an optional tree or farm
/// patch drawn on top.
class _SceneTile extends PositionComponent {
  _SceneTile({
    required this.corners,
    required this.ground,
    required this.tree,
    required this.farm,
  });

  final List<Offset> corners;
  final Ground ground;
  final bool tree;
  final bool farm;

  @override
  void render(Canvas canvas) {
    // INJECTION POINT: if groundSprite(ground) != null, draw the sprite.
    switch (ground) {
      case Ground.grass:
        TownArt.grass(canvas, corners);
      case Ground.path:
        TownArt.path(canvas, corners);
      case Ground.water:
        TownArt.water(canvas, corners);
    }
    if (farm) TownArt.farm(canvas, corners);
    if (tree) TownArt.tree(canvas);
  }
}
