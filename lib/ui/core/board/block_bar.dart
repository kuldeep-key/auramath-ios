import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// QST-09 — block bars for bands A–B (§6.3.3). A whole number is shown as
/// place-value blocks: 100-long pieces, rods of ten, and loose unit cubes.
///
///  - Band A: unit cubes, ten of which lock into a rod; seams drawn on the
///    rods (a known bar), 100-long pieces for amounts of 100 or more.
///  - Band B: rods and loose cubes, pieces 1, 10 and 100 long; rods drawn
///    smooth (no cube seams).
///
/// Bands C–D use plain bars to scale (the existing [Bar] widget), not this.
/// Everything here is geometric — no object art is involved.

/// The place-value pieces of [n]: hundreds (100-long), tens (rods) and ones
/// (loose cubes). [n] is clamped at zero.
class BlockPieces {
  const BlockPieces({
    required this.hundreds,
    required this.tens,
    required this.ones,
  });

  factory BlockPieces.of(int n) {
    final v = n < 0 ? 0 : n;
    return BlockPieces(
      hundreds: v ~/ 100,
      tens: (v % 100) ~/ 10,
      ones: v % 10,
    );
  }

  final int hundreds;
  final int tens;
  final int ones;

  /// How many separate pieces are drawn (100-pieces + rods + cubes).
  int get pieceCount => hundreds + tens + ones;
}

/// Draws a number as place-value blocks for band A or B (QST-09). The
/// unknown is never drawn with blocks — it has no length before the answer
/// (BLD-13), so callers pass a bracket, not this.
class BlockBar extends StatelessWidget {
  const BlockBar({
    super.key,
    required this.value,
    this.seams = true,
    this.color = AuraColors.yellow,
    this.cube = 16,
    this.gap = 2,
  });

  /// The whole number to show.
  final int value;

  /// Band A draws cube seams inside each rod; band B draws rods smooth.
  final bool seams;

  final Color color;

  /// The side of one unit cube, in logical pixels. A rod is ten cubes long,
  /// a 100-piece ten rods long.
  final double cube;

  /// Space between separate pieces.
  final double gap;

  @override
  Widget build(BuildContext context) {
    final p = BlockPieces.of(value);
    final pieces = <Widget>[
      for (var i = 0; i < p.hundreds; i++)
        _Piece(units: 100, seams: seams, color: color, cube: cube),
      for (var i = 0; i < p.tens; i++)
        _Piece(units: 10, seams: seams, color: color, cube: cube),
      for (var i = 0; i < p.ones; i++)
        _Piece(units: 1, seams: seams, color: color, cube: cube),
    ];
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: pieces,
    );
  }
}

/// One block piece: a 100-piece (ten rods), a rod (ten cubes) or a single
/// cube. Seams divide a rod into its cubes for band A.
class _Piece extends StatelessWidget {
  const _Piece({
    required this.units,
    required this.seams,
    required this.color,
    required this.cube,
  });

  final int units;
  final bool seams;
  final Color color;
  final double cube;

  @override
  Widget build(BuildContext context) {
    // a 100-piece is drawn as a 10x1 rod-of-rods length for compactness;
    // a rod is 10 cubes long; a cube is one.
    final cells = units >= 100 ? 10 : units;
    final width = cube * cells;
    return CustomPaint(
      size: Size(width, cube),
      painter: _BlockPainter(
        cells: cells,
        seams: seams || units >= 100,
        color: color,
        hundred: units >= 100,
      ),
    );
  }
}

class _BlockPainter extends CustomPainter {
  _BlockPainter({
    required this.cells,
    required this.seams,
    required this.color,
    required this.hundred,
  });

  final int cells;
  final bool seams;
  final Color color;
  final bool hundred;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(3),
    );
    canvas.drawRRect(r, Paint()..color = color);
    final edge = Paint()
      ..color = AuraColors.barShade
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(r.deflate(0.75), edge);
    // seams between cubes (band A), or between the ten rods of a 100-piece
    if (seams && cells > 1) {
      final step = size.width / cells;
      final seam = Paint()
        ..color = AuraColors.barShade
        ..strokeWidth = hundred ? 1.5 : 1.0;
      for (var i = 1; i < cells; i++) {
        final x = step * i;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), seam);
      }
    }
  }

  @override
  bool shouldRepaint(_BlockPainter old) =>
      old.cells != cells ||
      old.seams != seams ||
      old.color != color ||
      old.hundred != hundred;
}
