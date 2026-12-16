import 'dart:async';
import 'dart:ui';

import 'package:flame/game.dart';

import 'build_site.dart';
import 'house_sprite.dart';
import 'town_sprites.dart';
import 'town_world.dart';
import 'tweens.dart';

// The Flame game behind the town screen: one canvas, two scenes — the
// isometric town and the front-on building site — that cross-fade as the
// child goes in to build and comes back out (the demo's stage).
class TownGame extends FlameGame {
  TownGame(this.sprites) {
    town = TownWorld(sprites, tweens);
    site = BuildSite(sprites, tweens);
  }

  final TownSprites sprites;
  final tweens = Tweens();
  late final TownWorld town;
  late final BuildSite site;

  /// Resolves once the kit and the mayor's map house have decoded.
  late final Future<void> kitReady = sprites
      .loadAll([
        for (final k in kitNames) 'i-kit-$k',
        ...HouseSprite(sprites, 'i').keys(8),
      ])
      .then((_) => town.dressKit());

  static const kitNames = [
    'tree-a',
    'tree-b',
    'tree-c',
    'bush-a',
    'bush-b',
    'bush-c',
    'bed-a',
    'bed-b',
    'rocks',
    'barrel',
    'crate',
    'lamp',
  ];

  bool _first = true;

  /// Called every frame, after the scenes have moved on.
  void Function()? onTick;

  @override
  Color backgroundColor() => const Color(0xFFBFE3FF);

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    final s = Size(size.x, size.y);
    town.layout(s);
    site.screen = s;
    if (_first && size.x > 0) {
      _first = false;
      town.focusPlot();
      // the way in: down from high over the valley
      town.glideIn();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    tweens.update(dt);
    town.update(dt);
    onTick?.call();
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    town.render(canvas);
    site.render(canvas);
  }

  /// A pause on the game's clock.
  Future<void> wait(int ms) => tweens.run(ms, (_) {}, (e) => e);
}
