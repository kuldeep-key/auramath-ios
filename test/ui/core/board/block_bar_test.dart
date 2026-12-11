import 'package:auramath/ui/core/board/block_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// QST-09 (§6.3.3): bands A–B draw the model as place-value blocks —
/// 100-pieces, rods of ten and loose cubes.
void main() {
  test('a number splits into hundreds, rods of ten and loose cubes', () {
    final p34 = BlockPieces.of(34);
    expect([p34.hundreds, p34.tens, p34.ones], [0, 3, 4]); // 3 rods, 4 cubes
    expect(p34.pieceCount, 7);

    final p16 = BlockPieces.of(16);
    expect([p16.hundreds, p16.tens, p16.ones], [0, 1, 6]); // 1 rod, 6 cubes

    final p265 = BlockPieces.of(265);
    expect([p265.hundreds, p265.tens, p265.ones], [2, 6, 5]);

    final p100 = BlockPieces.of(100);
    expect([p100.hundreds, p100.tens, p100.ones], [1, 0, 0]);

    final p0 = BlockPieces.of(0);
    expect([p0.hundreds, p0.tens, p0.ones], [0, 0, 0]);
    expect(BlockPieces.of(-5).pieceCount, 0); // clamped
  });

  Widget host(Widget child) => Directionality(
    textDirection: TextDirection.ltr,
    child: Center(child: child),
  );

  testWidgets('band B draws 34 as 3 rods and 4 cubes (7 pieces)', (
    tester,
  ) async {
    await tester.pumpWidget(host(const BlockBar(value: 34, seams: false)));
    // 3 rods + 4 cubes = 7 painted pieces
    expect(find.byType(CustomPaint), findsNWidgets(7));
  });

  testWidgets('band A (seams) draws 16 as 1 rod and 6 cubes', (tester) async {
    await tester.pumpWidget(host(const BlockBar(value: 16, seams: true)));
    expect(find.byType(CustomPaint), findsNWidgets(7)); // 1 rod + 6 cubes
  });
}
