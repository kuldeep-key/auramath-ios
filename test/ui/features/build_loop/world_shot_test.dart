import 'dart:async';
import 'dart:io';

import 'package:auramath/ui/features/build_loop/game/house_sprite.dart';
import 'package:auramath/ui/features/build_loop/game/town_game.dart';
import 'package:auramath/ui/features/build_loop/game/town_sprites.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shot_helper.dart';

// Renders the town to a PNG when TOWN_SHOTS is set (a look-check, not an
// assertion); otherwise only checks the world builds and paints.
void main() {
  testWidgets('the town world paints', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late TownGame game;
    await tester.runAsync(() async {
      await loadNunito();
      game = TownGame(await TownSprites.open());
      await game.kitReady;
    });
    game.town.drawHouse(null, site: false);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: GameWidget(game: game),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    game.town.glowOn = true;
    game.town.setBubble('The mayor needs a house!');
    await tester.pump(const Duration(milliseconds: 50));
    final out = Platform.environment['TOWN_SHOTS'];
    if (out != null) await saveShot(tester, key, '$out/world.png');
    expect(game.town.fits(8, 8, 2, 2), isA<bool>());

    game.town.glowOn = false;
    game.town.setBubble(null);
    // the house a stage at a time: the site, the walls, the roof, the
    // chimney, and finished (each change is a cross-fade, so let it end)
    Future<void> stage(String name, HouseSpec? spec, {bool site = true}) async {
      game.town.drawHouse(spec, site: site);
      for (var i = 0; i < 14; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      if (out != null) {
        await saveShot(tester, key, '$out/world_$name.png', pixelRatio: 2);
      }
    }

    await stage('site', null);
    await stage('walls', const HouseSpec(walls: 3));
    await stage('roof', const HouseSpec(walls: 3, roof: 3));
    await stage('chim', const HouseSpec(walls: 3, roof: 3, chimneyTop: 2));
    await stage(
      'house',
      const HouseSpec(walls: 3, roof: 3, chimneyTop: 2, done: true),
      site: false,
    );
    // three builds in the new art, finished, on free land
    await tester.runAsync(
      () => game.sprites.loadAll(['cat-cottage', 'cat-carousel', 'cat-bakery']),
    );
    for (final (art, i, j, w) in [
      ('cottage', 10, 13, 2),
      ('carousel', 7, 9, 2),
      ('bakery', 6, 6, 3),
    ]) {
      final at = game.town.nearestFit(i, j, w, 2);
      expect(at, isNotNull, reason: '$art near $i,$j');
      game.town.addPlaced(art, art, at!.i, at.j, w, 2)
        ..sprite = 'cat-$art'
        ..done = true;
    }
    game.town.fogVisible = false;
    game.town.celebrate(const HouseSpec());
    await tester.pump(const Duration(milliseconds: 50));
    if (out != null) {
      await saveShot(tester, key, '$out/world_builds.png', pixelRatio: 2);
    }
    // not awaited: the zoom runs on the game's clock, which the pumps turn
    unawaited(game.town.zoomBy(0.62));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    if (out != null) {
      await saveShot(tester, key, '$out/world_far.png', pixelRatio: 2);
    }
  });
}
