import 'package:auramath/ui/features/build_loop/data/town_mistakes.dart';
import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

// The help after a wrong answer, as the design docs set it (behind
// help_order; docs 1 and 3): the first miss offers "Fix it", back to the
// question with no line, or "Show me", back with hint 1; the second miss
// works this problem's own steps and the piece ends taught. No twin
// follows, and no line says the answer.

void main() {
  test('a near miss is the answer\'s digits swapped', () {
    expect(isNearMiss(97, 79), isTrue);
    expect(isNearMiss(79, 79), isFalse);
    expect(isNearMiss(78, 79), isFalse);
    expect(isNearMiss(5, 5), isFalse);
  });

  Future<TownHarness> toPatch(WidgetTester tester, String band) async {
    final h = TownHarness(tester, 'help');
    await h.open(
      startInTown: true,
      band: band,
      spec: const TownSpec(helpOrder: true),
    );
    await h.settle(500, 3);
    await h.tap('Build', exact: true);
    await h.tap('Farm');
    await h.tap('Vegetable patch');
    await h.tap('Place it');
    await h.settle();
    await h.tap('Place here');
    await h.tap('Let’s build');
    await h.settle(700, 6);
    return h;
  }

  int wrongCard(WidgetTester tester, int answer) => tester
      .widgetList(find.byWidgetPredicate((w) => '${w.key}'.contains('tile-')))
      .map((w) => int.parse('${w.key}'.replaceAll(RegExp(r'\D'), '')))
      .firstWhere((v) => v != answer && !isNearMiss(v, answer));

  testWidgets('first miss: the question about the bars, with Fix it and '
      'Show me; Fix it goes back with no line', (tester) async {
    final h = await toPatch(tester, 'B');
    final log = h.flow.session.log.last;
    await h.tile(wrongCard(tester, log.answer));
    final m = diagnose(h.flow.lastServed!, log.tries.last);
    expect(
      find.textContaining(m?.help ?? 'Look at the bars again'),
      findsWidgets,
    );
    expect(find.textContaining('Show me'), findsWidgets);
    await h.tap('Fix it');
    await h.settle(300, 2);
    // the child tries first: no help line on the question
    expect(h.flow.ui.coach, isEmpty);
    expect(log.hintsAsked, 0);
    await h.close();
  });

  testWidgets('Show me goes back with hint 1, and counts as help', (
    tester,
  ) async {
    final h = await toPatch(tester, 'B');
    final log = h.flow.session.log.last;
    await h.tile(wrongCard(tester, log.answer));
    await h.tap('Show me');
    await h.settle(300, 2);
    expect(h.flow.ui.coach, isNotEmpty);
    expect(h.flow.ui.coach, isNot(contains('${log.answer}')));
    expect(log.hintsAsked, 1);
    await h.close();
  });

  testWidgets('second miss: the worked steps on this problem, taught, and '
      'no twin after', (tester) async {
    final h = await toPatch(tester, 'B');
    final log = h.flow.session.log.last;
    await h.tile(wrongCard(tester, log.answer));
    await h.tap('Fix it');
    await h.tile(wrongCard(tester, log.answer));
    expect(find.textContaining('Let’s work it out together'), findsWidgets);
    // the child types each step's number (the design docs' steps)
    while (find.text('Build it').evaluate().isEmpty) {
      final v = h.flow.ui.stepNow!.answer;
      if (v == null) {
        await h.tap('Next step', exact: true);
        continue;
      }
      for (final d in '$v'.split('')) {
        await tester.tap(find.byKey(ValueKey('pad-$d')).last);
        await tester.pump();
      }
      await h.tap('Check', exact: true);
    }
    await h.tap('Build it');
    await h.settle(600, 4);
    expect(log.outcome, 'taught');
    expect(find.textContaining('Let’s try one like it'), findsNothing);
    await h.close();
  });

  testWidgets('a mistake fixed: the next piece comes, no twin', (tester) async {
    final h = await toPatch(tester, 'B');
    final log = h.flow.session.log.last;
    await h.tile(wrongCard(tester, log.answer));
    await h.tap('Fix it');
    await h.tile(log.answer);
    await h.settle(600, 4);
    expect(log.outcome, 'fixed');
    expect(find.textContaining('Let’s try one like it'), findsNothing);
    await h.close();
  });

  testWidgets('the building pad takes five digits (design doc 3)', (
    tester,
  ) async {
    final h = await toPatch(tester, 'D');
    for (final d in '123456'.split('')) {
      await tester.tap(find.byKey(ValueKey('pad-$d')));
      await tester.pump();
    }
    expect(find.textContaining('12345'), findsWidgets);
    expect(find.textContaining('123456'), findsNothing);
    await h.close();
  });
}
