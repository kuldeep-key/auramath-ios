import 'package:auramath/ui/features/build_loop/ui/town_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

/// The town's bottom bar: Goals and Build are two keys of the same size.
/// Build carries the guide hand above it, and once that made it shrink to
/// its icon and label, a narrow pill inside its slot.
void main() {
  testWidgets('Build is as wide as Goals', (tester) async {
    final h = TownHarness(tester, 'tab-bar');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    Finder key(String label) => find.ancestor(
      of: find.text(label),
      matching: find.byType(Pressable),
    );
    expect(key('Goals'), findsOneWidget);
    expect(key('Build'), findsOneWidget);
    final goals = tester.getSize(key('Goals'));
    final build = tester.getSize(key('Build'));
    expect(build.width, closeTo(goals.width, 0.5));
    await h.close();
  });
}
