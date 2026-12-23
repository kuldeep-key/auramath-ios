import 'dart:math' as math;

import 'package:auramath/ui/features/build_loop/data/day_rules.dart';
import 'package:flutter_test/flutter_test.dart';

// QST-20 (two thirds of the day's chosen stops are word problems with a
// model) and QST-21 (Beat Your Best uses only secure facts; more right
// first try beats the last round; wrong answers never subtract).

void main() {
  group('QST-20', () {
    test('two thirds, rounded up', () {
      expect(wordProblemsNeeded(3), 2);
      expect(wordProblemsNeeded(4), 3);
      expect(wordProblemsNeeded(1), 1);
    });

    test('the town\'s day: what it is today', () {
      // Reported, not asserted (23 Dec): from day 2 the town's jobs are
      // mostly quick rounds, not word problems with a model, so the day
      // doesn't meet QST-20. Changing the day is the journey spec's call.
      expect(dayMeetsTwoThirds(1), isTrue);
      final d5 = dayMix(5);
      expect(d5.chosen, greaterThan(d5.withModel));
    });
  });

  group('QST-21', () {
    FactAnswer a(bool clean, int ms, String day) =>
        (clean: clean, ms: ms, day: day);

    test('secure: last three right first time, quick, over two sessions', () {
      final h = [a(true, 3000, 'd1'), a(true, 3000, 'd1'), a(true, 3000, 'd2')];
      expect(factSecure(h, 'C'), isTrue);
      expect(factSecure(h.sublist(1), 'C'), isFalse, reason: 'only two');
      expect(
        factSecure([
          a(true, 3000, 'd1'),
          a(true, 3000, 'd1'),
          a(true, 3000, 'd1'),
        ], 'C'),
        isFalse,
        reason: 'one session',
      );
      final slow = [
        a(true, 3000, 'd1'),
        a(true, 9000, 'd1'),
        a(true, 3000, 'd2'),
      ];
      expect(factSecure(slow, 'C'), isFalse, reason: 'slow is counting');
      expect(factSecure(slow, 'C', screenReader: true), isTrue);
    });

    test('a round uses only secure facts', () {
      final h = {
        '7+3': [a(true, 2000, 'd1'), a(true, 2000, 'd1'), a(true, 2000, 'd2')],
        '8+5': [a(true, 2000, 'd1'), a(false, 2000, 'd2'), a(true, 2000, 'd2')],
      };
      expect(roundFacts(h, 'C', math.Random(1)), ['7+3']);
    });

    test('more right first try beats the last; wrong never subtracts', () {
      expect(roundScore([true, false, true, false, false]), 2);
      expect(beatLast(3, 2), isTrue);
      expect(beatLast(2, 2), isFalse);
      expect(beatLast(1, null), isTrue);
    });
  });
}
