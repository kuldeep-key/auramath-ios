import 'dart:math' as math;
import 'dart:ui';

import 'town_sprites.dart';

// The mayor's house, drawn from its three sizes: walls, roof and chimney,
// each as tall as the child's answer made it (the demo's `Rr`). Two views
// share the art: 'i' is the isometric house on the map, 'g' is the
// front-on house on the building site.

class HouseSpec {
  const HouseSpec({this.walls, this.roof, this.chimneyTop, this.done = false});
  final double? walls, roof, chimneyTop;
  final bool done;

  double? operator [](String key) => switch (key) {
    'walls' => walls,
    'roof' => roof,
    _ => chimneyTop,
  };

  HouseSpec set(String key, double? v) => HouseSpec(
    walls: key == 'walls' ? v : walls,
    roof: key == 'roof' ? v : roof,
    chimneyTop: key == 'chimneyTop' ? v : chimneyTop,
    done: done,
  );

  HouseSpec asDone(bool d) =>
      HouseSpec(walls: walls, roof: roof, chimneyTop: chimneyTop, done: d);
}

int _size(double e) => e.round().clamp(1, 14);

class HouseSprite {
  HouseSprite(this.sprites, this.view, [this.gk = 24]);
  final TownSprites sprites;
  final String view;
  final double gk;

  double get unit => view == 'g' ? gk / 48 : 0.5;
  double get _zpx => view == 'g' ? gk : 8;

  void _part(
    Canvas canvas,
    Offset at,
    String name,
    double lift, [
    double? size,
    double alpha = 1,
  ]) {
    final key = '$view-$name${size == null ? '' : '-${_size(size)}'}';
    sprites.draw(
      canvas,
      key,
      at + Offset(0, -lift * _zpx),
      unit,
      scaleY: size == null ? 1 : math.max(0.02, size / _size(size)),
      alpha: alpha,
    );
  }

  void drawSurround(Canvas canvas, Offset at) =>
      _part(canvas, at, 'surround', 0);

  void draw(
    Canvas canvas,
    Offset at,
    HouseSpec e, {
    bool surround = false,
    bool site = false,
    bool done = false,
    double alpha = 1,
  }) {
    if (surround) _part(canvas, at, 'surround', 0, null, alpha);
    if (site) _part(canvas, at, 'site', 0, null, alpha);
    final walls = e.walls;
    if (walls != null) {
      _part(canvas, at, 'walls', 0, walls, alpha);
      if (e.chimneyTop != null && e.roof != null) {
        _part(
          canvas,
          at,
          'chim',
          walls,
          math.max(e.chimneyTop!, e.roof! * 0.6),
          alpha,
        );
      }
      if (e.roof != null) _part(canvas, at, 'roof', walls, e.roof, alpha);
    }
    if (done) _part(canvas, at, 'done', 0, null, alpha);
  }

  /// The sprites a house of up to [maxSize] needs, to load before it shows.
  Iterable<String> keys(int maxSize) sync* {
    yield '$view-site';
    yield '$view-done';
    yield '$view-surround';
    for (var n = 1; n <= maxSize.clamp(1, 14); n++) {
      yield '$view-walls-$n';
      yield '$view-roof-$n';
      yield '$view-chim-$n';
    }
  }
}
