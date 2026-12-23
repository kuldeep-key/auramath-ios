import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

// QST-13: the answer ends with Julia's "Therefore…", completed by tapping
// the object it belongs to (behind therefore_sentence). Walked as a child
// would, from the welcome to the walls of the mayor's house.

void main() {
  Future<TownHarness> toWalls(WidgetTester tester, TownSpec spec) async {
    final h = TownHarness(tester, 'therefore');
    await h.open(spec: spec);
    await h.settle(500, 3);
    await h.meet();
    await h.tap('Show me');
    await h.tapPlot();
    await h.tap("Mayor's house");
    await h.settle(500, 3);
    await h.tap('Let’s build');
    await h.settle(600, 5);
    await h.tap('A part');
    await h.settle(800, 5);
    await h.tile(h.flow.session.log.last.answer);
    await h.settle(400, 2);
    return h;
  }

  testWidgets('a wrong object is shown the right one, and costs nothing', (
    tester,
  ) async {
    final h = await toWalls(tester, const TownSpec(therefore: true));
    final answer = h.flow.session.log.last.answer;
    expect(find.textContaining('Therefore, ___ is $answer'), findsWidgets);
    // a part, not the wall the answer belongs to
    await tester.tap(find.text('the stone part').last);
    await h.settle(200, 2);
    expect(
      find.textContaining(RegExp('Therefore, the wall is $answer\\sm tall')),
      findsWidgets,
    );
    expect(find.textContaining('Yes! Therefore'), findsNothing);
    // still right first time
    final add = h.flow.skills.toJson().firstWhere((s) => s['id'] == 'add');
    expect((add['recent']! as List).last, containsPair('clean', true));
    await h.close();
  });

  testWidgets('the right object: "Yes!"', (tester) async {
    final h = await toWalls(tester, const TownSpec(therefore: true));
    await tester.tap(find.text('the wall').last);
    await h.settle(200, 2);
    expect(find.textContaining('Yes! Therefore, the wall is'), findsWidgets);
    await h.close();
  });

  testWidgets('without the flag: no "Therefore…"', (tester) async {
    final h = await toWalls(tester, const TownSpec());
    expect(find.textContaining('Therefore'), findsNothing);
    await h.close();
  });
}
