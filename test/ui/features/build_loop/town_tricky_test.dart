import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:flutter_test/flutter_test.dart';

// The harder question, the "Tricky one" (design docs 3, 4, 6 and 9),
// behind tricky_one: after a building with no miss, a bubble waits over
// it; a tap asks, and one harder question comes a band up.

void main() {
  test('tricky_one is its own flag, off unless the server sends it', () {
    expect(const TownSpec().trickyOne, isFalse);
    expect(TownSpec.fromFlags((f) => f == 'tricky_one').trickyOne, isTrue);
    expect(TownSpec.fromFlags((f) => f == 'scrapbook').trickyOne, isFalse);
  });
}
