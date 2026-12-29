import 'dart:math' as math;

import 'job_vis.dart';
import 'town_jobs.dart';

// QST-19: the new activity types of 6.8, as a puzzle round with Grandpa
// Bramble (behind `new_activities`). Taps and numbers only, and every
// right answer counts. Key-drafted in Julia's style, for her check.
//
// Simplified, on purpose: the decoy number and the story from a sum are
// picked from cards (every true one counts), not built chip by chip.

/// The puzzle job, a bubble on the map (from town day 2).
const puzzleJob = TownJob(
  id: 'puzzle',
  icon: '🧩',
  title: 'Puzzles with Grandpa Bramble',
  place: 'The town square',
  fromDay: 2,
  who: 'Grandpa Bramble',
  whoPic: '🦊',
);

/// Three different puzzles for [band]. Bands C–D may open with a chained
/// pair (QST-29), which takes two of the three.
List<JobQuestion> puzzleRound(String band, math.Random r) {
  final low = band == 'A' || band == 'B';
  final kinds = low
      ? [
          _threeAddends,
          _pairs,
          _story,
          _decoy,
          _hidden,
          if (band == 'B') _extra,
        ]
      : [_missingDigit, _twoWays, _extra, _decoy, _pairs, _story, _graph];
  kinds.shuffle(r);
  if (!low && r.nextBool()) {
    return [..._chain(band, r), kinds.first(band, r)];
  }
  return [for (final k in kinds.take(3)) k(band, r)];
}

int _in(math.Random r, int lo, int hi) => lo + r.nextInt(hi - lo + 1);

/// Answer cards: [answer] and near misses, never negative, sorted.
List<int> _near(int answer, math.Random r, [List<int> also = const []]) {
  final out = {answer};
  for (final v in also) {
    if (v >= 0 && out.length < 4) out.add(v);
  }
  final steps = [1, -1, 2, -2, 10, -10, 3]..shuffle(r);
  for (final d in steps) {
    if (out.length >= 4) break;
    if (answer + d >= 0) out.add(answer + d);
  }
  return out.toList()..sort();
}

/// Cards that read as words: [right] and [others], shuffled; the answer is
/// the first right card's index, and every other right card counts too.
JobQuestion _wordCards({
  required String fmt,
  required String text,
  required JobVis vis,
  required List<String> right,
  required List<String> others,
  required String hint,
  required String why,
  required math.Random r,
}) {
  final cards = [...right, ...others]..shuffle(r);
  final rights = [for (final c in right) cards.indexOf(c)]..sort();
  return JobQuestion(
    text: text,
    answer: rights.first,
    alsoRight: rights.skip(1).toList(),
    hint: hint,
    steps: [why],
    pic: '',
    vis: vis,
    choices: List.generate(cards.length, (i) => i),
    labels: (i) => cards[i],
    fmt: fmt,
  );
}

/// Three addends (E10): a picture story with three groups; band B makes
/// ten first.
JobQuestion _threeAddends(String band, math.Random r) {
  final int a, b, c;
  if (band == 'A') {
    a = _in(r, 1, 4);
    b = _in(r, 1, 4);
    c = _in(r, 1, 3);
  } else {
    a = _in(r, 2, 8);
    b = 10 - a;
    c = _in(r, 3, 9);
  }
  final s = a + b + c;
  return JobQuestion(
    text:
        'Nana Rosa puts $a buns on a tray, then $b more, then $c more. '
        'How many buns?',
    answer: s,
    hint: band == 'A'
        ? 'Count on from $a.'
        : 'Which two make 10? Add those first.',
    steps: [
      band == 'A' ? '$a + $b + $c = $s' : '$a + $b = 10, and 10 + $c = $s',
    ],
    pic: '',
    vis: JobVis('objects', {
      'emoji': '🥐',
      'groups': [a, b, c],
    }),
    choices: _near(s, r, [a + b, b + c]),
    fmt: 'F17',
  );
}

