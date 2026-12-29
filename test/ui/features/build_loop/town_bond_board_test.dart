import 'package:auramath/ui/features/build_loop/ui/lesson_panel.dart';
import 'package:auramath/ui/features/build_loop/ui/town_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

/// The number bond's chalkboard sits under the top bar ("Mayor's house"
/// with its back key and dots), never behind it, whatever the phone's text
/// size makes the bar's height (seen on an Android phone, 29 Dec).
void main() {
  for (final scale in [1.0, 1.3]) {
    testWidgets('the bond board starts below the top bar, text x$scale', (
      tester,
    ) async {
      final h = TownHarness(tester, 'bond');
      await h.open(textScale: scale);
      final ui = tester.state<TownScreenState>(find.byType(TownScreen)).ui
        ..topOn = true
        ..topTitle = 'Mayor’s house'
        ..topNow = 0
        ..topCount = 3
        ..onBack = () {};
      ui.showBond((4, 3), null, 'decide');
      await h.settle(400, 3);

      final bar = tester.getRect(find.byType(LessonTopBar));
      final board = tester.getRect(find.byType(BondBoard));
      expect(board.top, greaterThanOrEqualTo(bar.bottom));
    });
  }
}
