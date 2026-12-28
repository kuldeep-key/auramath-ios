import 'dart:math' as math;

import 'job_vis.dart';

// Today's jobs from the chief of staff (the v5 demo's day plan). Jobs
// open by the town's day: day 1 has two, and the list grows. A job round
// is three questions for the child's band (A..D, the demo's grades 1..4).
// Every answer is a whole number, so the round uses the number pad.

class TownJob {
  const TownJob({
    required this.id,
    required this.icon,
    required this.title,
    required this.place,
    required this.fromDay,
    required this.who,
    required this.whoPic,
    this.questions = 3,
    this.build = false,
    this.pays = true,
  });

  final String id, icon, title, place, who, whoPic;

  /// The town day it opens on (1 is the first day).
  final int fromDay;

  /// How many questions in its round.
  final int questions;

  /// Done by finishing a build (a home for a new family), not a round.
  final bool build;

  /// Whether finishing it earns coins (making a build bigger, clearing
  /// trees or buying land do not: the end card must not say they do).
  final bool pays;
}

const townJobs = <TownJob>[
  TownJob(
    id: 'home',
    icon: '🏡',
    title: 'Build a home for a new family',
    place: 'A new family is coming',
    fromDay: 1,
    who: 'The new family',
    whoPic: '👨‍👩‍👧',
    build: true,
  ),
  TownJob(
    id: 'post',
    icon: '📮',
    title: 'Sort the post with Ollie',
    place: 'At your house',
    fromDay: 1,
    who: 'Ollie',
    whoPic: '🦦',
    questions: 2,
  ),
  TownJob(
    id: 'bakery',
    icon: '🥐',
    title: 'Count buns for Nana Rosa',
    place: 'The bakery stall',
    fromDay: 2,
    who: 'Nana Rosa',
    whoPic: '👵',
  ),
  TownJob(
    id: 'market',
    icon: '🧺',
    title: 'Help Maria at the market',
    place: 'The market cart',
    fromDay: 3,
    who: 'Maria',
    whoPic: '👩‍🌾',
  ),
  TownJob(
    id: 'station',
    icon: '🚂',
    title: 'Help Officer Raymond with the train',
    place: 'The little train',
    fromDay: 4,
    who: 'Officer Raymond',
    whoPic: '👮',
  ),
  TownJob(
    id: 'land',
    icon: '🧭',
    title: 'Buy new land',
    place: 'Over the hill',
    fromDay: 4,
    who: 'Benny',
    whoPic: '🧔',
    pays: false,
  ),
  TownJob(
    id: 'lane',
    icon: '🔢',
    title: 'Number the houses on Home Lane',
    place: 'Home Lane',
    fromDay: 5,
    who: 'Ollie',
    whoPic: '🦦',
  ),
  TownJob(
    id: 'queue',
    icon: '🍦',
    title: 'Line up at the ice-cream cart',
    place: 'The ice-cream cart',
    fromDay: 5,
    who: 'Chef Kyle',
    whoPic: '👨‍🍳',
  ),
];

/// Who moves in tomorrow (the list's footer), by today's town day.
const _arrivals = {
  1: 'Nana Rosa',
  2: 'Maria',
  3: 'Officer Raymond',
  4: 'Chef Kyle',
};

String? arrivesTomorrow(int day) => _arrivals[day];

/// The jobs open on town day [day].
List<TownJob> jobsForDay(int day) => [
  for (final j in townJobs)
    if (j.fromDay <= math.max(1, day)) j,
];

/// One question of a job round.
class JobQuestion {
  const JobQuestion({
    required this.text,
    required this.answer,
    required this.hint,
    required this.steps,
    required this.pic,
    this.vis,
    this.choices,
    this.fmt,
    this.labels,
    this.alsoRight = const [],
    this.unchained,
  });

  /// QST-29: this question is chained to the one before (it uses that
  /// answer); served only when that one was right first try without help,
  /// else this unchained one is served instead.
  final JobQuestion? unchained;

  /// Another card that is right too ("Two can be right!").
  final List<int> alsoRight;

  bool isRight(int v) => v == answer || alsoRight.contains(v);

  /// QST-31: the drawn picture (behind `job_pictures`), else [pic].
  final JobVis? vis;

  /// QST-31: answer cards in the demo's order (behind `job_pictures`),
  /// else the number pad.
  final List<int>? choices;

  /// The demo's item format (F1–F17, BM, X1, X2, Q4, Q10).
  final String? fmt;