/// More than one right answer (E9): two different pairs make the number.
JobQuestion _pairs(String band, math.Random r) {
  final n = switch (band) {
    'A' => 10,
    'B' => 20,
    'C' => 100,
    _ => 1000,
  };
  final step = n ~/ 10;
  final xs = [for (var x = step; x < n; x += step) x]..shuffle(r);
  final p1 = xs[0], p2 = xs.firstWhere((x) => x != p1 && x != n - p1);
  String pair(int x) => '$x and ${n - x}';
  final wrong1 = xs.firstWhere((x) => x != p1 && x != p2 && x != n - p1);
  return _wordCards(
    fmt: 'F2',
    text:
        'Captain Theo needs crates that make $n. Two of these pairs work. '
        'Tap one.',
    vis: JobVis('bond', {
      'whole': n,
      'parts': [null, null],
    }),
    right: [pair(p1), pair(p2)],
    others: ['$wrong1 and ${n - wrong1 + step}'],
    hint: 'Add the two numbers. Do they make $n?',
    why: 'Add the two numbers on each card. Which pairs make $n?',
    r: r,
  );
}

/// A story from a sum (E11): pick the story that fits.
JobQuestion _story(String band, math.Random r) {
  final low = band == 'A' || band == 'B';
  final a = low ? _in(r, 4, 9) : _in(r, 32, 89);
  final b = low ? _in(r, 2, a - 1) : _in(r, 11, a - 10);
  final plus = r.nextBool();
  final sum = plus ? '$a + $b' : '$a − $b';
  final join =
      'Maria picks $a apples. Then she picks $b more. '
      'How many apples now?';
  final part =
      'Maria has $a apples. She gives away $b. '
      'How many are left?';
  final off =
      'Maria has $a apples. She picks ${b + 1} more. '
      'How many apples now?';
  return _wordCards(
    fmt: 'S1',
    text: 'Which story fits $sum?',
    vis: JobVis('chain', {
      'lines': [sum],
    }),
    right: [if (plus) join else part],
    others: [if (plus) part else join, off],
    hint: 'Does the story join, or take away? Which numbers does it use?',
    why: plus
        ? '$sum joins $b to $a. Which story joins?'
        : '$sum takes $b away from $a. Which story takes away?',
    r: r,
  );
}

/// A decoy number (E9): use 3 of 4 numbers; every true sentence counts.
JobQuestion _decoy(String band, math.Random r) {
  final low = band == 'A' || band == 'B';
  final a = low ? _in(r, 2, 5) : _in(r, 12, 40);
  final b = low ? _in(r, 2, 4) : _in(r, 11, 30);
  final c = a + b, d = c + b;
  if (a == b) return _decoy(band, r);
  return _wordCards(
    fmt: 'F8',
    text:
        'Use 3 of these 4 numbers: $d, $a, $b, $c. '
        'Which sums are true? Tap one.',
    vis: JobVis('chain', {
      'lines': ['$d   $a   $b   $c'],
    }),
    right: ['$a + $b = $c', '$d − $b = $c'],
    others: ['$d + $b = $c', '$c − $a = $d'],
    hint: 'Work out each side. Are they the same?',
    why: 'Work out the left side of each card. Does it make the right side?',
    r: r,
  );
}

/// A word problem with a number it doesn't need (Key's extension). The
/// card that uses the extra number is there to be noticed.
JobQuestion _extra(String band, math.Random r) {
  final low = band == 'A' || band == 'B';
  final a = low ? _in(r, 5, 9) : _in(r, 24, 68);
  final b = low ? _in(r, 2, 9) : _in(r, 13, 29);
  final age = _in(r, 6, 9);
  final s = a + b;
  return JobQuestion(
    text:
        'Sam has $a shells. Mia gives him $b more. Sam is $age years old. '
        'How many shells does Sam have now?',
    answer: s,
    hint: 'Which numbers does the question need? Is his age about shells?',
    steps: ['$a + $b = $s. His age isn’t about shells.'],
    pic: '',
    vis: JobVis('bars', {
      'rows': [
        {'label': 'has', 'value': a, 'c': 'y'},
        {'label': 'more', 'value': b, 'c': 'b'},
      ],
      'total': null,
    }),
    choices: _near(s, r, [s + age]),
    fmt: 'X',
  );
}

