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

    game.town.drawHouse(
      const HouseSpec(walls: 3, roof: 3, chimneyTop: 2, done: true),
      site: false,
    );
    game.town.glowOn = false;
    game.town.setBubble(null);
    await tester.pump(const Duration(milliseconds: 50));
    if (out != null) await saveShot(tester, key, '$out/world_house.png');
  });
}
