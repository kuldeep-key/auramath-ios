import 'package:auramath/ui/features/lesson/view_models/method_check.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// QST-12 (§6.7.2, BT23): the "Which sum did you do?" card logic. The
/// forms that fit come from the engine (sentenceRight), so "every sum the
/// model supports counts" is its rule; this tests the cards, rendering,
/// band count and outcome mapping.
void main() {
  final pack = samplePack();
  final lemon = pack.problems['lemon']!; // 186 taller, difference 107

  test('a fitting sum: "107 + □ = 186" counts as right (solved alone)', () {
    expect(cardFits(pack, lemon, 'D+box=A'), isTrue);
    expect(sentenceText(lemon, 'D+box=A'), '107 + □ = 186');
    expect(
      outcomeFor(fits: cardFits(pack, lemon, 'D+box=A')),
      MethodOutcome.solvedAlone,
    );
    expect(outcomeName(MethodOutcome.solvedAlone), 'solved_alone');
  });

  test('a sum that does not fit the first step: answered without the method', () {
    // a shorter-relation form on a taller problem does not fit
    expect(cardFits(pack, lemon, 'A+D=box'), isFalse);
    expect(
      outcomeFor(fits: cardFits(pack, lemon, 'A+D=box')),
      MethodOutcome.withoutMethod,
    );
    expect(outcomeName(MethodOutcome.withoutMethod), 'without_method');
  });

  test('bands A–B show two cards, C–D three', () {
    expect(cardCountForAge(6), 2); // band A
    expect(cardCountForAge(7), 2); // band B
    expect(cardCountForAge(8), 3); // band C
    expect(cardCountForAge(10), 3); // band D
    expect(cardCountForAge(null), 2);
  });

  test('the cards: the band count, with a non-fitting distractor present', () {
    final bandB = sumCards(pack, lemon, age: 7);
    expect(bandB, hasLength(2));
    expect(bandB.where((c) => !c.fits), isNotEmpty,
        reason: 'always a "doesn\'t fit" card to pick');
    expect(bandB.where((c) => c.fits), isNotEmpty);

    final bandC = sumCards(pack, lemon, age: 8);
    expect(bandC, hasLength(3));
    // every card renders with the problem's numbers and matches the engine
    for (final c in bandC) {
      expect(c.fits, cardFits(pack, lemon, c.form));
      expect(c.text, sentenceText(lemon, c.form));
    }
  });
}