/// Missing digits (E14), bands C–D: one digit of a column sum.
JobQuestion _missingDigit(String band, math.Random r) {
  final a = band == 'C' ? _in(r, 21, 68) : _in(r, 121, 468);
  final b = band == 'C' ? _in(r, 12, 29) : _in(r, 112, 329);
  final sum = a + b;
  final row = r.nextBool() ? 'a' : 'b';
  final n = row == 'a' ? a : b;
  final i = r.nextInt('$n'.length);
  final digit = int.parse('$n'[i]);
  final cards = {digit};
  for (final d in [digit + 1, digit - 1, digit + 2, digit - 2]) {
    if (d >= 0 && d <= 9 && cards.length < 4) cards.add(d);
  }
  return JobQuestion(
    text: 'Benny’s sum has a smudge. Which digit goes where the “?” is?',
    answer: digit,
    hint: 'Start with the ones. What do they add up to?',
    steps: [
      'Take the other number from the total: '
          '${row == 'a' ? '$sum − $b' : '$sum − $a'} = ?. '
          'The smudged digit is in that number.',
    ],
    pic: '',
    vis: JobVis('column', {
      'a': a,
      'b': b,
      'op': '+',
      'sum': sum,
      'gap': '$row$i',
    }),
    choices: cards.toList()..sort(),
    fmt: 'F16',
  );
}

/// Two or more ways (E9): the same number with a ten swapped for ones.
JobQuestion _twoWays(String band, math.Random r) {
  final t = _in(r, 3, 8), o = _in(r, 1, 8);
  final n = t * 10 + o;
  return _wordCards(
    fmt: 'F11',
    text: '$n is $t tens and $o ones. Which is another way to make $n?',
    vis: JobVis('pv', {'tens': t, 'ones': o}),
    right: ['${t - 1} tens and ${o + 10} ones'],
    others: ['${t - 1} tens and $o ones', '$t tens and ${o + 10} ones'],
    hint: 'A ten can be swapped for 10 ones.',
    why: 'Swap one of the $t tens for 10 ones. How many tens and ones now?',
    r: r,
  );
}

/// A picture graph (QST-29, 6.8.1; bands C–D): the two amounts are read
/// from a graph of two rows, each picture 1 (band C) or 10 (band D), at
/// most 10 a row; then a comparison or a total as usual.
JobQuestion _graph(String band, math.Random r) {
  final each = band == 'C' ? 1 : 10;
  final x = _in(r, 4, 10), y = _in(r, 1, x - 1);
  final a = x * each, b = y * each;
  final total = r.nextBool();
  final s = total ? a + b : a - b;
  return JobQuestion(
    text: total
        ? 'The graph shows the lemons Maria and Theo picked. '
              'How many lemons did they pick in all?'
        : 'The graph shows the lemons Maria and Theo picked. '
              'How many more lemons did Maria pick than Theo?',
    answer: s,
    hint: each == 1
        ? 'Count the lemons in each row first.'
        : 'Each lemon stands for 10. Count each row in tens.',
    steps: [
      'Maria picked $a and Theo picked $b. '
          '${total ? '$a + $b' : '$a − $b'} = $s',
    ],
    pic: '',
    vis: JobVis('graph', {
      'emoji': '🍋',
      'each': each,
      'rows': [
        {'label': 'Maria', 'value': a},
        {'label': 'Theo', 'value': b},
      ],
    }),
    choices: _near(s, r, [total ? a - b : a + b]),
    fmt: 'PG',
  );
}

