import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

// D-2026-12-24-08 (point 7): no similar problem straight after help. The
// worked steps on the house's last piece end the house: no "one more,
// with new numbers".

void main() {
  testWidgets('worked steps on the chimney finish the house, with no '
      'twin after them', (tester) async {
    final h = TownHarness(tester, 'no-twin');
    await h.open();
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
    // walls and roof right
    for (var n = 0; n < 2; n++) {
      await h.answer(h.flow.session.log.last.answer);
      await h.settle(600, 6);
    }
    final log = h.flow.session.log.last;
    expect(h.flow.session.log, hasLength(3), reason: 'on the chimney');
    await h.answer(log.answer + 1);
    await h.tap('Fix it');
    await h.settle(300, 2);
    await h.answer(log.answer + 1);
    expect(find.textContaining('Let’s do it together'), findsWidgets);
    while (find.text('Build it').evaluate().isEmpty) {
      await h.tap('Next step', exact: true);
    }
    await h.tap('Build it');
    await h.settle(600, 8);
    expect(log.outcome, 'taught');
    expect(find.textContaining('one more, with new numbers'), findsNothing);
    expect(h.flow.session.log, hasLength(3), reason: 'no fourth problem');
    await h.settle(600, 10);
    expect(h.flow.ui.building, isFalse, reason: 'the house is done');
    await h.close();
  });
}
