import 'dart:async';

import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:auramath/ui/features/build_loop/ui/mayor_card_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

/// The mayor card: the level ring and "Level N" (D-2026-12-24-11, the
/// design), with no "n of m", no ranking, and nothing shown as lost.
void main() {
  test('the title is in words and grows with the deeds', () {
    expect(mayorTitle({}), 'New mayor');
    expect(mayorTitle({'house', 'post'}), 'Busy mayor');
    expect(mayorTitle({'house', 'post', 'garden', 'home'}), 'Builder mayor');
    expect(mayorTitle({for (final d in levelDeeds) d.id}), 'Valley mayor');
  });

  test('Level N is the title\'s place; the ring fills on the way to the '
      'next and is full at the last', () {
    expect(mayorLevel({}), 1);
    expect(ringFill({}), 0);
    expect(mayorLevel({'house'}), 1);
    expect(ringFill({'house'}), 0.5);
    expect(mayorLevel({'house', 'post'}), 2);
    expect(ringFill({'house', 'post'}), 0);
    expect(mayorLevel({'house', 'post', 'garden'}), 2);
    expect(ringFill({'house', 'post', 'garden'}), 0.5);
    final all = {for (final d in levelDeeds) d.id};
    expect(mayorLevel(all), 4);
    expect(ringFill(all), 1);
    // deeds that are not on the ring (jobs, festivals) move nothing
    expect(mayorLevel({'job-post', 'tricky', 'fest-2026-12-21'}), 1);
  });

  testWidgets('goals are words only; the card has the ring, the level, the '
      'garden and only the trophies earned', (tester) async {
    final h = TownHarness(tester, 'mayor-card');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    h.flow.state.built.add('B01');
    h.flow.deeds.addAll({'house', 'post'});
    await h.tap('Goals', exact: true);
    await h.settle(500, 3);
    expect(find.byKey(const ValueKey('level-ring')), findsNothing);
    await h.shot('goals');
    await tester.tap(find.byKey(const ValueKey('goals-card')));
    await h.settle(600, 4);
    expect(find.text('Busy mayor'), findsOneWidget);
    expect(find.text('My Learning Garden'), findsOneWidget);
    expect(find.byKey(const ValueKey('level-ring')), findsOneWidget);
    expect(find.text('Level 2'), findsOneWidget);
    expect(find.text('First Brick'), findsOneWidget);
    expect(find.text('Land Explorer'), findsNothing);
    // the next trophy is one empty place and one line, never a count
    expect(find.byKey(const ValueKey('trophy-next')), findsOneWidget);
    expect(find.text('Next: finish 3 buildings'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d+ of \d+')), findsNothing);
    // the coins, as a number, under the name
    expect(find.byKey(const ValueKey('mayor-coins')), findsOneWidget);
    await h.shot('card');
    await h.close();
  });

  testWidgets('the deeds are kept with the town', (tester) async {
    final h = TownHarness(tester, 'mayor-deeds');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    h.flow.deeds.addAll({'house', 'post'});
    expect(h.flow.snapshot()['deeds'], containsAll(['house', 'post']));
    await h.close();
  });

  testWidgets('four days in town this week: a lantern festival, once; and '
      'a sticker for each townsperson helped', (tester) async {
    final thursday = DateTime(2026, 12, 24, 10);
    final h = TownHarness(tester, 'mayor-lanterns');
    await h.open(
      startInTown: true,
      now: () => thursday,
      spec: const TownSpec(lanterns: true, scrapbook: true),
    );
    await h.settle(500, 3);
    h.flow.visits
      ..clear()
      ..addAll([for (var d = 21; d <= 24; d++) DateTime(2026, 12, d)]);
    expect(h.flow.lanterns, 4);
    final before = h.flow.session.seeds;
    unawaited(h.flow.runFestival());
    await h.settle(600, 4);
    expect(find.textContaining('lantern festival'), findsOneWidget);
    await h.tap('Hooray!');
    // a cheer, never coins for days played (D-2026-12-24-11)
    expect(h.flow.session.seeds, before);
    // once a week
    unawaited(h.flow.runFestival());
    await h.settle(300, 2);
    expect(h.flow.session.seeds, before);

    h.flow.deeds.addAll({'job-post', 'job-lane'});
    expect([for (final s in h.flow.stickers) s.who], ['Ollie']);
    unawaited(h.flow.mayorCard());
    await h.settle(600, 4);
    expect(find.text('My Scrapbook'), findsOneWidget);
    expect(find.text('Lantern festival!'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d+ (days|of)')), findsNothing);
    await h.shot('card-lanterns');
    await h.tap('Back to my town');
    await h.close();
  });

  testWidgets('switches off (the handoff\'s start): no lanterns, no '
      'festival, no Three Lanterns trophy and no Scrapbook', (tester) async {
    final thursday = DateTime(2026, 12, 24, 10);
    final h = TownHarness(tester, 'mayor-no-lanterns');
    await h.open(startInTown: true, now: () => thursday);
    await h.settle(500, 3);
    h.flow.visits
      ..clear()
      ..addAll([for (var d = 21; d <= 24; d++) DateTime(2026, 12, d)]);
    expect(h.flow.lanterns, 4);
    final before = h.flow.session.seeds;
    unawaited(h.flow.runFestival());
    await h.settle(600, 4);
    expect(find.textContaining('lantern festival'), findsNothing);
    expect(h.flow.session.seeds, before);
    expect([
      for (final t in h.flow.trophies) t.name,
    ], isNot(contains('Three Lanterns')));
    h.flow.deeds.addAll({'job-post'});
    unawaited(h.flow.mayorCard());
    await h.settle(600, 4);
    // the card itself is open, with its way back
    expect(find.text('Back to my town'), findsOneWidget);
    expect(find.text('My Scrapbook'), findsNothing);
    expect(find.text('This week’s lanterns'), findsNothing);
    await h.tap('Back to my town');
    await h.close();
  });

  testWidgets('a new level has its morning: "Level N! Good morning", one '
      'true "because you…" line, and only once', (tester) async {
    final h = TownHarness(tester, 'level-morning');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    // a new town starts at Level 1 (the house is built when it opens)
    h.flow.deeds
      ..removeWhere((d) => d.startsWith('seen-L'))
      ..add('seen-L1');
    h.flow.deeds.addAll({'house', 'post', 'garden'});
    unawaited(h.flow.runLevelMorning());
    await h.settle(600, 4);
    expect(
      find.textContaining(
        'Level 2! Good morning, Busy mayor! Because you helped Ollie with '
        'the post and made Maria’s garden.',
      ),
      findsOneWidget,
    );
    await h.tap('Hooray!');
    expect(h.flow.snapshot()['deeds'], contains('seen-L2'));
    // the same level again: no card
    unawaited(h.flow.runLevelMorning());
    await h.settle(300, 2);
    expect(h.flow.ui.helper, isNull);
    await h.close();
  });

  testWidgets('a town from before this starts where it is, with no card', (
    tester,
  ) async {
    final h = TownHarness(tester, 'level-morning-old');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    h.flow.deeds
      ..removeWhere((d) => d.startsWith('seen-L'))
      ..addAll({'house', 'post', 'garden', 'home'});
    unawaited(h.flow.runLevelMorning());
    await h.settle(300, 2);
    expect(find.textContaining('Good morning'), findsNothing);
    expect(h.flow.snapshot()['deeds'], contains('seen-L3'));
    await h.close();
  });
}
