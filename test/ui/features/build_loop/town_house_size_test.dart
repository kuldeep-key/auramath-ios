import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

/// The mayor's house counts clay blocks (D-2026-12-24-07): its walls can
/// be 37 blocks. The site draws the house to its own scale, walls four
/// storeys high and the other pieces in proportion, so it never grows into
/// a tower (seen on an Android phone, 29 Dec). The numbers kept and checked
/// stay the child's own.
void main() {
  testWidgets('a house counted in blocks is drawn house-sized', (tester) async {
    final h = TownHarness(tester, 'house-size');
    await h.open(band: 'C');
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
    final site = h.game.site;
    final walls = site.truth.walls;
    expect(walls, greaterThan(6), reason: 'band C counts blocks');
    await h.answer(walls.round());
    await h.settle(600, 4);

    expect(site.built.walls, walls, reason: 'kept as the child built it');
    expect(site.shown.walls, closeTo(4, 0.01));
  });
}
