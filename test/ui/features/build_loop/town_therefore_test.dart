import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

// Point 14 (Ashutosh, 24 Dec): after a right answer to a word problem the
// app shows, and says, the answer sentence with "Therefore," in front. No
// tap: the build goes on by itself. Never before the child is right
// (point 15). Walked as a child would, from the welcome.

void main() {
  test('the answer sentence with "Therefore," in front', () {
    expect(
      thereforeLine(('The wall is', 'blocks tall.'), 45),
      'Therefore, the wall is 45 blocks tall.',
    );
    expect(
      thereforeLine(('Both walls are', 'blocks tall.'), 4343),
      'Therefore, both walls are 4,343 blocks tall.',
    );
  });

  // A plainly wrong number: not near the answer, not its digits swapped.
  int wrongFor(int answer) => answer >= 50 ? answer - 40 : answer + 40;

  // Types [v] on the pad and presses Build, then waits less than the
  // "Therefore…" line stays (~2.2 s), so the line can be seen.
  Future<void> give(WidgetTester tester, TownHarness h, int v) async {
    await h.type(v);
    final go = find.byKey(const ValueKey('pad-go'));
    await tester.ensureVisible(go);
    await tester.pump();
    await tester.tap(go);
  }

  // The walls of the mayor's house, the question open.
  Future<TownHarness> toWalls(WidgetTester tester, List<String> said) async {
    final h = TownHarness(tester, 'therefore');
    await h.open(said: said.add);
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
    return h;
  }

  final therefore = find.textContaining('Therefore,');

  testWidgets('mayor\'s house, right first time: "Therefore…" shows and is '
      'said, then the build goes on with no tap', (tester) async {
    final said = <String>[];
    final h = await toWalls(tester, said);
    final answer = h.flow.session.log.last.answer;
    // the question is open: no answer given yet
    expect(find.byKey(const ValueKey('pad-go')), findsOneWidget);
    expect(therefore, findsNothing);
    await give(tester, h, answer);
    await h.settle(400, 6);
    expect(
      find.textContaining(RegExp('Therefore, the wall (is|has) $answer\\s')),
      findsWidgets,
    );
    expect(said.where((s) => s.startsWith('Therefore,')), hasLength(1));
    await h.shot('therefore');
    // nothing tapped: the cheer comes, then the next piece's question
    await h.settle(500, 8);
    expect(h.flow.ui.helper?.text ?? '', isNot(contains('Therefore')));
    expect(find.textContaining('It fits!'), findsWidgets);
    // the answer is said once, by "Therefore…"; the cheer doesn't repeat it
    expect(find.text('It fits!'), findsWidgets);
    await h.close();
  });

  testWidgets('a wrong answer: no "Therefore…"; it comes once the child '
      'fixes it', (tester) async {
    final said = <String>[];
    final h = await toWalls(tester, said);
    final answer = h.flow.session.log.last.answer;
    await give(tester, h, wrongFor(answer));
    await h.settle(500, 6);
    expect(find.textContaining('Fix it'), findsWidgets);
    expect(therefore, findsNothing);
    expect(said.where((s) => s.contains('Therefore')), isEmpty);
    await h.tap('Fix it');
    await h.settle(300, 2);
    expect(therefore, findsNothing);
    await give(tester, h, answer);
    await h.settle(400, 6);
    expect(
      find.textContaining(RegExp('Therefore, the wall (is|has) $answer\\s')),
      findsWidgets,
    );
    await h.close();
  });

  testWidgets('a building piece: "Therefore…" after the right answer, then '
      'the next piece by itself', (tester) async {
    final h = TownHarness(tester, 'therefore-farm');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    await h.tap('Build', exact: true);
    await h.tap('Farm');
    await h.tap('Vegetable patch');
    await h.tap('Place it');
    await h.settle();
    await h.tap('Place here');
    await h.tap('Let’s build');
    await h.settle(700, 6);
    final first = h.flow.session.log.last;
    expect(therefore, findsNothing);
    await give(tester, h, first.answer);
    await h.settle(400, 6);
    expect(therefore, findsWidgets);
    expect(
      find.textContaining(RegExp('Therefore, .* ${first.answer}\\s')),
      findsWidgets,
    );
    await h.settle(500, 10);
    // the card slid away (a card on its way out keeps its words)
    expect(h.flow.ui.helper?.text ?? '', isNot(contains('Therefore')));
    expect(h.flow.session.log.last, isNot(same(first)));
    await h.close();
  });
}
