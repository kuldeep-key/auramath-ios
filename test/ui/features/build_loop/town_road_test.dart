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

  const lane = 'There’s a lane there already.';
  bool byLane(TownHarness h, (int, int) t, int d) {
    for (var a = -d; a <= d; a++) {
      for (var b = -d; b <= d; b++) {
        if (a.abs() + b.abs() > d || (a == 0 && b == 0)) continue;
        if (h.game.town.roadProblem(t.$1 + a, t.$2 + b) == lane) return true;
      }
    }
    return false;
  }

  /// A free tile side by side with a lane.
  (int, int) laneSide(TownHarness h) {
    for (var i = -10; i < 40; i++) {
      for (var j = -10; j < 40; j++) {
        if (h.game.town.roadProblem(i, j) == null && byLane(h, (i, j), 1)) {
          return (i, j);
        }
      }
    }
    throw StateError('no tile by a lane');
  }

  /// A free tile with free tiles round it, far from any lane.
  (int, int) farTile(TownHarness h) {
    for (var i = -10; i < 40; i++) {
      for (var j = -10; j < 40; j++) {
        if (h.game.town.roadProblem(i, j) == null &&
            h.game.town.roadProblem(i + 1, j) == null &&
            !byLane(h, (i, j), 4)) {
          return (i, j);
        }
      }
    }
    throw StateError('no far tile');
  }

  Future<void> openRoad(TownHarness h, WidgetTester tester) async {
    await h.open(startInTown: true);
    await h.settle(500, 3);
    await h.tap('Build', exact: true);
    await tester.tap(find.byKey(const ValueKey('menu-road')));
    await h.settle(500, 3);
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
    final t = laneSide(h);
    h.flow.placePointerDown(at(h, t));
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
    h.flow.placePointerDown(at(h, w));
    h.flow.placePointerUp();
    await h.settle(200, 2);
    expect(find.text('Roads can’t go on water.'), findsOneWidget);
    expect(h.game.town.roads, isEmpty);

    h.flow.placePointerDown(at(h, t));
    for (var k = 1; k < 6; k++) {
      final n = (t.$1 + k, t.$2);
      if (h.game.town.roadProblem(n.$1, n.$2) == null) {
        h.flow.placePointerMove(at(h, n));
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

  testWidgets('a road that joins nothing is not done: Done says why, and '
      'Undo or joining it to a lane lets it finish', (tester) async {
    final h = TownHarness(tester, 'road-join');
    await openRoad(h, tester);
    final far = farTile(h);
    h.flow.placePointerDown(at(h, far));
    h.flow.placePointerUp();
    await h.settle(200, 2);
    expect(h.game.town.roads, {far});
    const join =
        'Roads must join a path or another road. Draw it to one, or tap Undo.';
    expect(find.text(join), findsOneWidget);
    expect(h.flow.ui.placeFits, isFalse);
    await h.tap('✓ Done');
    await h.settle(300, 2);
    // still drawing: the bar is up, the road kept for joining
    expect(find.text('✓ Done'), findsOneWidget);
    expect(h.game.town.roads, {far});
    await h.tap('Undo');
    await h.settle(200, 2);
    expect(h.game.town.roads, isEmpty);
    expect(h.flow.ui.placeFits, isTrue);

    // one end on a lane is enough; a quick finger leaves no gaps
    final t = laneSide(h);
    h.flow.placePointerDown(at(h, t));
    final n = (t.$1 + 3, t.$2);
    final free = [
      for (var k = 1; k <= 3; k++)
        h.game.town.roadProblem(t.$1 + k, t.$2) == null,
    ];
    h.flow.placePointerMove(at(h, n));
    h.flow.placePointerUp();
    await h.settle(200, 2);
    for (var k = 1; k <= 3; k++) {
      if (free[k - 1]) expect(h.game.town.roads, contains((t.$1 + k, t.$2)));
    }
    expect(h.flow.ui.placeFits, isTrue);
    await h.tap('✓ Done');
    await h.settle(300, 2);
    expect(find.text('✓ Done'), findsNothing);
    await h.close();
  });

  testWidgets('a finger on Undo or Done that slides lays no road, so Done '
      'still lets go after an Undo', (tester) async {
    final h = TownHarness(tester, 'road-buttons');
    await openRoad(h, tester);
    final far = farTile(h);
    h.flow.placePointerDown(at(h, far));
    h.flow.placePointerUp();
    expect(h.game.town.roads, {far});
    await h.tap('Undo');
    await h.settle(200, 2);
    expect(h.game.town.roads, isEmpty);
    // a finger that went down on a button (not the map) and slid over
    // the town: no tile under it
    h.flow.placePointerMove(at(h, far));
    h.flow.placePointerUp();
    expect(h.game.town.roads, isEmpty);
    expect(h.flow.ui.placeFits, isTrue);
    await h.tap('✓ Done');
    await h.settle(300, 2);
    expect(find.text('✓ Done'), findsNothing);
    await h.close();
  });

  testWidgets('a real finger sliding on Undo, then on Done: no stray road, '
      'and Done lets go', (tester) async {
    final h = TownHarness(tester, 'road-slide');
    await openRoad(h, tester);
    final far = farTile(h);
    h.flow.placePointerDown(at(h, far));
    h.flow.placePointerUp();
    expect(h.flow.ui.placeFits, isFalse);
    // a finger that slides a little as it taps, as a child's does
    Future<void> slideOn(String label) async {
      final c = tester.getCenter(find.text(label));
      final g = await tester.startGesture(c);
      for (var k = 1; k <= 4; k++) {
        await g.moveTo(c + Offset(k * 3.0, k * 1.0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await h.settle(200, 2);
    }

    await slideOn('Undo');
    expect(h.game.town.roads, isEmpty);
    expect(h.flow.ui.placeFits, isTrue);
    await slideOn('✓ Done');
    expect(h.game.town.roads, isEmpty);
    expect(find.text('✓ Done'), findsNothing);
    await h.close();
  });

  testWidgets('two fingers zoom while drawing a road: the first finger '
      'leaves no tile behind', (tester) async {
    final h = TownHarness(tester, 'road-pinch');
    await openRoad(h, tester);
    final t = laneSide(h);
    h.flow.placePointerDown(at(h, t));
    expect(h.game.town.roads, {t});
    // the second finger: a pinch, and the tile goes
    h.flow.placePointerDown(at(h, (t.$1 + 2, t.$2)));
    expect(h.game.town.roads, isEmpty);
    h.flow.placePointerMove(at(h, (t.$1 + 1, t.$2)));
    expect(h.game.town.roads, isEmpty);
    h.flow.placePointerUp();
    h.flow.placePointerMove(at(h, (t.$1 + 1, t.$2)));
    expect(h.game.town.roads, isEmpty);
    h.flow.placePointerUp();
    // after the pinch, one finger draws again
    h.flow.placePointerDown(at(h, t));
    h.flow.placePointerUp();
    expect(h.game.town.roads, {t});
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
