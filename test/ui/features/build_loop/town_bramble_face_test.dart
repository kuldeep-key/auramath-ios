import 'package:auramath/ui/features/build_loop/ui/town_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

/// Grandpa Bramble is a bear in Apoorv's art pack (the bramble atlas,
/// D-2026-12-24-18): his speech card shows his face, never a fox emoji.
void main() {
  testWidgets('Bramble speaks with his own face, not a fox', (tester) async {
    final h = TownHarness(tester, 'bramble');
    await h.open(firstDay: true);
    for (
      var i = 0;
      i < 6 && find.text('Grandpa Bramble').evaluate().isEmpty;
      i++
    ) {
      await h.settle(600, 2);
    }
    expect(find.text('Grandpa Bramble'), findsWidgets);
    expect(find.text('🦊'), findsNothing);
    expect(find.byType(BrambleFace), findsWidgets);
    final img = tester.widget<Image>(
      find.descendant(
        of: find.byType(BrambleFace).first,
        matching: find.byType(Image),
      ),
    );
    expect((img.image as AssetImage).assetName, 'assets/town/bramble/face.png');
  });
}
