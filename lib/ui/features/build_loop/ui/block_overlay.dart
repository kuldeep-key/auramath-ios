import 'package:flutter/widgets.dart';

import '../../../core/board/block_bar.dart' show BlockPieces;

// QST-09: in bands A–B a known bar is drawn as place-value blocks (6.3.3):
// band A as unit cubes, ten of them locked into a rod (the seams show);
// band B as rods and loose cubes, the rods smooth; pieces 1, 10 and 100
// long. The bar keeps its length to scale: this only marks the pieces on
// it, bottom up, biggest first. The unknown is never drawn as blocks: it
// has no length until the child answers (QST-08).

/// Whether a band draws blocks (A–B), and with cube seams (A).
bool blockBand(String band) => band == 'A' || band == 'B';

class BlockOverlay extends CustomPainter {
  const BlockOverlay(this.value, {required this.seams});

  /// The bar's amount; the bar is [value] units long.
  final int value;

  /// Band A: each cube's seam inside the rods.
  final bool seams;

  static const _gap = Color(0xFFFFF6E3);
  static const _seam = Color(0x40000000);

  @override
  void paint(Canvas canvas, Size size) {
    if (value <= 0 || size.height <= 0) return;
    final unit = size.height / value;
    final p = BlockPieces.of(value);
    final lengths = [
      for (var i = 0; i < p.hundreds; i++) 100,
      for (var i = 0; i < p.tens; i++) 10,
      for (var i = 0; i < p.ones; i++) 1,
    ];
    final gap = Paint()
      ..color = _gap
      ..strokeWidth = unit >= 4 ? 2 : 1;
    final seam = Paint()
      ..color = _seam
      ..strokeWidth = 1;
    var y = size.height; // bottom up
    for (var k = 0; k < lengths.length; k++) {
      final len = lengths[k];
      final top = y - len * unit;
      // band A: a rod is ten cubes, locked together
      if (seams && len > 1 && unit >= 3) {
        for (var c = 1; c < len; c++) {
          final at = y - c * unit;
          canvas.drawLine(Offset(3, at), Offset(size.width - 3, at), seam);
        }
      }
      if (k < lengths.length - 1) {
        canvas.drawLine(Offset(0, top), Offset(size.width, top), gap);
      }
      y = top;
    }
  }

  @override
  bool shouldRepaint(BlockOverlay old) =>
      old.value != value || old.seams != seams;
}
