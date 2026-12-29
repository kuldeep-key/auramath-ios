import 'dart:math' as math;

import 'package:auramath/ui/features/build_loop/data/job_items.dart';
import 'package:flutter_test/flutter_test.dart';

const _jobs = ['bakery', 'station', 'lane', 'market', 'queue', 'land'];
const _kinds = {
  'bond',
  'frame',
  'objects',
  'pv',
  'seq',
  'column',
  'bars',
  'word',
  'chain',
  'array',
  'share',
  'queue',
  'towers',
  'planks',
  'compare',
};

void main() {
  test('the demo makes nothing for the post or the home build', () {
    expect(demoJobRound('post', 'A', math.Random(1)), isNull);
    expect(demoJobRound('home', 'A', math.Random(1)), isNull);
  });

  test('every job, band and seed: three sound questions', () {
    for (final job in _jobs) {
      for (final band in ['A', 'B', 'C', 'D']) {
        for (var seed = 0; seed < 200; seed++) {
          final round = demoJobRound(job, band, math.Random(seed))!;
          final where = '$job $band seed $seed';
          expect(round, hasLength(3), reason: where);
          for (final q in round) {
            final w = '$where: ${q.text}';
            // a number is typed; only a name, place or order has cards
            expect(q.choices == null, q.labels == null, reason: w);
            if (q.choices case final cs?) {
              expect(cs.where((c) => c == q.answer), hasLength(1), reason: w);
              expect(cs.toSet(), hasLength(cs.length), reason: w);
              expect(cs.every((c) => c >= 0), isTrue, reason: w);
              expect(cs.length, anyOf(3, 4), reason: w);
            }
            expect(_kinds, contains(q.vis!.k), reason: w);
            expect(q.fmt, isNotEmpty, reason: w);
            // the steps never say the answer: town_steps_no_answer_test
            expect(q.steps, hasLength(1), reason: w);
          }
        }
      }
    }
  });

  test('band A: three cards for each tapped answer, except the line-up '
      'names', () {
    for (final job in _jobs.where((j) => j != 'queue')) {
      for (var seed = 0; seed < 50; seed++) {
        for (final q in demoJobRound(job, 'A', math.Random(seed))!) {
          if (q.choices == null) continue;
          expect(q.choices, hasLength(3), reason: '$job ${q.text}');
        }
      }
    }
  });

  test('bakery B starts with a column sum that carries', () {
    for (var seed = 0; seed < 50; seed++) {
      final q = demoJobRound('bakery', 'B', math.Random(seed))!.first;
      final v = q.vis!;
      expect(q.fmt, 'F16');
      expect(v.k, 'column');
      expect(v.s('op'), '+');
      expect(v.n('a')! % 10 + v.n('b')! % 10, greaterThanOrEqualTo(10));
      expect(q.answer, v.n('a')! + v.n('b')!);
    }
  });

  test('the ten-frame item answers 10 minus what is in', () {
    for (var seed = 0; seed < 50; seed++) {
      final q = demoJobRound('bakery', 'A', math.Random(seed))![1];
      expect(q.fmt, 'F1');
      expect(q.vis!.k, 'frame');
      expect(q.answer, 10 - q.vis!.n('a')!);
    }
  });

  test('the cake placeholder is fixed up, and ordinals keep a label', () {
    final cakes = demoJobRound('bakery', 'A', math.Random(3))![2];
    final groups = cakes.vis!.l('groups')!;
    expect(cakes.fmt, 'F3');
    expect(cakes.answer, (groups[0]! as int) + 2);
    final place = demoJobRound('queue', 'C', math.Random(3))!.first;
    expect(place.labels!(3), '3rd');
    expect(place.steps.single, isNot(contains(place.labels!(place.answer))));
  });

  test('"Pick a number she could have": every number fewer than n is '
      'right on the pad, n and above are not', () {
    for (var seed = 0; seed < 20; seed++) {
      final q = demoJobRound(
        'market',
        'B',
        math.Random(seed),
      )!.firstWhere((q) => q.text.contains('could have'));
      final n = int.parse(RegExp(r'fewer than (\d+)').firstMatch(q.text)![1]!);
      expect(q.labels, isNull, reason: 'typed on the pad');
      for (var v = 0; v < n; v++) {
        expect(q.isRight(v), isTrue, reason: '$v is fewer than $n');
      }
      expect(q.isRight(n), isFalse);
      expect(q.isRight(n + 4), isFalse);
    }
  });
}
