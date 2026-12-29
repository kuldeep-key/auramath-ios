import 'dart:math' as math;

import 'package:auramath/ui/features/build_loop/data/job_items.dart';
import 'package:auramath/ui/features/build_loop/data/puzzle_items.dart';
import 'package:auramath/ui/features/build_loop/data/town_jobs.dart';
import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:flutter_test/flutter_test.dart';

// Points 7 and 15: the worked steps after a second miss lead to the answer
// but never say it; the child types (or taps) it. Every job and puzzle
// question, every band, many seeds.

const _jobs = ['bakery', 'station', 'lane', 'market', 'queue', 'land'];

/// [s] says [label] on its own (not inside a longer number or word), as
/// written or with a thousands comma.
bool _says(String s, String label) {
  final n = int.tryParse(label);
  final forms = {
    label,
    if (n != null && n >= 1000)
      label.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ','),
  };
  return forms.any(
    (f) => RegExp('(?<![\\w,])${RegExp.escape(f)}(?![\\w]|,\\d)').hasMatch(s),
  );
}

/// One leak per question format, so a failure names every kind at once.
final _leaks = <String, String>{};

void _check(JobQuestion q, String where) {
  // an open question ("Pick a number she could have": any number fewer than
  // n) has no one answer to give away; its own answer is still checked
  final open = q.alsoRight.length > 3;
  final rights = [q.answer, if (!open) ...q.alsoRight];
  for (final a in rights) {
    final label = q.labels?.call(a) ?? '$a';
    // a number the question itself gives ("11", "11th") is fair to repeat
    if (_says(q.text, label) ||
        RegExp(
          '(?<![\\d,])${RegExp.escape(label)}(st|nd|rd|th)\\b',
        ).hasMatch(q.text)) {
      continue;
    }
    for (final s in shownSteps(q.steps, q.answer)) {
      if (_says(s, label)) {
        _leaks.putIfAbsent(
          '${where.split(' ').first} ${q.fmt}',
          () => '$where: "${q.text}" step "$s" says "$label"',
        );
      }
    }
  }
}

void main() {
  test('no worked step of a job or puzzle question says its answer', () {
    for (final band in ['A', 'B', 'C', 'D']) {
      for (var seed = 0; seed < 200; seed++) {
        for (final job in _jobs) {
          for (final q in demoJobRound(job, band, math.Random(seed))!) {
            _check(q, '$job $band seed $seed');
          }
        }
        for (final q in puzzleRound(band, math.Random(seed))) {
          _check(q, 'puzzle $band seed $seed');
          if (q.unchained case final u?) _check(u, 'puzzle $band seed $seed');
        }
      }
    }
    expect(_leaks.values, isEmpty);
  });
}
