import 'dart:math' as math;

import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:auramath/ui/features/build_loop/data/town_skill.dart';
import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:flutter_test/flutter_test.dart';

// Question spec v0.6 in the town (each part behind its own flag).

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TownContent content;
  setUpAll(() async => content = await TownContent.load());

  test('no flag: nothing of the spec is on', () {
    const s = TownSpec();
    expect(
      [s.answerCards, s.blockBars, s.methodCheck, s.therefore],
      [false, false, false, false],
    );
    final on = TownSpec.fromFlags((f) => f == 'answer_cards');
    expect(on.answerCards, isTrue);
    expect(on.blockBars, isFalse);
  });

  group('QST-11: the answer cards', () {
    test('3 cards in band A and 4 in band B, the wrong ones mistakes', () {
      final r = math.Random(1);
      final a = mistakeCards(40, [70, 30, 10], 'A', r)!;
      expect(a, hasLength(3));
      expect(a.toSet(), {40, 70, 30});
      final b = mistakeCards(40, [70, 30, 10], 'B', r)!;
      expect(b.toSet(), {40, 70, 30, 10});
    });

    test('never the answer twice, a repeat or a number below 1', () {
      final c = mistakeCards(
        12,
        [12, 0, -3, 20, 20, 7, 5],
        'B',
        math.Random(2),
      )!;
      expect(c.toSet(), {12, 20, 7, 5});
      expect(c, hasLength(4));
    });

    test('too few mistakes: no spec cards (the town keeps its own)', () {
      expect(mistakeCards(12, [20], 'A', math.Random(3)), isNull);
      expect(mistakeCards(12, [20, 7], 'B', math.Random(3)), isNull);
    });

    test('random order: the answer is not always in one place', () {
      final places = <int>{};
      for (var seed = 0; seed < 40; seed++) {
        places.add(
          mistakeCards(40, [70, 30, 10], 'B', math.Random(seed))!.indexOf(40),
        );
      }
      expect(places, {0, 1, 2, 3});
    });

    test('every band A–B question in the town: the cards come from its '
        'own mistakes', () {
      var served = 0, short = 0;
      for (final def in content.problems) {
        for (final band in ['A', 'B']) {
          if (!def.bands.containsKey(band)) continue;
          for (final set in def.band(band).sets) {
            final e = Problem(def, band, set);
            final m = modelFor(e);
            final cards = mistakeCards(
              e.answer,
              m.mistakes,
              band,
              math.Random(0),
            );
            if (cards == null) {
              short++;
              continue;
            }
            served++;
            expect(cards, contains(e.answer));
            expect(cards, hasLength(cardCount(band)));
            for (final c in cards) {
              if (c != e.answer) expect(m.mistakes, contains(c));
            }
          }
        }
      }
      expect(served, greaterThan(0));
      // the spec doesn't serve a problem with too few mistakes; the town
      // falls back to its own cards for these
      printOnFailure('short of mistakes: $short');
    });

    test('the pad takes one more digit than the biggest answer', () {
      expect(padDigitsFor(9), 2);
      expect(padDigitsFor(48), 3);
      expect(padDigitsFor(950), 4);
      expect(padKeyMin, greaterThanOrEqualTo(90));
    });
  });

  group('QST-11: moving up in bands A–B', () {
    PieceDef of(String skill) => content.problems.firstWhere(
      (p) => p.bands.keys.every(
        (b) => skillOf(p.band(b).family ?? p.family) == skill,
      ),
    );

    void play(TownSkills s, PieceDef d, String outcomes, String day) {
      for (final o in outcomes.split('')) {
        s.record(
          d,
          s.next(d).band,
          outcome: o == 'c' ? 'clean' : 'fixed',
          hints: 0,
          day: day,
        );
      }
    }

    test('four of five right first time moves up without the flag, not '
        'with it', () {
      final d = of('add');
      for (final flag in [false, true]) {
        final s = TownSkills('B', fiveInARow: flag);
        play(s, d, 'cfc', '2026-12-16');
        play(s, d, 'cc', '2026-12-17');
        expect(s.next(d).band, flag ? 'B' : 'C', reason: 'flag $flag');
      }
    });

    test('with the flag, five right first tries in a row move up', () {
      final d = of('add');
      final s = TownSkills('B', fiveInARow: true);
      play(s, d, 'ccc', '2026-12-16');
      play(s, d, 'cc', '2026-12-17');
      expect(s.next(d).band, 'C');
    });

    test('bands C–D keep four of five', () {
      final d = of('add');
      final s = TownSkills('C', fiveInARow: true);
      play(s, d, 'cfc', '2026-12-16');
      play(s, d, 'cc', '2026-12-17');
      expect(s.next(d).band, 'D');
    });
  });

  group('QST-27: the numbers always change', () {
    test('the flag', () {
      expect(TownSpec.fromFlags((f) => f == 'variety_rules').variety, isTrue);
      expect(const TownSpec().variety, isFalse);
    });

    test('a piece served again with its last numbers avoided never gets '
        'them, wherever it has another set', () {
      var pieces = 0;
      for (final def in content.problems) {
        for (final band in def.bands.keys) {
          final sets = def.band(band).sets;
          if (sets.length < 2) continue;
          pieces++;
          for (var seed = 0; seed < 5; seed++) {
            final r = math.Random(seed);
            final first = makeProblem(def, band, rnd: r);
            final next = makeProblem(def, band, avoid: first.slots, rnd: r);
            expect(next.slots, isNot(equals(first.slots)), reason: def.id);
          }
        }
      }
      expect(pieces, greaterThan(0));
    });
  });
  group('QST-05: twins', () {
    test('a twin is the same piece with new numbers, the bigger number '
        'moved where the piece allows', () {
      var twisted = 0, twins = 0;
      for (final def in content.problems) {
        for (final band in def.bands.keys) {
          for (final set in def.band(band).sets) {
            final u = Problem(def, band, set);
            final t = twinOf(u, band, math.Random(1));
            if (t == null) continue;
            twins++;
            expect(t.def.id, u.def.id);
            expect(t.slots, isNot(equals(u.slots)));
            expect(t.slots.values, isNot(contains(t.answer)));
            final a = u.slots['a'], b = u.slots['b'];
            final ta = t.slots['a'], tb = t.slots['b'];
            if (a != null && b != null && ta != null && tb != null) {
              if ((a > b) != (ta > tb)) twisted++;
            }
          }
        }
      }
      expect(twins, greaterThan(0));
      expect(twisted, greaterThan(0));
    });
  });
}
