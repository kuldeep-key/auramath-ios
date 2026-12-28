import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:flutter/material.dart';
import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

// The rest of the town beyond day one's happy path: the sheets, a build
// with a site check, two wrong answers (worked steps), leaving part-way
// and coming back, sunset and the grown-ups' report, typed answers
// (bands C–D), and the other two site checks.
/// These tests cover the site checks, which sit behind a switch that
/// starts off (the design docs leave them out): the switch is on here.
const _checksOn = TownSpec(siteChecks: true);

void main() {
  testWidgets('a vegetable patch: site check, worked steps, a break', (
    tester,
  ) async {
    final h = TownHarness(tester, 'veg');
    await h.open(startInTown: true, spec: _checksOn);
    await h.settle(500, 3);

    // no day count and no board of other towns for the child (V52-11)
    expect(find.text('Town days'), findsNothing);
    expect(find.text('Neighbours'), findsNothing);

    await h.tap('Build', exact: true);
    await h.tap('Farm');
    await h.tap('Vegetable patch');
    await h.tap('Place it');
    await h.settle();
    await h.tap('Place here');
    await h.tap('Let’s build');
    await h.settle(700, 6);

    // piece 1, right
    await h.tile(h.flow.session.log.last.answer);
    await h.settle(500, 3);

    // the site check before piece 2: which holds more
    expect(find.text('Site check'), findsOneWidget);
    // seed packets are drawn as seeds, not as the brick carts
    expect(find.text('Each stack is 10 bricks.'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('The packet with')), findsNWidgets(2));
    await h.shot('carts');
    final pair = h.flow.content.checkBefore('B03-P2', 'B')!.firstPlay.options!;
    final big = pair.reduce((a, b) => a > b ? a : b);
    final small = pair.reduce((a, b) => a < b ? a : b);
    await h.tile(small);
    await h.shot('carts-wrong');
    await h.tap('Fix it');
    await h.tile(big);
    expect(find.text('Yes! ${compareWhy(big, small)}'), findsOneWidget);
    await h.tap('Next');
    await h.settle(500, 4);

    // piece 2: wrong twice, so the fox works it through
    final p2 = h.flow.session.log.last;
    final wrong = tester
        .widgetList(find.byWidgetPredicate((w) => '${w.key}'.contains('tile-')))
        .map((w) => int.parse('${w.key}'.replaceAll(RegExp(r'\D'), '')))
        .where((v) => v != p2.answer)
        .toList();
    await h.tile(wrong.first);
    expect(find.textContaining('Look at the bars again'), findsOneWidget);
    await h.shot('off-piece');
    await h.tap('Show me');
    await h.tile(wrong.last);
    expect(find.text('Next step'), findsOneWidget);
    await h.shot('worked-steps');
    await h.tap('Next step');
    await h.tap('Next step');
    await h.tap('Next step');
    await h.tap('Build it');
    await h.settle(500, 4);
    expect(p2.outcome, 'taught');

    // piece 3: take a break, then come back to it
    await tester.tap(find.byKey(const ValueKey('lesson-back')));
    await h.settle();
    expect(find.text('Take a break?'), findsOneWidget);
    await h.shot('take-a-break');
    await h.tap('Back to town');
    await h.settle(600, 6);
    expect(find.textContaining('will wait for you'), findsOneWidget);
    await h.shot('waiting');
    await h.settle(800, 5);
    final p = h.game.town.placed.single;
    expect(p.stage, 2);
    await tester.tapAt(h.game.town.placedBounds(p).center);
    await h.settle();
    expect(
      find.textContaining('is waiting. Shall we build it?'),
      findsOneWidget,
    );
    await h.tap('Let’s build');
    await h.settle(700, 6);
    for (var i = 0; i < 2; i++) {
      await h.settle(400, 3);
      await h.tile(h.flow.session.log.last.answer);
    }
    await h.settle(900, 8);
    expect(
      find.textContaining('The vegetable patch is finished!'),
      findsOneWidget,
    );
    await h.shot('veg-finished');
    await h.tap('Yay!');
    expect(h.flow.state.built, contains('B03'));
    expect(h.flow.session.checks.single.outcome, 'fixed');

    // the patch is planted as it is finished: sprouts, not ready yet
    await h.settle(600, 4);
    expect(p.crop, isNotNull);
    expect(p.ready, isFalse);
    await h.shot('sprouts');
    // tapped while it grows, the fox says how far along it is
    await tester.tapAt(h.game.town.placedBounds(p).center);
    await h.settle();
    expect(find.textContaining('are ready!'), findsNothing);
    expect(find.textContaining('have just come up'), findsOneWidget);
    await h.settle(800, 5);

    // it grows on the town's own clock: leaves, then carrots to pick
    h.game.town.cropStageSeconds = 2;
    await h.settle(500, 3);
    expect(p.crop, inInclusiveRange(0.5, 1.5));
    await h.shot('leaves');
    h.game.town.cropStageSeconds = 600;
    final leafy = p.crop!;
    if (leafy < 1) p.crop = 1.2;
    await tester.tapAt(h.game.town.placedBounds(p).center);
    await h.settle();
    expect(find.textContaining('nearly ready to pick'), findsOneWidget);
    await h.settle(800, 5);
    h.game.town.cropStageSeconds = 2;
    await h.settle(500, 6);
    expect(p.ready, isTrue);
    await h.shot('ready');
    final kept = (h.flow.snapshot()['placed']! as List).single as Map;
    expect((kept['crop'], kept['picked']), (2000, 0));

    // picking is a question: a wrong card first, then the right one
    h.game.town.cropStageSeconds = 60;
    final seeds = h.flow.session.seeds;
    await tester.tapAt(h.game.town.placedBounds(p).center);
    await h.settle();
    expect(find.text('The carrots are ready! Shall we pick them?'), findsOne);
    await h.tap('Let’s pick');
    await h.settle(700, 6);
    final q = h.flow.session.log.last;
    expect(q.id, 'B03-H1');
    expect(find.text('Picking the carrots'), findsOneWidget);
    expect(find.textContaining('How much is left to pick?'), findsWidgets);
    await h.shot('picking');
    final off = tester
        .widgetList(find.byWidgetPredicate((w) => '${w.key}'.contains('tile-')))
        .map((w) => int.parse('${w.key}'.replaceAll(RegExp(r'\D'), '')))
        .firstWhere((v) => v != q.answer);
    await h.tile(off);
    expect(find.textContaining('Look at the bars again'), findsOneWidget);
    expect(p.ready, isTrue); // a wrong answer picks nothing
    await h.tap('Fix it');
    await h.tile(q.answer);
    // the "Therefore…" line (point 14) comes first, ~2.2 s
    await h.settle(700, 10);
    expect(find.textContaining('A basket of fresh carrots!'), findsOneWidget);
    await h.shot('picked');
    await h.tap('Yay!');
    await h.settle(600, 4);

    // seeds for it, new sprouts in its place, and it is kept
    expect(h.flow.session.seeds, seeds + 5);
    expect(p.picked, 1);
    expect(p.ready, isFalse);
    expect(q.outcome, 'fixed');
    final after = (h.flow.snapshot()['placed']! as List).single as Map;
    expect(after['picked'], 1);
    expect(after['crop'], lessThan(2000));

    // and the next picking asks the other question
    h.game.town.cropStageSeconds = 0.5;
    await h.settle(500, 4);
    expect(p.ready, isTrue);
    await tester.tapAt(h.game.town.placedBounds(p).center);
    await h.settle();
    await h.tap('Later');
    expect(p.ready, isTrue);
    await tester.tapAt(h.game.town.placedBounds(p).center);
    await h.settle();
    await h.tap('Let’s pick');
    await h.settle(700, 6);
    expect(h.flow.session.log.last.id, 'B03-H2');
    // a break leaves the carrots in the ground
    await tester.tap(find.byKey(const ValueKey('lesson-back')));
    await h.settle();
    await h.tap('Back to town');
    await h.settle(600, 6);
    expect(find.textContaining('The carrots will wait'), findsOneWidget);
    expect((p.ready, p.picked), (true, 1));
    await h.settle(800, 5);
    await h.close();
  });

  testWidgets('sunset, goodnight, and the hold goes on to the passcode', (
    tester,
  ) async {
    final h = TownHarness(tester, 'night');
    var gate = 0;
    await h.open(
      spec: _checksOn,
      startInTown: true,
      dayLength: Duration.zero,
      onHome: () => gate++,
    );
    await h.settle(500, 3);
    expect(find.text('Today in Sunny Meadow'), findsOneWidget);
    expect(find.text('Time to rest, Mayor. See you tomorrow!'), findsOneWidget);
    await h.shot('sunset');
    await h.tap('Goodnight');
    await h.settle();
    expect(find.text('Goodnight, Mayor!'), findsOneWidget);
    await h.shot('goodnight');
    final g = await tester.startGesture(
      tester.getCenter(find.text('Grown-ups: hold 3 s')),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 3));
    await h.settle();
    await g.up();
    await h.settle();
    // never straight to a report: the hold leads to the grown-up gate
    // (the passcode, then the Family area)
    expect(gate, 1);
    expect(find.text('Today in Sunny Meadow'), findsNothing);
    await h.close();
  });

  testWidgets('band C types its answers; planks into tens and ones', (
    tester,
  ) async {
    final h = TownHarness(tester, 'bandc');
    await h.open(band: 'C', tryCheck: 'planks', spec: _checksOn);
    await h.settle(500, 3);
    await h.meet();
    await h.tap('Show me');
    await tester.tapAt(h.game.town.toScreen(h.game.town.plotCenter));
    await h.settle();
    await h.tap('Mayor\'s house');
    await h.settle(500, 3);
    await h.tap('Let’s build');
    await h.settle(600, 5);
    await h.tap('A part');
    await h.settle(800, 5);

    // walls: type the answer and Build
    expect(find.byKey(const ValueKey('pad-rub')), findsOneWidget);
    await h.shot('typed-answer');
    await _type(tester, h.game.site.truth.walls.round());
    await h.settle(200, 1);
    await h.tap('Build', exact: true);
    await h.settle(600, 8);
    if (find.text('Skip').evaluate().isNotEmpty) await h.tap('Skip');
    await h.settle(500, 3);

    // before the roof: sort the planks
    expect(find.text('Tens'), findsOneWidget);
    await h.shot('planks');
    for (var guard = 0; guard < 40; guard++) {
      final items = find.byWidgetPredicate(
        (w) => '${w.key}'.contains('plank-'),
      );
      if (items.evaluate().isEmpty) break;
      final w = tester.widget(items.first);
      final from = tester.getCenter(items.first);
      // the zones move as they fill, so find the target afresh
      final to =
          tester.getCenter(
            find.text('${w.key}'.contains('plank-ten') ? 'Tens' : 'Ones'),
          ) +
          const Offset(0, 30);
      final gesture = await tester.startGesture(from);
      await gesture.moveTo(from + (to - from) / 2);
      await gesture.moveTo(to);
      await gesture.up();
      await h.settle(100, 1);
    }
    await h.settle(400, 3);
    expect(find.textContaining('How many planks is that?'), findsOneWidget);
    await h.shot('planks-total');
    final total = h.flow.content
        .checkToTry('planks', 'C')!
        .firstPlay
        .givens
        .first;
    await h.tile(total);
    expect(find.textContaining('The planks are ready!'), findsOneWidget);
    await h.tap('Next');
    await h.settle(500, 4);
    expect(find.textContaining('How many blocks does the roof have'), findsOneWidget);
    await h.close();
  });

  testWidgets('the next planting peg', (tester) async {
    final h = TownHarness(tester, 'pegs');
    await h.open(tryCheck: 'pegs', spec: _checksOn);
    await h.settle(500, 3);
    await h.meet();
    await h.tap('Show me');
    await tester.tapAt(h.game.town.toScreen(h.game.town.plotCenter));
    await h.settle();
    await h.tap('Mayor\'s house');
    await h.settle(500, 3);
    await h.tap('Let’s build');
    await h.settle(600, 5);
    await h.tap('A part');
    await h.settle(800, 5);
    await h.tile(h.game.site.truth.walls.round());
    await h.settle(600, 4);
    if (find.text('Skip').evaluate().isNotEmpty) await h.tap('Skip');
    await h.settle(500, 3);
    final set = h.flow.content.checkToTry('pegs', 'B')!.firstPlay;
    expect(find.textContaining('empty peg'), findsOneWidget);
    await h.shot('pegs');
    await h.tile(set.answer);
    expect(find.textContaining('The peg is in!'), findsOneWidget);
    await h.shot('peg-in');
    await h.tap('Next');
    await h.close();
  });

  Future<void> typedWalls(TownHarness h, WidgetTester tester) async {
    await h.settle(500, 3);
    await h.meet();
    await h.tap('Show me');
    await tester.tapAt(h.game.town.toScreen(h.game.town.plotCenter));
    await h.settle();
    await h.tap('Mayor\'s house');
    await h.settle(500, 3);
    await h.tap('Let’s build');
    await h.settle(600, 5);
    await h.tap('A part');
    await h.settle(800, 5);
    await _type(tester, h.game.site.truth.walls.round());
    await h.settle(200, 1);
    await h.tap('Build', exact: true);
    await h.settle(600, 8);
    if (find.text('Skip').evaluate().isNotEmpty) await h.tap('Skip');
    await h.settle(500, 3);
  }

  testWidgets('two empty pegs, set one after the other', (tester) async {
    final h = TownHarness(tester, 'pegs2');
    await h.open(band: 'C', tryCheck: 'pegs', spec: _checksOn);
    await typedWalls(h, tester);
    final set = h.flow.content.checkToTry('pegs', 'C')!.firstPlay;
    expect(set.pegAnswers, hasLength(2));
    expect(find.textContaining('empty pegs'), findsOneWidget);
    await h.shot('pegs-two');
    await h.tile(set.pegAnswers[0]);
    await h.settle(500, 3);
    await h.tile(set.pegAnswers[1]);
    expect(find.textContaining('The pegs are in!'), findsOneWidget);
    // the row said in order, every peg in its place
    expect(
      find.textContaining(set.pegDoneLine.split('.').first),
      findsOneWidget,
    );
    await h.tap('Next');
    await h.close();
  });

  testWidgets('band D sorts boxes of 100 too', (tester) async {
    final h = TownHarness(tester, 'hundreds');
    await h.open(band: 'D', tryCheck: 'planks', spec: _checksOn);
    await typedWalls(h, tester);
    expect(find.text('Hundreds'), findsOneWidget);
    await h.shot('planks-hundreds');
    for (var guard = 0; guard < 60; guard++) {
      final items = find.byWidgetPredicate(
        (w) => '${w.key}'.contains('plank-'),
      );
      if (items.evaluate().isEmpty) break;
      final key = '${tester.widget(items.first).key}';
      final from = tester.getCenter(items.first);
      final to =
          tester.getCenter(
            find.text(
              key.contains('plank-hundred')
                  ? 'Hundreds'
                  : key.contains('plank-ten')
                  ? 'Tens'
                  : 'Ones',
            ),
          ) +
          const Offset(0, 30);
      final gesture = await tester.startGesture(from);
      await gesture.moveTo(from + (to - from) / 2);
      await gesture.moveTo(to);
      await gesture.up();
      await h.settle(100, 1);
    }
    await h.settle(400, 3);
    final set = h.flow.content.checkToTry('planks', 'D')!.firstPlay;
    expect(set.planks.hundreds, greaterThan(0));
    expect(find.textContaining('How many planks is that?'), findsOneWidget);
    await h.tile(set.planksTotal);
    expect(find.textContaining('The planks are ready!'), findsOneWidget);
    await h.tap('Next');
    await h.close();
  });

  testWidgets('switch off (the design docs\' start): no site check '
      'between the pieces', (tester) async {
    final h = TownHarness(tester, 'nochecks');
    await h.open(band: 'C', tryCheck: 'planks');
    await h.settle(500, 3);
    await h.meet();
    await h.tap('Show me');
    await tester.tapAt(h.game.town.toScreen(h.game.town.plotCenter));
    await h.settle();
    await h.tap('Mayor\'s house');
    await h.settle(500, 3);
    await h.tap('Let’s build');
    await h.settle(600, 5);
    await h.tap('A part');
    await h.settle(800, 5);
    // the walls, then straight on: no planks to sort before the roof
    expect(find.byKey(const ValueKey('pad-rub')), findsOneWidget);
    await _type(tester, h.game.site.truth.walls.round());
    await h.settle(200, 1);
    await h.tap('Build', exact: true);
    await h.settle(600, 8);
    if (find.text('Skip').evaluate().isNotEmpty) await h.tap('Skip');
    await h.settle(500, 3);
    expect(find.text('Tens'), findsNothing);
    expect(h.flow.session.checks, isEmpty);
    // the roof's question is up, its pad ready
    expect(find.byKey(const ValueKey('pad-rub')), findsOneWidget);
    await h.close();
  });
}

/// Types [n] on the lesson's number pad.
Future<void> _type(WidgetTester tester, int n) async {
  for (final d in '$n'.split('')) {
    await tester.tap(find.byKey(ValueKey('pad-$d')));
    await tester.pump(const Duration(milliseconds: 50));
  }
}
