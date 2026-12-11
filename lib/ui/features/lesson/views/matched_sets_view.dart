import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../view_models/matched_sets.dart';

/// QST-31 (Q1) — a matched-sets picture, drawn in code from the problem's
/// numbers (§6.4.3). Two sets, same object size and spacing, in rows of
/// five; then one-to-one pairing lines; then the extras circled — in that
/// order (the [stage]). The extras circle only shows once [revealed] (after
/// the child answers). Objects are glyph strings so Apoorv's library art
/// (QST-10) drops in without changing this widget.
class MatchedSetsView extends StatelessWidget {
  const MatchedSetsView({
    super.key,
    required this.sets,
    required this.glyphA,
    required this.glyphB,
    this.stage = MatchedStage.extrasCircled,
    this.revealed = false,
    this.object = 56, // §6.4.3: 56 pt, ~9 mm on an iPhone
    this.gap = 12,
  });

  final MatchedSets sets;

  /// The object drawn for each set (emoji placeholder until the art lands).
  final String glyphA;
  final String glyphB;

  /// How far the build-up has reached.
  final MatchedStage stage;

  /// The extras count is only revealed after the child answers.
  final bool revealed;

  final double object;
  final double gap;

  static const perRow = 5; // rows of five, as Julia's ten frame (§6.4.3)
  double get _cell => object + gap;

  bool _reached(MatchedStage s) =>
      matchedStageOrder.indexOf(stage) >= matchedStageOrder.indexOf(s);

  @override
  Widget build(BuildContext context) {
    final showB = _reached(MatchedStage.secondSet);
    final showPairs = _reached(MatchedStage.pairingLines);
    final showExtras = _reached(MatchedStage.extrasCircled) && revealed;
    final rows = <Widget>[
      _SetRow(count: sets.a, glyph: glyphA, object: object, gap: gap),
      if (showB) ...[
        SizedBox(height: gap),
        _SetRow(count: sets.b, glyph: glyphB, object: object, gap: gap),
      ],
    ];
    return CustomPaint(
      // lines pair the two sets; the circle rings the larger set's extras
      foregroundPainter: _Overlay(
        sets: sets,
        cell: _cell,
        object: object,
        gap: gap,
        pairs: showPairs ? sets.paired : 0,
        circleExtras: showExtras,
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: rows),
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({
    required this.count,
    required this.glyph,
    required this.object,
    required this.gap,
  });

  final int count;
  final String glyph;
  final double object;
  final double gap;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: gap,
    runSpacing: gap,
    children: [
      for (var i = 0; i < count; i++)
        SizedBox(
          width: object,
          height: object,
          child: Center(
            child: ExcludeSemantics(
              child: Text(glyph, style: TextStyle(fontSize: object * 0.8)),
            ),
          ),
        ),
    ],
  );
}

/// Pairing lines between the aligned objects of the two sets, and a ring
/// around the larger set's extras. Positions use the same cell geometry as
/// the rows, so they line up with the glyphs (counts at L1 fit one row).
class _Overlay extends CustomPainter {
  _Overlay({
    required this.sets,
    required this.cell,
    required this.object,
    required this.gap,
    required this.pairs,
    required this.circleExtras,
  });

  final MatchedSets sets;
  final double cell;
  final double object;
  final double gap;
  final int pairs;
  final bool circleExtras;

  double _cx(int i) => (i % MatchedSetsView.perRow) * cell + object / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final rowAy = object / 2;
    final rowBy = object + gap + object / 2;
    if (pairs > 0) {
      final line = Paint()
        ..color = AuraColors.line
        ..strokeWidth = 2;
      for (var i = 0; i < pairs; i++) {
        canvas.drawLine(Offset(_cx(i), rowAy), Offset(_cx(i), rowBy), line);
      }
    }
    if (circleExtras && sets.extras > 0) {
      final ring = Paint()
        ..color = AuraColors.blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      final onA = sets.a > sets.b;
      final y = onA ? rowAy : rowBy;
      final from = sets.paired; // extras come after the paired ones
      final to = (onA ? sets.a : sets.b) - 1;
      final left = _cx(from) - object / 2 - 4;
      final right = _cx(to) + object / 2 + 4;
      final rect = Rect.fromLTRB(left, y - object / 2 - 4, right, y + object / 2 + 4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(16)),
        ring,
      );
    }
  }

  @override
  bool shouldRepaint(_Overlay old) =>
      old.pairs != pairs ||
      old.circleExtras != circleExtras ||
      old.sets.a != sets.a ||
      old.sets.b != sets.b;
}
