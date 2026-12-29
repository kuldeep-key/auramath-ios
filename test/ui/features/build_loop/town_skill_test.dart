import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:auramath/ui/features/build_loop/data/town_skill.dart';
import 'package:flutter_test/flutter_test.dart';

// How hard the town's next question is, from the child's own answers; and
// the town's content itself: every question, hint and line.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TownContent content;
  setUpAll(() async => content = await TownContent.load());

  PieceDef of(String skill) => content.problems.firstWhere(
    (p) => p.bands.keys.every(
      (b) => skillOf(p.band(b).family ?? p.family) == skill,
    ),
  );

  void play(
    TownSkills s,
    PieceDef d,
    String outcomes, {
    String day = '2026-12-17',
  }) {
    // c: right first time; h: right, with help; f: fixed; t: together
    for (final o in outcomes.split('')) {
      s.record(
        d,
        s.next(d).band,
        outcome:
            const {'c': 'clean', 'h': 'clean', 'f': 'fixed'}[o] ?? 'taught',
        hints: o == 'h' ? 1 : 0,
        day: day,
      );
    }
  }

  group('how hard the next question is', () {
    test('starts where the age says, and one good day does not move it', () {
      final s = TownSkills('B'), d = of('add');
      expect(s.next(d), (band: 'B', gentle: false));
      play(s, d, 'cccccccccc');
      expect(s.next(d).band, 'B');
    });

    test('four of the last five right, over two days: the next band', () {
      final s = TownSkills('B'), d = of('add');
      play(s, d, 'cfc', day: '2026-12-16');
      play(s, d, 'c');
      expect(s.next(d).band, 'B');
      play(s, d, 'c');
      expect(s.next(d), (band: 'C', gentle: true));
      // two clean among the smaller numbers, then the whole band
      play(s, d, 'cc');
      expect(s.next(d), (band: 'C', gentle: false));
    });

    test('right with help is not right alone', () {
      final s = TownSkills('B'), d = of('add');
      play(s, d, 'chc', day: '2026-12-16');
      play(s, d, 'hc');
      expect(s.next(d).band, 'B');
    });

    test('Kindergarten: up to 10 until adding, taking away and comparing '
        'each move up as a band would; then up to 20, still band A, and '
        'kept', () {
      final s = TownSkills('A', top: 'A', tenFirst: true);
      expect(s.upToTen, isTrue);
      for (final k in ['add', 'take']) {
        play(s, of(k), 'ccc', day: '2026-12-16');
        play(s, of(k), 'cc');
      }
      expect(s.upToTen, isTrue, reason: 'comparing is not there yet');
      play(s, of('compare'), 'ccc', day: '2026-12-16');
      play(s, of('compare'), 'cc');
      expect(s.upToTen, isFalse);
      expect(s.next(of('add')).band, 'A');
      expect(
        (TownSkills(
          'A',
          top: 'A',
          tenFirst: true,
        )..restore(s.toJson())).upToTen,
        isFalse,
      );
      expect(TownSkills('A', top: 'A').upToTen, isFalse, reason: '1st grade');
    });

    test('each kind moves by itself', () {
      final s = TownSkills('B');
      play(s, of('add'), 'ccc', day: '2026-12-16');
      play(s, of('add'), 'cc');
      expect(s.next(of('add')).band, 'C');
      expect(s.next(of('compare')).band, 'B');
    });

    test('worked through together twice in a day: one easier, then back', () {
      final s = TownSkills('C'), d = of('add');
      play(s, d, 't', day: '2026-12-16');
      play(s, d, 't');
      expect(s.next(d).band, 'C', reason: 'a day apart is not a bad day');
      play(s, d, 't');
      expect(s.next(d).band, 'B');
      play(s, d, 'c');
      expect(s.next(d).band, 'C');
    });

    test('nothing is below A or above D', () {
      final a = TownSkills('A'), z = TownSkills('D'), d = of('add');
      play(a, d, 'tttt');
      expect(a.next(d).band, 'A');
      play(z, d, 'ccccc', day: '2026-12-16');
      play(z, d, 'ccccc');
      expect(z.next(d).band, 'D');
    });

    test('is kept and put back as it was', () {
      final s = TownSkills('B'), d = of('add');
      play(s, d, 'ccc', day: '2026-12-16');
      play(s, d, 'cct');
      final kept = jsonDecode(jsonEncode(s.toJson()));
      final back = TownSkills('B')..restore(kept);
      expect(back.toJson(), s.toJson());
      expect(back.next(d), s.next(d));
      expect(TownSkills.startOf(kept), 'B');
      // a birthday never makes it easier; a grade or age put right starts
      // from the new start
      expect((TownSkills('D')..restore(kept)).next(d).band, 'D');
      expect((TownSkills('A')..restore(kept)).next(d).band, 'A');
      // nonsense opens as new
      expect((TownSkills('B')..restore('?')).next(d).band, 'B');
      expect(
        (TownSkills('B')..restore([
              {'id': 3},
              4,
            ]))
            .next(d)
            .band,
        'B',
      );
    });

    test('gentle takes the smaller half of the numbers', () {
      final d = of('add');
      int size(Problem p) => [...p.slots.values, p.answer].reduce(math.max);
      int most(bool gentle) => [
        for (var n = 0; n < 200; n++)
          size(makeProblem(d, 'D', gentle: gentle, rnd: math.Random(n))),
      ].reduce(math.max);
      expect(most(true), lessThan(most(false)));
    });
  });

  test('the lands open one after another', () {
    expect(content.openLands({}), {'R0'});
    expect(content.openLands({'B01', 'B02'}), {'R0'});
    expect(content.openLands({'B01', 'B02', 'B03'}), {'R0', 'R1'});
    expect(content.openLands({'B04', 'B05'}), {'R0'});
    expect(content.openLands({for (var n = 1; n <= 8; n++) 'B0$n'}), {
      'R0',
      'R1',
      'R2',
      'R3',
    });
  });

  group('every question in the town', () {
    final praise = RegExp(
      r'well done|good job|great job|amazing|awesome|\bwrong\b|\bincorrect\b|'
      r'\bfail',
      caseSensitive: false,
    );

    test('its words, hints and steps use the unit its words do', () {
      for (final d in content.problems) {
        for (final b in d.bands.keys) {
          final e = makeProblem(d, b, rnd: math.Random(1));
          final m = modelFor(e);
          final said = [e.text, m.frame.$2, ...m.hints, ...m.steps].join(' ');
          final units = {
            for (final u in RegExp(r'\d (cm|m)\b').allMatches(said)) u[1],
          };
          expect(units.length, lessThan(2), reason: '${d.id} $b: $said');
          expect(m.choices(null), contains(e.answer), reason: '${d.id} $b');
          expect(praise.hasMatch(said), isFalse, reason: '${d.id} $b: $said');
        }
      }
    });

    test('a site check can be answered, and its hint is true of it', () {
      for (final c in content.siteChecks) {
        for (final e in [c.firstPlay, ...c.sets]) {
          final at = '${c.id} ${e.givens}';
          expect(praise.hasMatch(e.text), isFalse, reason: at);
          if (c.format != 'F13') continue;
          final carts = e.options ?? e.givens;
          final order = e.inOrder;
          if (order != null) {
            expect({...carts}, {...order}, reason: at);
            expect(order, [...order]..sort(), reason: at);
            continue;
          }
          expect(carts, hasLength(2), reason: at);
          expect(e.answer, carts.reduce(math.max), reason: at);
        }
      }
    });

    test('what to look at is the first place two numbers differ', () {
      expect(compareHint(3, 8), contains('Count up'));
      expect(compareHint(42, 47), contains('ones'));
      expect(compareHint(42, 74), contains('more tens'));
      expect(compareHint(529, 575), contains('hundreds are the same'));
      expect(compareHint(529, 575), contains('Look at the tens'));
      expect(compareHint(529, 875), contains('more hundreds'));
      expect(compareHint(521, 529), contains('Look at the ones'));
      expect(compareWhy(42, 47), contains('7 ones are more than 2 ones'));
    });

    test('every size could be real, and each band asks more', () {
      for (final p in [
        ...content.problems,
        for (final c in content.crops) ...c.problems,
      ]) {
        final real = p.realSize!;
        num? before;
        for (final band in ['A', 'B', 'C', 'D']) {
          final b = p.bands[band]!;
          final sizes = <num>[];
          for (final t in b.sets) {
            final e = Problem(p, band, t);
            final biggest = [...t.values, e.answer].reduce(math.max);
            // only a size in metres has to be real; blocks and nails count
            if (e.unit == 'm') {
              expect(
                biggest,
                lessThanOrEqualTo(real[1]),
                reason: '${p.id} $band $t',
              );
              expect(
                biggest,
                greaterThanOrEqualTo(real[0] - 1),
                reason: '${p.id} $band $t',
              );
            }
            sizes.add([...t.values, e.answer].reduce(math.max));
          }
          sizes.sort();
          final mid = sizes[sizes.length ~/ 2];
          // D carries where C does not. 1st grade's blocks and 2nd grade's
          // metres are not one size: a small thing stays small in metres
          // (doc 3, "Units")
          if (before != null && band != 'D' && band != 'B') {
            expect(mid, greaterThan(before), reason: '${p.id} $band');
          }
          before = mid;
        }
      }
    });

    test('the lines say the whole once, and is or are as they should', () {
      for (final p in content.problems.where((p) => p.build != 'B01')) {
        for (final band in p.bands.keys) {
          final m = modelFor(makeProblem(p, band, firstPlay: true));
          for (final line in [...m.hints, ...m.steps, m.frame.$1]) {
            expect(line, isNot(contains('whole whole')), reason: p.id);
            expect(
              line,
              isNot(matches(RegExp(r'whole (both|all) '))),
              reason: p.id,
            );
            expect(
              line,
              isNot(matches(RegExp(r'(?<!with )\b\w+s is part'))),
              reason: p.id,
            );
            expect(
              line,
              isNot(
                matches(RegExp(r'[Cc]ount (on|back) (1[1-9]|[2-9]\d|\d{3})\b')),
              ),
              reason: '${p.id}: $line',
            );
            if (p.upright) {
              expect(line, isNot(contains('longer')), reason: '${p.id}: $line');
            }
          }
        }
      }
    });

    test('the cards put the answer anywhere, not never the biggest', () {
      final at = <String, int>{};
      for (final p in content.problems.where((p) => p.build != 'B01')) {
        for (final band in p.bands.keys) {
          for (final t in p.bands[band]!.sets) {
            final e = Problem(p, band, t);
            final cards = modelFor(e).choices(null);
            expect(cards, hasLength(4));
            expect(cards, contains(e.answer));
            final k = e.answer == cards.first
                ? 'smallest'
                : e.answer == cards.last
                ? 'biggest'
                : 'between';
            at[k] = (at[k] ?? 0) + 1;
          }
        }
      }
      final n = at.values.reduce((a, b) => a + b);
      expect(at['biggest']! / n, greaterThan(0.15));
      expect(at['smallest']! / n, greaterThan(0.15));
    });

    test('pegs: the empty ones, and the row said in order', () {
      final two = content.siteChecks
          .firstWhere((c) => c.id == 'B08-S-D')
          .firstPlay;
      expect(two.pegs, [718, 708, null, 688, null]);
      expect(two.pegAnswers, [698, 678]);
      expect(
        two.pegDoneLine,
        '718, 708, 698, 688, 678. Each peg goes down by 10. The pegs are in!',
      );
      final one = content.siteChecks
          .firstWhere((c) => c.id == 'B05-S-A')
          .firstPlay;
      expect(one.pegs.last, isNull);
      expect(
        one.pegDoneLine,
        endsWith('Each peg goes up by 2. The peg is in!'),
      );
    });

    test('planks: what is in the cart is what the question says', () {
      for (final c in content.siteChecks.where((c) => c.format == 'F11')) {
        for (final e in [c.firstPlay, ...c.sets]) {
          final p = e.planks;
          // a question about a number has that number in the cart
          final said = RegExp(
            r'\d+',
          ).allMatches(e.text).map((m) => int.parse(m[0]!));
          if (e.givens.length == 1) {
            expect(e.planksTotal, e.givens.first, reason: c.id);
          } else {
            expect(
              said,
              containsAll(e.givens.where((g) => g > 0)),
              reason: c.id,
            );
          }
          expect(
            p.tens,
            lessThan(10),
            reason: '${c.id}: a ten is a bundle, ten bundles a box',
          );
        }
      }
      expect(placeCount(1, 'tens'), '1 ten');
      expect(compareWhy(17, 23), contains('2 tens are more than 1 ten'));
    });

    test('the town says nothing the voice rules ban', () {
      final quoted = RegExp(r"'((?:[^'\\\n]|\\.)*)'");
      for (final f
          in Directory('lib/ui/features/build_loop')
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart'))) {
        for (final line in f.readAsLinesSync()) {
          if (line.trimLeft().startsWith('//')) continue;
          for (final m in quoted.allMatches(line)) {
            expect(praise.hasMatch(m[1]!), isFalse, reason: '${f.path}: $line');
          }
        }
      }
    });
  });
}