  /// How a card reads when it isn't the bare number (e.g. 3 → "3rd").
  final String Function(int)? labels;

  final String text;
  final int answer;

  /// Said after the first miss: a way to look again, never "Not quite"
  /// (WRG-01).
  final String hint;

  /// The worked example after a second miss, one line at a time; the
  /// last one lands on the answer.
  final List<String> steps;

  /// A small picture of the amounts.
  final String pic;
}

/// Three (or [TownJob.questions]) questions for [job] at [band].
List<JobQuestion> jobRound(TownJob job, String band, math.Random r) {
  final out = <JobQuestion>[];
  var guard = 0;
  while (out.length < job.questions && guard++ < 40) {
    final q = _one(job.id, band, r, out.length);
    if (q == null) break;
    if (out.any((o) => o.text == q.text)) continue;
    out.add(q);
  }
  return out;
}

int _in(math.Random r, int lo, int hi) => lo + r.nextInt(hi - lo + 1);

/// What a job measures a length in, by grade (D-2026-12-24-07): 1st grade
/// counts blocks, never metres; no grade uses centimetres.
String lengthUnit(int grade) => grade == 1 ? 'blocks' : 'm';

String _row(String e, int n) => n <= 10 ? List.filled(n, e).join() : e;

JobQuestion _add(String text, int a, int b, String e, {String? hint}) {
  final sum = a + b;
  final ones = (a % 10) + (b % 10);
  final steps = a >= 10 || b >= 10
      ? [
          'Add the ones first: ${a % 10} and ${b % 10} make $ones.',
          if (ones >= 10) 'That makes a new ten!',
          'Then the tens: ${a ~/ 10 * 10} and ${b ~/ 10 * 10} make '
              '${a ~/ 10 * 10 + b ~/ 10 * 10}.',
          'Altogether: $sum.',
        ]
      : ['Start with $a.', 'Count on $b more.', '$a and $b make $sum.'];
  return JobQuestion(
    text: text,
    answer: sum,
    hint:
        hint ??
        (a >= 10 || b >= 10
            ? 'Add the ones first. Do they make a new ten?'
            : 'Start with the big group, then count on the rest.'),
    steps: steps,
    pic: '${_row(e, a)} + ${_row(e, b)}',
  );
}

JobQuestion _takeAway(String text, int a, int b, String e) {
  final left = a - b;
  return JobQuestion(
    text: text,
    answer: left,
    hint: a >= 20
        ? 'Take away the tens first, then the ones.'
        : 'Start with $a, then take away $b.',
    steps: a >= 20
        ? [
            'Take away the tens: ${a - b ~/ 10 * 10}.',
            'Then the ones: ${a - b ~/ 10 * 10} take away ${b % 10} is $left.',
          ]
        : ['Start with $a.', 'Count back $b.', '$a take away $b is $left.'],
    pic: '${_row(e, a)} − ${_row(e, b)}',
  );
}

JobQuestion _next(List<int> seq, int step, String what) {
  final shown = seq.take(seq.length - 1).join(', ');
  final up = step > 0;
  return JobQuestion(
    text: 'The $what go $shown, … What comes next?',
    answer: seq.last,
    hint: 'How much does each one go ${up ? 'up' : 'down'} by?',
    steps: [
      'Each one goes ${up ? 'up' : 'down'} by ${step.abs()}.',
      '${seq[seq.length - 2]} ${up ? '+' : '−'} ${step.abs()} = ${seq.last}.',
    ],
    pic: '🏠 ${seq.take(seq.length - 1).join('  🏠 ')}  🏠 ?',
  );
}