/// A chained pair (QST-29, 6.8.1; bands C–D): the second uses the first
/// one's answer (never its total), says it again, and has the other
/// structure. When the first isn't right first try without help, the
/// second is served unchained, with its own numbers.
List<JobQuestion> _chain(String band, math.Random r) {
  final big = band == 'D';
  final fig = big ? _in(r, 140, 380) : _in(r, 45, 90);
  final d1 = big ? _in(r, 21, 99) : _in(r, 11, 29);
  final lemon = fig - d1;
  final d2 = big ? _in(r, 15, 60) : _in(r, 6, 19);
  final gate = lemon + d2;
  JobQuestion second(int tree, int d, {required bool chained}) => JobQuestion(
    text: chained
        ? 'The lemon tree is $tree cm tall. The gate is $d cm taller than '
              'the lemon tree. How tall is the gate?'
        : 'The plum tree is $tree cm tall. The gate is $d cm taller than '
              'the plum tree. How tall is the gate?',
    answer: tree + d,
    hint: 'Taller means more. Find the tree first, then add.',
    steps: ['$tree + $d = ${tree + d}'],
    pic: '',
    vis: JobVis('bars', {
      'rows': [
        {'label': chained ? 'lemon tree' : 'plum tree', 'value': tree},
        {'label': 'gate', 'value': null, 'len': tree + d},
      ],
    }),
    choices: _near(tree + d, r, [tree - d]),
    fmt: 'CH',
  );
  final plum = big ? _in(r, 120, 300) : _in(r, 31, 70);
  return [
    JobQuestion(
      text:
          'The fig tree is $fig cm tall. The lemon tree is $d1 cm shorter. '
          'How tall is the lemon tree?',
      answer: lemon,
      hint: 'Shorter means less. Take away from the fig tree.',
      steps: ['$fig − $d1 = $lemon'],
      pic: '',
      vis: JobVis('bars', {
        'rows': [
          {'label': 'fig tree', 'value': fig},
          {'label': 'lemon tree', 'value': null, 'len': lemon},
        ],
      }),
      choices: _near(lemon, r, [fig + d1]),
      fmt: 'CH',
    ),
    JobQuestion(
      text: second(lemon, d2, chained: true).text,
      answer: gate,
      hint: 'Use the lemon tree’s height. Taller means more.',
      steps: ['$lemon + $d2 = $gate'],
      pic: '',
      vis: second(lemon, d2, chained: true).vis,
      choices: _near(gate, r, [lemon - d2]),
      fmt: 'CH',
      unchained: second(plum, d2, chained: false),
    ),
  ];
}

/// The hidden amount (QST-28, 6.8.1; bands A–B): a missing part as a
/// picture, "10 shells, 6 showing: how many are under the rock?", on 3
/// cards in band A (the answer, the part showing, the whole), 4 in B. The
/// rock lifts only after a right card.
JobQuestion _hidden(String band, math.Random r) {
  final whole = band == 'A' ? _in(r, 5, 10) : _in(r, 11, 20);
  var showing = _in(r, 1, whole - 2);
  // the part showing and the hidden one differ, so the cards are three
  while (showing * 2 == whole) {
    showing = _in(r, 1, whole - 2);
  }
  final hidden = whole - showing;
  final cards = {hidden, showing, whole};
  for (var d = 1; band == 'B' && cards.length < 4; d++) {
    cards.add(hidden + d);
  }
  return JobQuestion(
    text:
        'Ollie has $whole shells. $showing are showing. '
        'How many are under the rock?',
    answer: hidden,
    hint: 'Count on from $showing to $whole.',
    steps: ['$showing + ? = $whole'],
    pic: '',
    vis: JobVis('hidden', {
      'emoji': '🐚',
      'showing': showing,
      'hidden': hidden,
    }),
    choices: cards.toList()..sort(),
    fmt: 'HA',
  );
}
