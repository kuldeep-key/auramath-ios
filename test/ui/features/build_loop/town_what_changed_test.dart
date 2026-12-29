import 'package:auramath/ui/features/build_loop/data/practice_actions.dart';
import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

// QST-28 "What changed?" in the town (behind new_actions): after a
// comparison, its pair with one word changed; the prediction tap first
// (practice), then the pair is solved as usual and counts.

void main() {
  Future<(TownHarness, Problem)> open(WidgetTester tester, TownSpec s) async {
    final h = TownHarness(tester, 'changed');
    await h.open(startInTown: true, band: 'C', spec: s);
    await h.settle(500, 3);
    final def = h.flow.content.problems.firstWhere(
      (d) => d.family == 'CMm' && d.bands.containsKey('C'),
    );
    final u = Problem(def, 'C', def.band('C').firstPlay);
    return (h, u);
  }

  testWidgets('the prediction, then the pair solved and logged', (
    tester,
  ) async {
    final (h, u) = await open(tester, const TownSpec(newActions: true));
    final pair = whatChangedOf(u)!;
    final before = h.flow.session.log.length;
    final done = h.flow.whatChangedForTest(u);
    await h.settle(400, 3);
    await h.tap('OK');
    expect(find.textContaining('longer or shorter'), findsWidgets);
    // the unknown is now the smaller: "Shorter"
    await h.tap('Shorter', exact: true);
    expect(find.textContaining('That one word changes the bar'), findsWidgets);
    await h.settle(2400, 3);
    for (final d in '${pair.answer}'.split('')) {
      await tester.tap(find.byKey(ValueKey('pad-$d')));
      await tester.pump();
    }
    await h.tap('Build', exact: true);
    await h.settle(800, 4);
    expect(await done, isTrue);
    expect(h.flow.session.log, hasLength(before + 1));
    expect(h.flow.session.log.last.answer, pair.answer);
    expect(h.flow.session.log.last.outcome, 'clean');
    await h.close();
  });

  testWidgets('a wrong prediction: read the words again, no credit lost', (
    tester,
  ) async {
    final (h, u) = await open(tester, const TownSpec(newActions: true));
    h.flow.whatChangedForTest(u).ignore();
    await h.settle(400, 3);
    await h.tap('OK');
    await h.tap('Longer', exact: true);
    expect(find.textContaining('Which word changed?'), findsWidgets);
    await h.close();
  });

  testWidgets('without the flag: nothing', (tester) async {
    final (h, u) = await open(tester, const TownSpec());
    expect(await h.flow.whatChangedForTest(u), isFalse);
    await h.close();
  });
}
