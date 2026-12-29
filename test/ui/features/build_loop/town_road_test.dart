import 'dart:async';

import 'package:auramath/ui/features/build_loop/game/gfx.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

/// Drawing a road and making a build bigger (AUR-223, the demo's).
void main() {
  Offset at(TownHarness h, (int, int) t) =>
      h.game.town.toScreen(iso(t.$1 * 4 + 2.0, t.$2 * 4 + 2.0));

  (int, int) tileWhere(TownHarness h, bool Function(String?) ok) {
    for (var i = -10; i < 40; i++) {
      for (var j = -10; j < 40; j++) {
        if (ok(h.game.town.roadProblem(i, j))) return (i, j);
      }
    }
    throw StateError('no such tile');
  }

  testWidgets('the menu offers a road; a finger lays it; Undo takes the '
      'stroke back; Done keeps it, and nothing can be built on it', (
    tester,
  ) async {
    final h = TownHarness(tester, 'road');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    await h.tap('Build', exact: true);
    expect(find.byKey(const ValueKey('menu-road')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('menu-road')));
    await h.settle(500, 3);
    expect(
      find.text('Drag your finger across the town to draw a road.'),
      findsOneWidget,
    );
    final t = tileWhere(h, (p) => p == null);
    h.flow.roadAt(at(h, t), start: true);
    h.flow.placePointerUp();
    await h.settle(200, 2);
    expect(h.game.town.roads, {t});
    expect(find.text('Nice road! Draw more, or tap Done.'), findsOneWidget);
    // two fingers still zoom the map while drawing (doc 1: "Zoom works at
    // all times except during a build or under a full-screen sheet")
    expect(h.game.town.zoomable, isTrue);
    final before = h.game.town.scale;
    h.game.town.panUpdate(Offset.zero, 0.8, const Offset(196, 400));
    expect(h.game.town.scale, lessThan(before));
    await h.tap('Undo');
    expect(h.game.town.roads, isEmpty);

    // water says why
    final w = tileWhere(h, (p) => p == 'Roads can’t go on water.');
    h.flow.roadAt(at(h, w), start: true);
    await h.settle(200, 2);
    expect(find.text('Roads can’t go on water.'), findsOneWidget);
    expect(h.game.town.roads, isEmpty);

    h.flow.roadAt(at(h, t), start: true);
    for (var k = 1; k < 6; k++) {
      final n = (t.$1 + k, t.$2);
      if (h.game.town.roadProblem(n.$1, n.$2) == null) {
        h.flow.roadAt(at(h, n));
      }
    }
    h.flow.placePointerUp();
    await h.settle(200, 2);
    await h.shot('road');
    await h.tap('✓ Done');
    await h.settle(300, 2);
    expect(h.flow.snapshot()['roads'], contains(equals([t.$1, t.$2])));
    expect(h.game.town.fits(t.$1, t.$2, 1, 1), isFalse);
    await h.close();
  });

  testWidgets('Make it bigger: two of Benny’s questions, and it grows', (
    tester,
  ) async {
    final h = TownHarness(tester, 'bigger');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    final item = h.flow.content.item('B02');
    final spot = tileWhere(h, (p) => p == null);
    final p =
        h.game.town.addPlaced(
            'B02',
            item.art,
            spot.$1,
            spot.$2,
            item.tilesW,
            item.tilesH,
          )
          ..done = true
          ..sprite = 'cat-${item.art}';
    unawaited(h.flow.makeBigger(p, item));
    await h.settle(500, 3);
    for (var i = 0; i < 2; i++) {
      for (final d in '${h.flow.lastRound![i].answer}'.split('')) {
        await tester.tap(find.byKey(ValueKey('job-key-$d')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('job-check')));
      await h.settle(600, 4);
    }
    await h.tap('Tick it off');
    await h.settle(800, 6);
    expect(p.size, 2);
    expect(find.text('The family cottage got bigger!'), findsOneWidget);
    await h.shot('bigger');
    final placed = (h.flow.snapshot()['placed']! as List).cast<Map>();
    expect(placed.firstWhere((e) => e['id'] == 'B02')['size'], 2);
    await h.tap('Hooray!');
    await h.close();
  });
}