JobQuestion? _one(String id, String band, math.Random r, int i) {
  final g = switch (band) {
    'A' => 1,
    'B' => 2,
    'C' => 3,
    _ => 4,
  };
  switch (id) {
    case 'bakery':
      if (g == 1) {
        if (i == 1) {
          final n = _in(r, 3, 8);
          return JobQuestion(
            text: 'The box holds 10 buns. $n are in. How many more fit?',
            answer: 10 - n,
            hint: 'Count the empty spaces up to 10.',
            steps: ['$n and how many make 10?', '$n and ${10 - n} make 10.'],
            pic: '${_row('🥐', n)}${_row('⬜', 10 - n)}',
          );
        }
        final a = _in(r, 2, 6), b = _in(r, 2, 4);
        return _add(
          '$a buns on one tray. $b on the other. How many buns?',
          a,
          b,
          '🥐',
        );
      }
      if (g == 2) {
        final a = _in(r, 15, 48), b = _in(r, 6, 9);
        return _add(
          'Nana Rosa baked $a buns, then $b more. How many buns now?',
          a,
          b,
          '🥐',
        );
      }
      if (g == 3) {
        final a = _in(r, 120, 450), b = _in(r, 110, 340);
        return _add(
          'On Monday the bakery sold $a buns. On Tuesday, $b. '
              'How many on both days?',
          a,
          b,
          '🥐',
        );
      }
      // no × or ÷ at any grade (D-2026-12-24-09)
      if (i == 2) {
        final a = _in(r, 2400, 6800), b = _in(r, 1150, a - 400);
        return _takeAway(
          'The bakery had $a buns. $b were sold. How many are left?',
          a,
          b,
          '🥐',
        );
      }
      final a = _in(r, 1240, 4880), b = _in(r, 1150, 3870);
      return _add(
        'On Monday the bakery sold $a buns. On Tuesday, $b. '
            'How many on both days?',
        a,
        b,
        '🥐',
      );
    case 'market':
      if (g == 1) {
        final a = _in(r, 6, 10), b = _in(r, 1, a - 2);
        return _takeAway(
          'Maria has $a apples. She sells $b. How many are left?',
          a,
          b,
          '🍎',
        );
      }
      if (g == 2) {
        final a = _in(r, 24, 60), b = _in(r, 3, 9) + 10 * _in(r, 1, 2);
        return _add(
          'Maria picked $a pears, then $b more. How many pears?',
          a,
          b,
          '🍐',
        );
      }
      if (g == 3) {
        final n = _in(r, 2, 9) * 100 + _in(r, 0, 9) * 10 + _in(r, 0, 9);
        return JobQuestion(
          text: 'The market has $n oranges. What is 100 less?',
          answer: n - 100,
          hint: 'Only the hundreds change.',
          steps: [
            '$n has ${n ~/ 100} hundreds.',
            'One hundred less leaves ${n ~/ 100 - 1} hundreds: ${n - 100}.',
          ],
          pic: '🍊 $n',
        );
      }
      // no ÷ (D-2026-12-24-09)
      final a = _in(r, 2400, 6800), b = _in(r, 1150, a - 400);
      return _takeAway(
        'Maria has $a eggs. She sells $b. How many are left?',
        a,
        b,
        '🥚',
      );
    case 'station':
      if (g == 1) {
        final a = _in(r, 3, 7), b = _in(r, 1, 3);
        return _add(
          '$a people are on the train. $b more get on. How many now?',
          a,
          b,
          '🧑',
        );
      }
      if (g == 2) {
        final a = _in(r, 30, 70), b = _in(r, 11, 25);
        return _takeAway(
          '$a people are on the train. $b get off. How many are still on?',
          a,
          b,
          '🧑',
        );
      }
      if (g == 3) {
        final a = _in(r, 2, 6) * 100, b = _in(r, 1, 3) * 100;
        return _add(
          'The train went $a ${lengthUnit(g)}, then $b ${lengthUnit(g)} more. '
              'How far is that?',
          a,
          b,
          '🚂',
          hint: 'Count in hundreds.',
        );
      }
      // no × (D-2026-12-24-09)
      final c = _in(r, 1240, 4880), s = _in(r, 1150, 3870);
      return _add(
        '$c people got on the train on Monday, and $s on Tuesday. '
            'How many people in all?',
        c,
        s,
        '🧑',
      );
    case 'post':
    case 'lane':
      final steps = switch (g) {
        1 => [1, 2],
        2 => [2, 5, 10],
        3 => [10, 25, 100],
        _ => [25, 100, -100],
      };
      final step = steps[r.nextInt(steps.length)];
      final start = step < 0
          ? _in(r, 5, 9) * 100
          : step == 1
          ? _in(r, 1, 12)
          : step * _in(r, 1, 6);
      final seq = [for (var k = 0; k < 4; k++) start + step * k];
      return _next(seq, step, 'house numbers');
    case 'land':
    case 'bigger':
    case 'clear':
      // two steps, a little tricky (the demo's fence and tree problems)
      final scale = switch (g) {
        1 => 1,
        2 => 5,
        3 => 50,
        // 4th grade: the same two steps, no rows times trees
        // (D-2026-12-24-09)
        _ => 500,
      };
      final u = lengthUnit(g);
      final a = _in(r, 1, 3) * scale, b = _in(r, 1, 3) * scale;
      final total = a + b + _in(r, 1, 4) * scale;
      return JobQuestion(
        text:
            'Sam’s fence will be $total $u long. He built $a $u '
            'on Monday and $b on Tuesday. How much is still to go?',
        answer: total - a - b,
        hint: 'First, how much is built? Then how much is left?',
        steps: [
          '$a and $b make ${a + b} built.',
          '$total take away ${a + b} is ${total - a - b}.',
        ],
        pic: '🪵 ${a + b} built · ? to go',
      );
    case 'queue':
      if (g <= 2) {
        final a = _in(r, 3, g == 1 ? 6 : 18), b = _in(r, 2, 5);
        return _add(
          '$a people are in line for ice cream. $b more join. '
              'How many are in line now?',
          a,
          b,
          '🧑',
        );
      }
      final p = _in(r, 4, 9);
      return JobQuestion(
        text:
            'You are number $p in the line. How many people are in front '
            'of you?',
        answer: p - 1,
        hint: 'Count the people before you, not you.',
        steps: [
          'Number $p means $p people up to you.',
          'Leave you out: ${p - 1} in front.',
        ],
        pic: '${_row('🧑', p - 1)}🙂',
      );
  }
  return null;
}

