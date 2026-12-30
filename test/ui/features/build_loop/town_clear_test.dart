import 'dart:async';

import 'package:auramath/ui/features/build_loop/game/gfx.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

/// The town never simply runs out of room: the wild ground round it,
/// trees and all, can be cleared with one of Benny's questions, and a
/// build stands there after.
void main() {
  Offset at(TownHarness h, int i, int j) =>
      h.game.town.toScreen(iso(i * 4 + 2.0, j * 4 + 2.0));

  testWidgets('trees in the way: a question clears them, and the build '
      'stands there; the cleared ground is kept', (tester) async {
    final h = TownHarness(tester, 'clear');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    await h.tap('Build', exact: true);
    await h.tap('Farm');
    await h.tap('Vegetable patch');
    await h.tap('Place it');
    await h.settle();
    final town = h.game.town;
    final g = town.placing!;

    // the nearest wild spot where it would stand once cleared
    (int, int)? wild;
    var best = 1 << 30;
    for (var i = -6; i < 30; i++) {
      for (var j = -6; j < 30; j++) {
        final c = town.toClear(i, j, g.w, g.h);
        final d = (i - g.i) * (i - g.i) + (j - g.j) * (j - g.j);
        if (c != null && c.isNotEmpty && d < best) {
          wild = (i, j);
          best = d;
        }
      }
    }
    expect(wild, isNotNull, reason: 'there is wild ground round the town');
    // water is never ground to clear
    final water = [
      for (var i = -6; i < 40; i++)
        for (var j = -6; j < 40; j++)
          if (town.roadProblem(i, j) == 'Roads can’t go on water.') (i, j),
    ].first;
    expect(town.toClear(water.$1, water.$2, 1, 1), isNull);
    final (wi, wj) = wild!;
    expect(town.fits(wi, wj, g.w, g.h), isFalse);

    // drag it there
    h.flow.placePointerDown(at(h, g.i, g.j));
    h.flow.placePointerMove(at(h, wi, wj));
    h.flow.placePointerUp();
    await h.settle(300, 2);
    expect((g.i, g.j), (wi, wj));
    expect(g.fits, isFalse);
    expect(
      find.text('Trees grow here. Tap Place here to clear them!'),
      findsOneWidget,
    );
    // look there, as a child dragging it would
    unawaited(town.lookAt(wi, wj, g.w, g.h, toScale: 1.4, fy: 0.45, ms: 300));
    await h.settle(400, 3);
    await h.shot('trees-here');

    await h.tap('Place here');
    expect(find.textContaining('Shall we clear a space?'), findsOneWidget);
    await h.shot('clear-ask');
    // while the fox asks, a drag leaves the build where it is
    h.flow.placePointerDown(at(h, wi, wj));
    h.flow.placePointerMove(at(h, wi + 3, wj + 3));
    h.flow.placePointerUp();
    await h.settle(200, 2);
    expect((g.i, g.j), (wi, wj));
    expect(find.text('Clear it!'), findsOneWidget);
    await h.tap('Clear it!');
    await h.settle(500, 3);
    await h.shot('clear-question');
    final q = h.flow.lastRound!.single;
    for (final d in '${q.answer}'.split('')) {
      await tester.tap(find.byKey(ValueKey('job-key-$d')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey('job-check')));
    await h.settle(600, 6);
    for (final label in ['Tick it off ✓', 'Thank you!']) {
      if (find.text(label).evaluate().isNotEmpty) await h.tap(label);
    }
    await h.settle(500, 4);

    expect(town.cleared, isNotEmpty);
    expect(g.fits, isTrue);
    expect(h.flow.snapshot()['cleared'], isNotEmpty);
    await h.shot('cleared');

    await h.tap('Place here');
    expect(find.text('Let’s build'), findsOneWidget);
    await h.close();
  });

  testWidgets('Not now leaves the trees, and the build can go elsewhere', (
    tester,
  ) async {
    final h = TownHarness(tester, 'clear-no');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    await h.tap('Build', exact: true);
    await h.tap('Farm');
    await h.tap('Vegetable patch');
    await h.tap('Place it');
    await h.settle();
    final town = h.game.town;
    final g = town.placing!;
    (int, int)? wild;
    for (var i = -6; i < 30 && wild == null; i++) {
      for (var j = -6; j < 30; j++) {
        if (town.toClear(i, j, g.w, g.h)?.isNotEmpty ?? false) {
          wild = (i, j);
          break;
        }
      }
    }
    final (wi, wj) = wild!;
    h.flow.placePointerDown(at(h, g.i, g.j));
    h.flow.placePointerMove(at(h, wi, wj));
    h.flow.placePointerUp();
    await h.settle(300, 2);
    await h.tap('Place here');
    await h.tap('Not now');
    await h.settle(300, 2);
    expect(town.cleared, isEmpty);
    expect(find.text('Place here'), findsOneWidget);
    await h.close();
  });

  testWidgets('a tap on Coins or a sign while the fox asks never loses '
      'his question', (tester) async {
    final h = TownHarness(tester, 'fox-waits');
    await h.open();
    await h.settle(500, 4);
    expect(find.text('Hello!'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('town-coins')));
    await h.settle();
    expect(find.textContaining('These are your coins!'), findsNothing);
    await h.flow.tapSignOf('R1').timeout(const Duration(seconds: 1));
    await h.settle(200, 2);
    expect(find.text('Hello!'), findsOneWidget);
    await h.close();
  });
}
