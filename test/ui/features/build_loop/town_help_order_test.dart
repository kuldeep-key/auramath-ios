import 'package:auramath/ui/features/build_loop/data/town_mistakes.dart';
import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

// QST-16: after a wrong answer, the help 6.6.2 sets, in order (behind
// help_order): the reflection question, the hint ladder, a worked example
// of this problem's own steps (the demo's Show me), then a twin. A near
// miss gets "Check your sum again". No line says the answer.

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

  testWidgets('wrong again and again: reflection, every hint, then a '
      'worked example on this problem, then a twin', (
    tester,
  ) async {
    final h = await toPatch(tester, 'B');
    final log = h.flow.session.log.last;
    final said = <String>[];
    String helper() => tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .join(' | ');

    // 1: the reflection question, with no "Show me"
    await h.tile(wrongCard(tester, log.answer));
    said.add(helper());
    // the mistake's own question (QST-15), or the bars' plain one
    final m = diagnose(h.flow.lastServed!, log.tries.last);
    expect(
      find.textContaining(m?.help ?? 'Look at the bars again'),
      findsWidgets,
    );
    expect(find.textContaining('Show me'), findsNothing);
    await h.tap('Fix it');

    // 2…: a hint a rung at a time, until the worked example
    var guard = 0;
    while (find
        .textContaining('Let’s work it out together')
        .evaluate()
        .isEmpty) {
      expect(guard++, lessThan(6), reason: 'the worked example never came');
      await h.tile(wrongCard(tester, log.answer));
      if (find
          .textContaining('Let’s work it out together')
          .evaluate()
          .isEmpty) {
        said.add(helper());
      }
      if (find.textContaining('Fix it').evaluate().isNotEmpty) {
        await h.tap('Fix it');
      }
    }
    expect(guard, greaterThanOrEqualTo(2), reason: 'hints come first');
    // no hint before the worked example says the answer
    for (final s in said) {
      expect(s, isNot(contains('is ${log.answer} ')), reason: s);
    }
    while (find.text('Next step').evaluate().isNotEmpty) {
      await h.tap('Next step', exact: true);
    }
    // the worked example walks this problem (the demo's "Show me") and
    // the piece ends taught; then a twin
    await h.tap('Build it');
    await h.settle(600, 4);
    expect(log.outcome, 'taught');
    expect(find.textContaining('Let’s try one like it'), findsWidgets);
    await h.close();
  });

  testWidgets('a near miss: "Check your sum again"', (tester) async {
    final h = await toPatch(tester, 'D');
    final answer = h.flow.session.log.last.answer;
    final swapped = '$answer'.split('').reversed.join();
    if (answer < 10 || swapped == '$answer' || swapped.startsWith('0')) {
      markTestSkipped('this answer has no near miss');
      await h.close();
      return;
    }
    for (final d in swapped.split('')) {
      await tester.tap(find.byKey(ValueKey('pad-$d')));
      await tester.pump();
    }
    await h.tap('Build', exact: true);
    expect(find.textContaining('Check your sum again'), findsWidgets);
    expect(find.textContaining('Look at the bars again'), findsNothing);
    await h.close();
  });

  testWidgets('a mistake fixed: a twin follows', (tester) async {
    final h = await toPatch(tester, 'B');
    final log = h.flow.session.log.last;
    await h.tile(wrongCard(tester, log.answer));
    await h.tap('Fix it');
    await h.tile(log.answer);
    await h.settle(600, 4);
    expect(find.textContaining('Let’s try one like it'), findsWidgets);
    await h.close();
  });
}
