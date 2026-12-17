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
      // a birthday never makes it easier; an age put right starts afresh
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
      expect(compareWhy(42, 47), contains('7 ones is more than 2 ones'));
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
