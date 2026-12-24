import 'dart:async';

import 'package:auramath/ui/core/parts/speak_button.dart';
import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:auramath/ui/features/build_loop/data/worked_steps.dart';
import 'package:auramath/ui/features/build_loop/flow/town_ui.dart';
import 'package:auramath/ui/features/build_loop/ui/count_board.dart';
import 'package:auramath/ui/features/build_loop/ui/lesson_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

// The worked steps the design docs set, as the child plays them (doc 3,
// "Worked steps: how they play" and "When a step is missed twice"; doc 1,
// step 5; doc 9, "Counting aloud"): behind help_order, in the general
// buildings and the mayor's house.

const sentence = WorkStep('The wall is 71 m tall.');

/// A few frames, so the panel's resize has run.
Future<void> frames(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  Future<({TownUi ui, List<String> said, Future<void> done})> open(
    WidgetTester tester,
    List<WorkStep> steps, {
    String band = 'B',
  }) async {
    tester.view.physicalSize = const Size(393, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final said = <String>[];
    final ui = TownUi()
      ..speaker = said.add
      ..band = band;
    await tester.pumpWidget(
      MaterialApp(
        home: ReadAloud(
          say: (_) {},
          child: Scaffold(
            body: SingleChildScrollView(
              child: ListenableBuilder(
                listenable: ui,
                builder: (_, _) => LessonPanel(ui: ui, safeBottom: 0),
              ),
            ),
          ),
        ),
      ),
    );
    final done = ui.workSteps('Let’s work it out together.', steps, 'Build it');
    await frames(tester);
    return (ui: ui, said: said, done: done);
  }

  Future<void> type(WidgetTester tester, int v) async {
    for (final d in '$v'.split('')) {
      await tester.tap(find.byKey(ValueKey('pad-$d')).last);
      await tester.pump();
    }
    await tester.tap(find.text('Check').last);
    await frames(tester);
  }

  int lit(WidgetTester tester) => tester
      .widgetList<CountPiece>(find.byType(CountPiece))
      .where((p) => p.state == CountState.lit || p.state == CountState.gone)
      .length;

  Future<void> tapCard(WidgetTester tester, int times) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(find.byKey(const ValueKey('count-card')));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('one step at a time: Next step for a line, "?" with the box, '
      'Check and the pad for a sum; the answer sentence, then Build it', (
    tester,
  ) async {
    final o = await open(tester, [
      const WorkStep('The stones are 62 m.'),
      ...smallSteps(const Sum(62, 9, plus: true)),
      sentence,
    ]);
    expect(find.textContaining('The stones are 62'), findsOneWidget);
    expect(find.text('Next step'), findsOneWidget);
    expect(find.textContaining('Make a ten first'), findsNothing);
    await tester.tap(find.text('Next step'));
    await frames(tester);

    expect(
      find.text('Make a ten first. How many more from 62 to 70?'),
      findsOneWidget,
    );
    expect(find.text('Next step'), findsNothing);
    expect(find.text('Check'), findsOneWidget);
    expect(find.byKey(const ValueKey('pad-8')), findsOneWidget);
    // the step ahead stays hidden until this one is typed
    expect(find.textContaining('9 is 8'), findsNothing);
    await type(tester, 8);
    // the number shows once it is typed
    expect(
      find.text('Make a ten first. How many more from 62 to 70? 8'),
      findsOneWidget,
    );
    await type(tester, 1);
    expect(find.text('70 + 1 = ?'), findsOneWidget);
    expect(find.textContaining('71'), findsNothing);
    await type(tester, 71);
    expect(find.textContaining('The wall is 71'), findsOneWidget);
    var finished = false;
    unawaited(o.done.then((_) => finished = true));
    await tester.tap(find.text('Build it'));
    await tester.pump();
    expect(finished, isTrue);
  });

  testWidgets('a miss: "Nearly. Try that step again.", the box clears and '
      'the number is never shown; in Grades 3 and 4 the step stays, and '
      'every third miss reads it again', (tester) async {
    final o = await open(tester, [
      ...placeSteps(const Sum(264, 187, plus: true)),
      sentence,
    ], band: 'C');
    await type(tester, 365);
    expect(o.ui.coach, 'Nearly. Try that step again.');
    expect(find.text('Nearly. Try that step again.'), findsOneWidget);
    expect(find.textContaining('364'), findsNothing);
    expect(find.text('365'), findsNothing, reason: 'the box is clear');
    await type(tester, 365);
    expect(o.ui.coach, 'Nearly. Try that step again.');
    o.said.clear();
    await type(tester, 365);
    expect(o.ui.coach, '264 + 100 = ?');
    expect(o.said, isNotEmpty);
    for (var i = 0; i < 6; i++) {
      await type(tester, 1);
    }
    expect(find.text('264 + 100 = ?'), findsWidgets, reason: 'no limit');
    expect(find.textContaining('364'), findsNothing);
    await type(tester, 364);
    expect(find.text('364 + 80 = ?'), findsOneWidget);
  });

  testWidgets('Grades 1 and 2: a sum missed twice is made smaller once; a '
      'smaller step missed twice opens tap and count', (tester) async {
    final o = await open(tester, [
      smallSteps(const Sum(62, 9, plus: true)).last, // 70 + 1 = ?
      sentence,
    ]);
    expect(find.text('70 + 1 = ?'), findsOneWidget);
    await type(tester, 72);
    expect(o.ui.coach, 'Nearly. Try that step again.');
    await type(tester, 72);
    expect(o.ui.coach, 'Let’s make it smaller.');
    expect(find.text('What number comes just after 70?'), findsOneWidget);
    expect(find.text('70 + 1 = ?'), findsNothing, reason: 'it takes its place');
    expect(find.byType(CountBoard), findsNothing);
    await type(tester, 72);
    await type(tester, 72);
    expect(o.ui.coach, 'Let’s count the blocks. Tap the green ones.');
    expect(o.ui.topTitle, 'Tap the green ones');
    expect(find.byType(CountBoard), findsOneWidget);
    // the step stays on screen, under its blocks
    expect(find.text('What number comes just after 70?'), findsOneWidget);
    await type(tester, 71);
    expect(find.byType(CountBoard), findsNothing);
    expect(o.ui.topTitle, isNot('Tap the green ones'));
    expect(find.textContaining('The wall is 71'), findsOneWidget);
  });

  testWidgets('a sum that comes to 0 is never split: straight to tap and '
      'count', (tester) async {
    final o = await open(tester, [
      WorkStep(
        '4 − 4 = ?',
        answer: 0,
        sum: const Sum(4, 4, plus: false),
        count: sumBlocks(const Sum(4, 4, plus: false)),
      ),
      sentence,
    ]);
    await type(tester, 1);
    await type(tester, 1);
    expect(o.ui.coach, 'Let’s count the blocks. Tap the green ones.');
    expect(find.byType(CountBoard), findsOneWidget);
  });

  testWidgets('tap and count: any tap lights the next part to find, the '
      'count is never printed, the pad works throughout; a wrong number '
      'clears the taps and Bramble counts aloud, stopping before the last '
      'number', (tester) async {
    final steps = smallSteps(const Sum(62, 9, plus: true));
    final o = await open(tester, [steps.first, sentence]);
    await type(tester, 7);
    await type(tester, 7);
    expect(find.byType(CountBoard), findsOneWidget);
    expect(lit(tester), 0);
    o.said.clear();
    await tapCard(tester, 3);
    expect(lit(tester), 3);
    // the first time, Bramble says nothing with the taps
    expect(o.said, isEmpty);
    await tapCard(tester, 9);
    expect(lit(tester), 8, reason: 'more taps do nothing');
    final card = find.byKey(const ValueKey('count-card'));
    expect(
      find.descendant(of: card, matching: find.byType(Text)),
      findsNothing,
      reason: 'no count on the card',
    );
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.byType(CountBoard)).label,
      'Tap the green ones',
      reason: 'nor read out',
    );
    handle.dispose();
    await type(tester, 9);
    expect(lit(tester), 0, reason: 'a wrong number clears the taps');
    o.said.clear();
    await tapCard(tester, 8);
    expect(o.said, ['1', '2', '3', '4', '5', '6', '7', 'and…?']);
    // the pad still works, with the blocks open
    await type(tester, 8);
    expect(find.byType(CountBoard), findsNothing);
    expect(find.textContaining('The wall is 71'), findsOneWidget);
  });

  testWidgets('counting aloud says no numbers when one would be the answer '
      '(10 − 7), then "You found it! Now try the step again."', (tester) async {
    final s = smallSteps(
      const Sum(10, 7, plus: false),
      smaller: true,
    ).first; // a smaller step: straight to its blocks on the second miss
    final o = await open(tester, [s, sentence]);
    await type(tester, 9);
    await type(tester, 9);
    expect(find.byType(CountBoard), findsOneWidget);
    await type(tester, 9);
    o.said.clear();
    await tapCard(tester, s.count!.taps.length);
    expect(o.said.where((w) => RegExp(r'\d').hasMatch(w)), isEmpty);
    expect(o.said.last, 'You found it! Now try the step again.');
  });

  testWidgets('Help reads the step again, even with Read aloud off, and is '
      'not a miss; in tap and count it says the counting line first and '
      'keeps the taps', (tester) async {
    final steps = smallSteps(const Sum(62, 9, plus: true));
    final o = await open(tester, [steps.first, sentence]);
    o.ui.readAloud = false;
    o.said.clear();
    await tester.tap(find.text('Help').last);
    await tester.pump();
    expect(o.said, ['Make a ten first. How many more from 62 to 70?']);
    await type(tester, 7);
    expect(
      o.ui.coach,
      'Nearly. Try that step again.',
      reason: 'Help was not a miss',
    );
    await type(tester, 7);
    expect(find.byType(CountBoard), findsOneWidget);
    await tapCard(tester, 2);
    o.said.clear();
    await tester.tap(find.text('Help').last);
    await tester.pump();
    expect(o.said, [
      'Let’s count the blocks. Tap the green ones. '
          'Make a ten first. How many more from 62 to 70?',
    ]);
    expect(lit(tester), 2, reason: 'Help clears no taps');
  });

  // ── in the town ──

  Future<void> typeIn(TownHarness h, int v) async {
    for (final d in '$v'.split('')) {
      await h.tester.tap(find.byKey(ValueKey('pad-$d')).last);
      await h.tester.pump();
    }
    await h.tap('Check', exact: true);
  }

  /// Plays every step right, up to Build it.
  Future<void> walk(TownHarness h) async {
    for (var i = 0; i < 40; i++) {
      if (find.text('Build it').evaluate().isNotEmpty) return;
      final s = h.flow.ui.stepNow!;
      if (s.answer == null) {
        await h.tap('Next step', exact: true);
      } else {
        await typeIn(h, s.answer!);
      }
    }
    fail('the steps did not end');
  }

  Future<TownHarness> toPatch(WidgetTester tester, String band) async {
    final h = TownHarness(tester, 'steps');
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

  Future<void> missTile(TownHarness h, int answer) async {
    final v = h.tester
        .widgetList(find.byWidgetPredicate((w) => '${w.key}'.contains('tile-')))
        .map((w) => int.parse('${w.key}'.replaceAll(RegExp(r'\D'), '')))
        .firstWhere((v) => v != answer);
    await h.tile(v);
  }

  testWidgets('a building, Grade 2: the second miss opens the steps the '
      'child types; Build it, and the piece is taught', (tester) async {
    final h = await toPatch(tester, 'B');
    final log = h.flow.session.log.last;
    await missTile(h, log.answer);
    await h.tap('Fix it');
    await missTile(h, log.answer);
    expect(find.textContaining('Let’s work it out together'), findsWidgets);
    while (h.flow.ui.stepNow!.answer == null) {
      await h.tap('Next step', exact: true);
    }
    expect(find.text('Check'), findsOneWidget);
    expect(find.text('Next step'), findsNothing);
    await walk(h);
    await h.tap('Build it');
    await h.settle(600, 4);
    expect(log.outcome, 'taught');
    await h.close();
  });

  testWidgets('a building, Grade 3: the steps go a place at a time and are '
      'typed', (tester) async {
    final h = await toPatch(tester, 'C');
    final log = h.flow.session.log.last;
    Future<void> miss() async {
      for (final d in '${log.answer + 1}'.split('')) {
        await tester.tap(find.byKey(ValueKey('pad-$d')).last);
        await tester.pump();
      }
      await h.tap('Build', exact: true);
      await h.settle(500, 6);
    }

    await miss();
    await h.tap('Fix it');
    await miss();
    expect(find.textContaining('Let’s work it out together'), findsWidgets);
    var typed = 0;
    for (var i = 0; i < 40; i++) {
      if (find.text('Build it').evaluate().isNotEmpty) break;
      final s = h.flow.ui.stepNow!;
      if (s.answer == null) {
        await h.tap('Next step', exact: true);
      } else {
        expect(s.text, endsWith('= ?'));
        await typeIn(h, s.answer!);
        typed++;
      }
    }
    expect(typed, greaterThan(0));
    await h.tap('Build it');
    await h.settle(600, 4);
    expect(log.outcome, 'taught');
    await h.close();
  });

  testWidgets('the mayor’s house: “Let’s do it together.”, the steps typed, '
      'the bars fill at the last step, Build it, taught', (tester) async {
    final h = TownHarness(tester, 'house-steps');
    await h.open(spec: const TownSpec(helpOrder: true));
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
    final log = h.flow.session.log.last;
    await missTile(h, log.answer);
    await h.tap('Fix it');
    await h.settle(300, 2);
    await missTile(h, log.answer);
    expect(find.textContaining('Let’s do it together'), findsWidgets);
    while (h.flow.ui.stepNow!.answer == null) {
      await h.tap('Next step', exact: true);
    }
    expect(find.text('Check'), findsOneWidget);
    expect(h.flow.ui.bondWhole, isNull, reason: 'not filled before the end');
    await walk(h);
    expect(h.flow.ui.bondWhole, log.answer);
    await h.tap('Build it');
    await h.settle(600, 4);
    expect(log.outcome, 'taught');
    await h.close();
  });
}
