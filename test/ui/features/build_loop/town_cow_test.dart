import 'package:auramath/ui/features/build_loop/game/town_world.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

/// The cows: they graze, lie down for a nap after a while, and a finger
/// wakes them (Vishal, 31 Dec).
void main() {
  testWidgets('a cow naps after a while, and a tap gets it up', (tester) async {
    final h = TownHarness(tester, 'cow');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    final town = h.game.town;
    final k = folk.indexWhere((f) => f.cow);
    expect(town.cowAsleep(k), isFalse);
    // a while in town: it lies down
    town.tick(30);
    await h.settle(100, 2);
    expect(town.cowAsleep(k), isTrue);
    await h.shot('asleep');
    // a finger on it: up it gets, and stays up
    expect(town.pokeCow(town.cowOnScreen(k)), isTrue);
    town.tick(1);
    await h.settle(100, 2);
    expect(town.cowAsleep(k), isFalse);
    await h.shot('awake');
    town.tick(10);
    expect(town.cowAsleep(k), isFalse);
    // nowhere near a cow: nothing
    expect(town.pokeCow(const Offset(-500, -500)), isFalse);
    await h.close();
  });
}
