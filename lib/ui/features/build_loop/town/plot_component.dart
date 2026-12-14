import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';

import 'iso.dart';
import 'town_art.dart';
import 'town_sprites.dart';

/// A building plot on the town grid: a fenced foundation the child taps to
/// open the job, which grows into a drawn little building (house or shop)
/// once the job is solved. Art is drawn in code (town_art.dart); a real
/// sprite from the registry (town_sprites.dart) can override later.
class PlotComponent extends PositionComponent with TapCallbacks {
  PlotComponent({
    required this.jobId,
    required this.iso,
    required this.onTapPlot,
    required bool startBuilt,
  }) : _built = startBuilt,
       _grow = startBuilt ? 1 : 0,
       _art = buildingArt(jobId);

  final String jobId;
  final Iso iso;
  final void Function(String jobId) onTapPlot;
  final BuildingArt _art;

  bool _built;
  double _grow; // 0 → 1 build-on-complete pop

  set built(bool value) {
    if (value == _built) return;
    _built = value;
    if (!value) _grow = 0; // (not used today; plots only build up)
  }

  late final List<Offset> _corners = [
    for (final v in iso.diamond(Vector2.zero())) Offset(v.x, v.y),
  ];

  @override
  void update(double dt) {
    // ease the building up to full size once built (a little overshoot pop)
    if (_built && _grow < 1) {
      _grow = (_grow + dt * 3.0).clamp(0, 1);
    }
  }

  @override
  void render(Canvas canvas) {
    if (!_built) {
      TownArt.foundation(canvas, _corners);
      return;
    }
    // overshoot pop: grow past 1 then settle
    final t = _grow;
    final pop = t < 1 ? 1 + 0.12 * (1 - (1 - t) * (1 - t)) * (1 - t) : 1.0;
    final roof = Color(_art.roof);
    // INJECTION POINT: if _art.sprite != null, draw the sprite instead.
    TownArt.house(
      canvas,
      _corners,
      roof: roof,
      grow: t * pop,
      shop: _art.kind == BuildingKind.shop,
    );
  }

  @override
  bool containsLocalPoint(Vector2 point) =>
      point.x.abs() <= iso.tileW / 2 && point.y.abs() <= iso.tileH / 2 + 12;

  @override
  void onTapUp(TapUpEvent event) => onTapPlot(jobId);
}
