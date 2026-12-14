import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/text.dart';
import 'package:flutter/material.dart';

import 'iso.dart';
import 'town_sprites.dart';

/// A building plot on the town grid: a diamond tile the child taps to open
/// the job, with a glyph that grows from "to build" to the finished
/// building once the job is done. Placeholder art; a real sprite from the
/// registry (town_sprites.dart) replaces the glyph when it lands.
class PlotComponent extends PositionComponent with TapCallbacks {
  PlotComponent({
    required this.jobId,
    required this.iso,
    required this.onTapPlot,
    required bool startBuilt,
  }) : _built = startBuilt,
       _art = buildingArt(jobId);

  final String jobId;
  final Iso iso;
  final void Function(String jobId) onTapPlot;
  final BuildingArt _art;
  bool _built;

  set built(bool value) => _built = value;

  late final _diamond = iso.diamond(Vector2.zero());
  final _glyphPaint = TextPaint(style: const TextStyle(fontSize: 34));
  final _tickPaint = TextPaint(style: const TextStyle(fontSize: 20));

  @override
  void render(Canvas canvas) {
    final top = _diamond[0];
    final right = _diamond[1];
    final bottom = _diamond[2];
    final left = _diamond[3];
    const depth = 12.0;

    // the two side faces, for a little isometric height
    final sidePaint = Paint()..color = _art.plotSide;
    canvas
      ..drawPath(
        Path()
          ..moveTo(left.x, left.y)
          ..lineTo(bottom.x, bottom.y)
          ..lineTo(bottom.x, bottom.y + depth)
          ..lineTo(left.x, left.y + depth)
          ..close(),
        sidePaint,
      )
      ..drawPath(
        Path()
          ..moveTo(bottom.x, bottom.y)
          ..lineTo(right.x, right.y)
          ..lineTo(right.x, right.y + depth)
          ..lineTo(bottom.x, bottom.y + depth)
          ..close(),
        sidePaint,
      );

    // the top face
    canvas.drawPath(
      Path()
        ..moveTo(top.x, top.y)
        ..lineTo(right.x, right.y)
        ..lineTo(bottom.x, bottom.y)
        ..lineTo(left.x, left.y)
        ..close(),
      Paint()..color = _art.plotTop,
    );
    canvas.drawPath(
      Path()
        ..moveTo(top.x, top.y)
        ..lineTo(right.x, right.y)
        ..lineTo(bottom.x, bottom.y)
        ..lineTo(left.x, left.y)
        ..close(),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.5),
    );

    // INJECTION POINT: when _art.sprite != null, draw the sprite here.
    _glyphPaint.render(
      canvas,
      _built ? _art.builtGlyph : _art.emptyGlyph,
      Vector2(0, -8),
      anchor: Anchor.center,
    );
    if (_built) {
      _tickPaint.render(canvas, '✓', Vector2(16, -22), anchor: Anchor.center);
    }
  }

  @override
  bool containsLocalPoint(Vector2 point) {
    // hit-test the diamond's bounding box (good enough for tapping a plot)
    return point.x.abs() <= iso.tileW / 2 && point.y.abs() <= iso.tileH / 2 + 12;
  }

  @override
  void onTapUp(TapUpEvent event) => onTapPlot(jobId);
}
