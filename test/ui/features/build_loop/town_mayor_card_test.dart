import 'dart:async';

import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:auramath/ui/features/build_loop/ui/mayor_card_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

/// The Level road and the mayor card (the demo's goals), with no level
/// number, no "n of m", no ranking, and nothing shown as lost.
void main() {
  test('the title is in words and grows with the deeds', () {
    expect(mayorTitle({}), 'New mayor');
    expect(mayorTitle({'house', 'post'}), 'Busy mayor');
    expect(mayorTitle({'house', 'post', 'garden', 'home'}), 'Builder mayor');
    expect(mayorTitle({for (final d in levelRoad) d.id}), 'Valley mayor');
  });

  testWidgets('goals show the road; the card has the title, the garden and '
      'only the trophies earned', (tester) async {
    final h = TownHarness(tester, 'mayor-card');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    h.flow.state.built.add('B01');
    h.flow.deeds.addAll({'house', 'post'});
    await h.tap('Goals', exact: true);
    await h.settle(500, 3);
    expect(find.byKey(const ValueKey('stone-house')), findsOneWidget);
    expect(find.byKey(const ValueKey('stone-night')), findsOneWidget);
    await h.shot('goals-road');
    await tester.tap(find.byKey(const ValueKey('goals-card')));
    await h.settle(600, 4);
    expect(find.text('Busy mayor'), findsOneWidget);
    expect(find.text('My Learning Garden'), findsOneWidget);
    expect(find.text('First Brick'), findsOneWidget);
    expect(find.text('Land Explorer'), findsNothing);
    expect(find.textContaining(RegExp(r'Level \d|\d+ of \d+')), findsNothing);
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
    expect(h.flow.session.seeds, before + 20);
    // once a week
    unawaited(h.flow.runFestival());
    await h.settle(300, 2);
    expect(h.flow.session.seeds, before + 20);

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
}
