import 'package:auramath/data/services/sound_effects.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

/// The town sounds like the lessons: the main buttons blip, a right answer
/// rings, a miss is silent (WRG-01), a finished build is the big win.
void main() {
  testWidgets('the town has its sounds: taps, right, a miss, finished', (
    tester,
  ) async {
    final rec = RecordingSfxPlayer();
    final before = AuraSound.player;
    AuraSound.player = rec;
    addTearDown(() => AuraSound.player = before);

    final h = TownHarness(tester, 'sound');
    await h.open();
    await h.settle(500, 3);
    await h.meet();
    expect(rec.played, contains(Sfx.tap));
    await h.tap('Show me');
    await h.tapPlot();
    await h.tap('Mayor\'s house');
    await h.settle(500, 3);
    await h.tap('Let’s build');
    await h.settle(600, 5);
    await h.tap('A part');
    await h.settle(800, 5);
    expect(rec.played, contains(Sfx.right));

    for (final v in [
      h.game.site.truth.walls,
      h.game.site.truth.roof,
      h.game.site.truth.chimneyTop,
    ]) {
      await h.settle(400, 3);
      await h.answer(v.round());
      await h.settle(500, 3);
      if (find.text('Skip').evaluate().isNotEmpty) await h.tap('Skip');
    }
    await h.settle(800, 10);
    expect(rec.played, contains(Sfx.win));
    await h.close();
  });

  testWidgets('a miss in the town is silent: no sting, no buzzer', (
    tester,
  ) async {
    final rec = RecordingSfxPlayer();
    final before = AuraSound.player;
    AuraSound.player = rec;
    addTearDown(() => AuraSound.player = before);

    final h = TownHarness(tester, 'sound-miss');
    await h.open();
    await h.settle(500, 3);
    await h.meet();
    await h.tap('Show me');
    await h.tapPlot();
    await h.tap('Mayor\'s house');
    await h.settle(500, 3);
    await h.tap('Let’s build');
    await h.settle(600, 5);
    await h.tap('The whole');
    await h.settle(800, 5);
    expect(rec.played, isNot(contains(Sfx.soft)));
    expect(rec.played, isNot(contains(Sfx.boing)));
    expect(rec.played, isNot(contains(Sfx.right)));
    await h.close();
  });
}
