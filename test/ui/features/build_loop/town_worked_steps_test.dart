import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:auramath/ui/features/build_loop/data/worked_steps.dart';
import 'package:auramath/ui/features/build_loop/ui/count_board.dart';
import 'package:flutter_test/flutter_test.dart';

// The worked steps' rules, against every example row in doc 3 ("Splitting
// a sum in Grades 1 and 2", "When a step is missed twice", "Splitting a
// sum in Grades 3 and 4") and doc 9's "Counting aloud".

List<String> small(int a, int b, {bool plus = true, bool gap = false}) => [
  for (final s in smallSteps(Sum(a, b, plus: plus), gap: gap)) s.text,
];

List<String> place(int a, int b, {bool plus = true}) => [
  for (final s in placeSteps(Sum(a, b, plus: plus))) s.text,
];

const g = CountState.given,
    t = CountState.toTap,
    e = CountState.empty,
    lit = CountState.lit,
    gone = CountState.gone;

/// The blocks of [a] op [b]'s step that starts [text].
CountTask blocksOf(int a, int b, String text, {bool plus = true}) => smallSteps(
  Sum(a, b, plus: plus),
).firstWhere((s) => s.text.startsWith(text)).count!;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('every question in the town', () {
    late TownContent content;
    setUpAll(() async => content = await TownContent.load());
    final banned = RegExp(
      r'well done|good job|great job|amazing|awesome|\bwrong\b|'
      r'\bincorrect\b|\bfail|try again',
      caseSensitive: false,
    );

    test('the first house, as doc 1 has it: the stones and the wood, start '
        'at the bigger one, the step typed, the answer sentence', () {
      final d = content.problems.firstWhere((p) => p.id == 'B01-P1');
      // 1st grade counts blocks, not metres (D-2026-12-24-07), and never
      // 1 block: doc 1's 3 m + 1 m is 3 + 2 blocks
      final e = Problem(d, 'A', const {'a': 3, 'b': 2});
      final f = houseFrame(e);
      expect(
        [for (final s in workedSteps(e, '${f.$1} 5 ${f.$2}')) s.text],
        [
          'The stone part is 3 blocks. The wood part is 2 blocks.',
          'Start at the bigger one, 3.',
          'What number comes just after 3?',
          'What number comes just after 4?',
          'The wall is 5 blocks tall.',
        ],
      );
    });

    test('its steps use no banned word, show no number before it is typed, '
        'and reach the answer; in Grades 1 and 2 every typed step has '
        'blocks that fit', () {
      final lines = <String>{};
      for (final d in content.problems) {
        for (final b in d.bands.keys) {
          for (final slots in d.band(b).sets) {
            final e = Problem(d, b, slots);
            if (slots.values.contains(e.answer)) continue; // never served
            final steps = workedSteps(e, modelFor(e).steps.last);
            final at = '${d.id} $b $slots';
            final typed = steps.where((s) => s.answer != null).toList();
            expect(typed, isNotEmpty, reason: at);
            expect(typed.last.answer, e.answer, reason: at);
            for (final s in steps.take(steps.length - 1)) {
              lines.add(s.text);
              expect(
                banned.hasMatch(s.text),
                isFalse,
                reason: '$at: ${s.text}',
              );
              final v = s.answer;
              if (v == null) {
                // an opening line never holds the answer
                expect(
                  RegExp(
                    '(?<![\\d,])${withCommas(e.answer)}(?![\\d,])',
                  ).hasMatch(s.text),
                  isFalse,
                  reason: '$at: ${s.text}',
                );
                continue;
              }
              // a typed step asks, and its number shows once typed
              expect(s.text, endsWith('?'), reason: at);
              expect(s.done, isNot(s.text), reason: at);
              if (b == 'A' || b == 'B') {
                final p = s.count!.start;
                expect(
                  p.tens.length + (p.ones.length / 10).ceil(),
                  lessThanOrEqualTo(10),
                  reason: '$at: ${s.text}',
                );
              }
            }
          }
        }
      }
      for (final l in const [
        'Nearly. Try that step again.',
        'Let’s make it smaller.',
        'Let’s count the blocks. Tap the green ones.',
        'You found it! Now try the step again.',
      ]) {
        expect(banned.hasMatch(l), isFalse, reason: l);
      }
      expect(lines, isNotEmpty);
    });
  });

  group('Grades 1 and 2: adding, the bigger number first', () {
    test('every example row', () {
      expect(small(24, 13), [
        'Add the tens first. 24 + 10 = ?',
        'Now the ones. 34 + 3 = ?',
      ]);
      expect(small(17, 10), [
        '17 has 1 ten. Add 1 more ten. How many tens now?',
        '2 tens and 7 ones make what number?',
      ]);
      expect(small(62, 9), [
        'Make a ten first. How many more from 62 to 70?',
        '9 is 8 and how many more?',
        '70 + 1 = ?',
      ]);
      expect(small(3, 2), [
        'What number comes just after 3?',
        'What number comes just after 4?',
      ]);
      expect(small(62, 8), [
        'Add the ones first. 2 + 8 = ?',
        'Now put the tens back. 60 + 10 = ?',
      ]);
      expect(small(60, 7), [
        'How many tens are in 60?',
        '6 tens and 7 ones make what number?',
      ]);
      expect(small(5, 4), [
        'Start at 5. Count on 2. Where are you?',
        'Count on 2 more from 7. Where are you now?',
      ]);
    });

    test('the bigger number goes first, and no step is the sum itself', () {
      expect(small(13, 24), small(24, 13));
      expect(small(1, 3), ['What number comes just after 3?']);
      for (var a = 1; a <= 60; a++) {
        for (var b = 1; b <= 40; b++) {
          final steps = smallSteps(Sum(a, b, plus: true));
          expect(steps, isNotEmpty, reason: '$a + $b');
          for (final s in steps) {
            expect(s.text, isNot(contains('$a + $b =')), reason: '$a + $b');
            expect(s.text, isNot(contains('$b + $a =')), reason: '$a + $b');
          }
          // the steps reach the answer
          expect(steps.last.answer, a + b, reason: '$a + $b');
        }
      }
    });
  });

  group('Grades 1 and 2: taking away', () {
    test('every example row', () {
      expect(small(13, 11, plus: false), [
        'What number comes just after 11?',
        'What number comes just after 12?',
        'You went from 11 to 13. How many steps was that?',
      ]);
      expect(small(45, 18, plus: false), [
        'Take away the tens first. 45 − 10 = ?',
        'Now the ones. 35 − 8 = ?',
      ]);
      expect(small(14, 10, plus: false), ['14 is 1 ten and how many ones?']);
      expect(small(36, 20, plus: false), [
        '36 has 3 tens. Take away 2 tens. How many tens are left?',
        '1 ten and 6 ones make what number?',
      ]);
      expect(small(12, 5, plus: false), [
        'Go back to the ten first. 12 − 2 = ?',
        '5 is 2 and how many more?',
        '10 − 3 = ?',
      ]);
      expect(small(9, 2, plus: false), [
        'What number comes just before 9?',
        'What number comes just before 8?',
      ]);
      expect(small(60, 7, plus: false), [
        'Open one ten. 10 − 7 = ?',
        'Put the other tens back. 50 + 3 = ?',
      ]);
      expect(small(18, 5, plus: false), [
        'Take away the ones first. 8 − 5 = ?',
        'Now put the tens back. 10 + 3 = ?',
      ]);
      expect(small(9, 4, plus: false), [
        'Start at 9. Count back 2. Where are you?',
        'Count back 2 more from 7. Where are you now?',
      ]);
    });

    test('"3 or fewer are left" needs a second number above 3, except in '
        'a gap question', () {
      expect(small(5, 3, plus: false), [
        'What number comes just before 5?',
        'What number comes just before 4?',
        'What number comes just before 3?',
      ]);
      expect(small(5, 3, plus: false, gap: true), [
        'What number comes just after 3?',
        'What number comes just after 4?',
        'You went from 3 to 5. How many steps was that?',
      ]);
    });

    test('a sum that is 0 has no smaller steps', () {
      expect(smallSteps(const Sum(4, 4, plus: false)), isEmpty);
    });

    test('every take-away reaches its answer', () {
      for (var a = 2; a <= 99; a++) {
        for (var b = 1; b < a; b++) {
          final steps = smallSteps(Sum(a, b, plus: false));
          expect(steps.last.answer, a - b, reason: '$a − $b');
        }
      }
    });
  });

  group('tap and count: the blocks for each kind of step', () {
    List<CountState> ones(CountTask c) => c.start.ones;
    List<CountState> tens(CountTask c) => c.start.tens;

    test('just after 3: 3 blocks and 1 empty place; the empty place', () {
      final c = blocksOf(3, 2, 'What number comes just after 3');
      expect(ones(c), [g, g, g, e]);
      expect(c.after(1).ones, [g, g, g, lit]);
    });

    test('just before 9: 9 blocks; the last goes away', () {
      final c = blocksOf(9, 2, 'What number comes just before 9', plus: false);
      expect(ones(c), [...List.filled(8, g), t]);
      expect(c.after(1).ones.last, gone);
    });

    test('from 62 to 70: 6 full rows, 2 blocks and 8 empty places', () {
      final c = blocksOf(62, 9, 'Make a ten first');
      expect(tens(c), List.filled(6, g));
      expect(ones(c), [g, g, ...List.filled(8, e)]);
      expect(c.taps, hasLength(8));
    });

    test('9 is 8 and how many more: 9 blocks, 8 coloured', () {
      final c = blocksOf(62, 9, '9 is 8');
      expect(ones(c), [...List.filled(8, g), t]);
    });

    test('from 11 to 13: 13 blocks, 11 coloured; the other 2', () {
      final c = blocksOf(13, 11, 'You went from 11', plus: false);
      expect(ones(c), [...List.filled(11, g), t, t]);
      expect(c.taps, hasLength(2));
    });

    test('start at 5, count on 2: 5 blocks and 2 empty places', () {
      final c = blocksOf(5, 4, 'Start at 5');
      expect(ones(c), [g, g, g, g, g, e, e]);
    });

    test('start at 9, count back 2: the last 2 go away, last first', () {
      final c = blocksOf(9, 4, 'Start at 9', plus: false);
      expect(ones(c), [...List.filled(7, g), t, t]);
      expect([for (final p in c.taps) p.at], [8, 7]);
      expect(c.after(2).ones.sublist(7), [gone, gone]);
    });

    test('how many tens: one full row for each ten in the answer', () {
      expect(tens(blocksOf(60, 7, 'How many tens')), List.filled(6, t));
      expect(tens(blocksOf(36, 20, '36 has', plus: false)), [t]);
      // "how many tens now": the rows there and the ones added
      expect(tens(blocksOf(17, 10, '17 has')), [t, e]);
    });

    test('6 tens and 7 ones: each row, then each block', () {
      final c = blocksOf(60, 7, '6 tens');
      expect(tens(c), List.filled(6, t));
      expect(ones(c), List.filled(7, t));
      expect(
        [for (final p in c.taps) p.ten],
        [...List.filled(6, true), ...List.filled(7, false)],
      );
    });

    test('14 is 1 ten and how many ones: 1 full row and 4 blocks', () {
      final c = blocksOf(14, 10, '14 is', plus: false);
      expect(tens(c), [g]);
      expect(ones(c), [t, t, t, t]);
    });

    test('a sum: 34 + 3 is 34 blocks and 3 empty places; for −, the last '
        'blocks go away', () {
      final plus = sumBlocks(const Sum(34, 3, plus: true));
      expect(plus.start.tens, [g, g, g]);
      expect(plus.start.ones, [g, g, g, g, e, e, e]);
      final minus = sumBlocks(const Sum(34, 3, plus: false));
      expect(minus.start.ones, [g, t, t, t]);
      expect([for (final p in minus.taps) p.to], [gone, gone, gone]);
    });

    test('every step of every sum up to 100 fits in 10 rows', () {
      for (var a = 1; a <= 99; a++) {
        for (var b = 1; b <= 99 - a; b++) {
          for (final plus in [true, false]) {
            if (!plus && b >= a) continue;
            for (final s in smallSteps(Sum(a, b, plus: plus))) {
              final p = s.count!.start;
              expect(
                p.tens.length + (p.ones.length / 10).ceil(),
                lessThanOrEqualTo(10),
                reason: s.text,
              );
              expect(s.count!.taps, isNotEmpty, reason: s.text);
            }
          }
        }
      }
    });
  });

  group('Grades 3 and 4: a place at a time', () {
    // Julia's feedback (29 Dec): no counting on or back with big numbers
    test('a second number of 10 or less goes through the next ten', () {
      expect(place(264, 8), [
        'Make the next ten first. 264 + 6 = ?',
        'Now add the rest. 270 + 2 = ?',
      ]);
      expect(place(264, 8, plus: false), [
        'Go back to the ten first. 264 − 4 = ?',
        'Now take away the rest. 260 − 4 = ?',
      ]);
      // no ten to pass: the ones in one step
      expect(place(264, 5), ['Add the ones. 264 + 5 = ?']);
      expect(place(264, 3, plus: false), ['Take away the ones. 264 − 3 = ?']);
      expect(place(260, 4), ['Add the ones. 260 + 4 = ?']);
      expect(place(1234, 10), ['Add one ten. 1,234 + 10 = ?']);
      expect(place(1234, 10, plus: false), [
        'Take away one ten. 1,234 − 10 = ?',
      ]);
      for (final s in [...place(2465, 9), ...place(2465, 9, plus: false)]) {
        expect(s, isNot(contains('Count')));
      }
    });

    test('the steps end on the answer', () {
      for (final (a, b) in [(264, 8), (1999, 7), (2465, 9), (300, 6)]) {
        for (final plus in [true, false]) {
          final steps = placeSteps(Sum(a, b, plus: plus));
          expect(steps.last.answer, plus ? a + b : a - b, reason: '$a $b');
        }
      }
    });

    test('thousands, hundreds, tens, ones; a place that is 0 is skipped', () {
      expect(place(264, 187), ['264 + 100 = ?', '364 + 80 = ?', '444 + 7 = ?']);
      expect(place(348, 275), ['348 + 200 = ?', '548 + 70 = ?', '618 + 5 = ?']);
      expect(place(2465, 1878), [
        '2,465 + 1,000 = ?',
        '3,465 + 800 = ?',
        '4,265 + 70 = ?',
        '4,335 + 8 = ?',
      ]);
      expect(place(264, 107), ['264 + 100 = ?', '364 + 7 = ?']);
      // adding: the smaller one is the second
      expect(place(187, 264), place(264, 187));
    });

    test('taking away says "Start at …" first', () {
      expect(place(456, 123, plus: false), [
        'Start at 456.',
        '456 − 100 = ?',
        '356 − 20 = ?',
        '336 − 3 = ?',
      ]);
    });

    test('the number typed has no comma; the step shows one', () {
      final s = placeSteps(const Sum(2465, 1878, plus: true)).first;
      expect(s.answer, 3465);
      expect(s.done, '2,465 + 1,000 = 3,465');
    });
  });

  group('counting aloud', () {
    test('4 things: 1, 2, 3, and…?', () {
      final c = blocksOf(5, 4, 'Start at 5');
      expect(countWords(sumBlocks(const Sum(30, 4, plus: true)), 34), [
        '1',
        '2',
        '3',
        'and…?',
      ]);
      expect(countWords(c, 7), ['1', 'and…?']);
    });

    test('rows first, then from 1 again for the blocks', () {
      expect(countWords(blocksOf(60, 7, '6 tens'), 67), [
        '1', '2', '3', '4', '5', 'and…?', //
        '1', '2', '3', '4', '5', '6', 'and…?',
      ]);
    });

    test('10 − 7: the count would pass the answer, so no numbers', () {
      final c = sumBlocks(const Sum(10, 7, plus: false));
      expect(c.taps, hasLength(7));
      expect(countWords(c, 3), List.filled(7, ''));
    });

    test('a single thing to tap says nothing', () {
      expect(countWords(blocksOf(3, 2, 'What number comes just after 3'), 4), [
        '',
      ]);
    });
  });
}