/// The welcome basket (the v5 demo's placement): three questions with
/// pictures (objects, ten frames, crates of 100) a step either side of
/// the child's band. Every answer goes into the basket; none is put right.
/// [upToTen] (Kindergarten, point 17): three counts, none above 10.
List<JobQuestion> basketRound(
  String band,
  math.Random r, {
  bool upToTen = false,
}) {
  final g = switch (band) {
    'A' => 1,
    'B' => 2,
    'C' => 3,
    _ => 4,
  };
  JobQuestion count([int? at]) {
    final n = at ?? _in(r, 4, 9);
    return JobQuestion(
      text: 'How many apples for the basket?',
      answer: n,
      hint: '',
      steps: const [],
      pic: _row('🍎', n),
    );
  }

  JobQuestion frame() {
    final n = _in(r, 11, 19);
    return JobQuestion(
      text: 'A full ten frame of eggs and ${n - 10} more. How many eggs?',
      answer: n,
      hint: '',
      steps: const [],
      pic: '${_row('🥚', 10)}  ${_row('🥚', n - 10)}',
    );
  }

  JobQuestion tens() {
    final t = _in(r, 2, 8), o = _in(r, 1, 9);
    return JobQuestion(
      text: '$t bags of 10 carrots and $o more. How many carrots?',
      answer: t * 10 + o,
      hint: '',
      steps: const [],
      pic: '${List.filled(t, '🛍️').join()}  ${_row('🥕', o)}',
    );
  }

  JobQuestion crates() {
    final h = _in(r, 2, 6), t = _in(r, 1, 9);
    return JobQuestion(
      text: '$h crates of 100 berries and $t bags of 10. How many berries?',
      answer: h * 100 + t * 10,
      hint: '',
      steps: const [],
      pic: '${List.filled(h, '📦').join()}  ${List.filled(t, '🛍️').join()}',
    );
  }

  JobQuestion share() {
    final b = _in(r, 3, 5), each = _in(r, 3, 8);
    return JobQuestion(
      text: '$b baskets with $each muffins in each. How many muffins?',
      answer: b * each,
      hint: '',
      steps: const [],
      pic: List.filled(b, '🧺').join(' '),
    );
  }

  if (upToTen) {
    return [
      for (final n in ([4, 5, 6, 7, 8, 9]..shuffle(r)).take(3)) count(n),
    ];
  }
  return switch (g) {
    1 => [count(), frame(), tens()],
    2 => [frame(), tens(), crates()],
    3 => [tens(), crates(), share()],
    _ => [crates(), share(), share()],
  };
}

/// Where the basket says to start, a step either side: all right and each
/// in under 12 seconds, up one; two or more wrong, down one; but two
/// wrong in under a second and a half each is guessing, and says nothing.
int basketStep(List<({bool right, int ms})> answers) {
  final wrong = answers.where((a) => !a.right).toList();
  if (wrong.length >= 2 && wrong.where((a) => a.ms < 1500).length >= 2) {
    return 0;
  }
  if (wrong.isEmpty && answers.every((a) => a.ms < 12000)) return 1;
  if (wrong.length >= 2) return -1;
  return 0;
}
