import 'dart:math' as math;

import 'job_vis.dart';
import 'town_jobs.dart';

// QST-Q1: the farm valley demo's job-round questions, ported from its
// generators (bakery, station, lane, market, queue, land) one grade branch
// at a time. The demo builds every item with string choices and a string
// answer; this keeps that shape (_Item) and turns it into a JobQuestion at
// the end: numbers stay numbers, ordinals ("3rd") stay numbers with a label,
// and any other word answer (a name, "3 and 7") is its position in the
// cards, with a label that reads the card. Not ported: the demo's `any`
// (a second right card on the place-value and "pick a number" items); the
// answer is the one the demo lists.

/// The demo's questions for [jobId] at [band] (A..D = the demo's grades
/// 1..4), or null for a job the demo does not generate.
List<JobQuestion>? demoJobRound(String jobId, String band, math.Random r) {
  final g = _Gen(r);
  final grade = switch (band) {
    'A' => 1,
    'B' => 2,
    'C' => 3,
    _ => 4,
  };
  final items = switch (jobId) {
    'bakery' => g.bakery(grade),
    'station' => g.station(grade),
    'lane' => g.lane(grade),
    'market' => g.market(grade),
    'queue' => g.queue(grade),
    'land' => g.land(grade),
    _ => null,
  };
  return items?.map(_question).toList();
}

class _Item {
  const _Item(
    this.fmt,
    this.text,
    this.vis,
    this.choices,
    this.answer,
    this.hint,
    this.why, {
    this.also,
    this.anyBelow,
  });
  final String fmt, text, answer, hint, why;

  /// A second right card (the demo's `any`).
  final String? also;

  /// Typed on the pad, every number from 0 up to (not including) this is
  /// right too ("Pick a number she could have": fewer than n).
  final int? anyBelow;
  final JobVis vis;
  final List<String> choices;
}

final _ordinal = RegExp(r'^(\d+)(st|nd|rd|th)$');

String _ls(int n) =>
    '$n${n % 100 >= 11 && n % 100 <= 13 ? 'th' : (n % 10 < 4 ? const ['th', 'st', 'nd', 'rd'][n % 10] : 'th')}';

JobQuestion _question(_Item raw) {
  final it = _dedupe(raw);
  final nums = it.choices.map(int.tryParse).toList();
  final ords = it.choices.map((c) => _ordinal.firstMatch(c)).toList();
  List<int>? choices;
  int answer;
  String Function(int)? labels;
  if (nums.every((n) => n != null) && int.tryParse(it.answer) != null) {
    // a number is always typed, never picked from a list (handoff 1 and
    // 3, Decided by Apoorv on 14 Dec 2026): no cards, the pad
    choices = null;
    answer = int.parse(it.answer);
  } else if (ords.every((m) => m != null) && _ordinal.hasMatch(it.answer)) {
    choices = [for (final m in ords) int.parse(m![1]!)];
    answer = int.parse(_ordinal.firstMatch(it.answer)![1]!);
    labels = _ls;
  } else {
    final opts = it.choices;
    choices = List.generate(opts.length, (i) => i);
    answer = opts.indexOf(it.answer);
    labels = (i) => opts[i];
  }
  return JobQuestion(
    text: it.text,
    answer: answer,
    hint: it.hint,
    steps: [it.why],
    pic: '',
    vis: it.vis,
    choices: choices,
    fmt: it.fmt,
    labels: labels,
    alsoRight: [
      if (it.also case final a?)
        if (labels == null) int.parse(a) else it.choices.indexOf(a),
      if (labels == null)
        if (it.anyBelow case final b?)
          for (var v = 0; v < b; v++) v,
    ],
  );
}

/// The demo's `$o`: a repeated card is swapped for a fresh number near the
/// answer (a word card is dropped). Unlike the demo, a card equal to the
/// answer is never the one swapped, whatever order the shuffle left them in.
_Item _dedupe(_Item it) {
  final ans = int.tryParse(it.answer);
  final seen = {it.answer};
  var answerPlaced = false;
  final out = <String>[];
  for (final c in it.choices) {
    if (c == it.answer && !answerPlaced) {
      answerPlaced = true;
      out.add(c);
    } else if (!seen.contains(c)) {
      seen.add(c);
      out.add(c);
    } else if (ans != null) {
      final step = ans >= 100 ? 10 : 1;
      var a = 1;
      while (seen.contains('${ans + a * step}')) {
        a++;
      }
      final v = '${ans + a * step}';
      seen.add(v);
      out.add(v);
    }
  }
  return _Item(
    it.fmt,
    it.text,
    it.vis,
    out,
    it.answer,
    it.hint,
    it.why,
    also: it.also,
    anyBelow: it.anyBelow,
  );
}

const _ones = [
  'zero',
  'one',
  'two',
  'three',
  'four',
  'five',
  'six',
  'seven',
  'eight',
  'nine',
  'ten',
  'eleven',
  'twelve',
  'thirteen',
  'fourteen',
  'fifteen',
  'sixteen',
  'seventeen',
  'eighteen',
  'nineteen',
];
const _tensWords = [
  '',
  '',
  'twenty',
  'thirty',
  'forty',
  'fifty',
  'sixty',
  'seventy',
  'eighty',
  'ninety',
];

String _words(int e) => e < 20
    ? _ones[e]
    : e < 100
    ? _tensWords[e ~/ 10] + (e % 10 != 0 ? '-${_ones[e % 10]}' : '')
    : e < 1000
    ? '${_ones[e ~/ 100]} hundred${e % 100 != 0 ? ' and ${_words(e % 100)}' : ''}'
    : '${_words(e ~/ 1000)} thousand${e % 1000 != 0 ? '${e % 1000 < 100 ? ' and ' : ' '}${_words(e % 1000)}' : ''}';

int _reverse(int n) => int.parse(n.toString().split('').reversed.join());

/// Carries when adding the ones (the demo's `Yo`).
bool _carries(int e, int t) => e % 10 + t % 10 >= 10;

/// Needs a borrow when taking away (the demo's `Xo`).
bool _borrows(int e, int t) => e % 10 < t % 10;

const _names = ['Lucy', 'Ben', 'Mia', 'Tom', 'Zara', 'Leo'];

class _Gen {
  _Gen(this.r);
  final math.Random r;

  int i(int lo, int hi) => lo + r.nextInt(hi - lo + 1);
  T pk<T>(List<T> l) => l[r.nextInt(l.length)];
  List<T> wo<T>(List<T> l) {
    final t = [...l];
    for (var k = t.length - 1; k > 0; k--) {
      final j = r.nextInt(k + 1);
      final x = t[k];
      t[k] = t[j];
      t[j] = x;
    }
    return t;
  }

  /// The demo's `L`: the answer and near numbers, in order, as strings.
  List<String> l(int e, int count, [List<int> extras = const []]) {
    final s = <int>{e};
    for (final x in extras) {
      if (x >= 0 && x != e && s.length < count) s.add(x);
    }
    for (final d in wo(
      e < 20 ? [1, -1, 2, -2, 3] : [1, -1, 2, -2, 10, -10, 3],
    )) {
      if (s.length >= count) break;
      if (e + d >= 0) s.add(e + d);
    }
    var a = 4;
    while (s.length < count) {
      s.add(e + a++);
    }
    return (s.toList()..sort()).map((x) => '$x').toList();
  }

  // ---- bakery -----------------------------------------------------------

  List<_Item> bakery(int g) {
    if (g == 1) {
      final e = i(3, 6), t = i(2, 10 - e), n = i(3, 7);
      return [
        _Item(
          'F4',
          '$e buns on one tray. $t on the other. How many buns?',
          JobVis('objects', {
            'emoji': '🥐',
            'groups': [e, t],
          }),
          l(e + t, 3),
          '${e + t}',
          _onHint(math.max(e, t), math.min(e, t)),
          '$e + $t = ${e + t}',
        ),
        _Item(
          'F1',
          'The box holds 10 buns. $n are in. How many more fit?',
          JobVis('frame', {'a': n, 'b': 0, 'total': 10}),
          l(10 - n, 3),
          '${10 - n}',
          'Count the empty spots.',
          '$n + ? = 10',
        ),
        _fixUp(i(5, 7)),
      ];
    }
    if (g == 2) {
      var e = 0, t = 0;
      do {
        e = i(24, 58);
        t = i(15, 39);
      } while (!_carries(e, t) || e + t > 99);
      var n = 0, rr = 0;
      do {
        n = i(42, 91);
        rr = i(15, 48);
      } while (!_borrows(n, rr) || rr >= n);
      final h = i(2, 6), a = i(1, 9), o = i(1, 9), s = h * 100 + a * 10 + o;
      return [
        _Item(
          'F16',
          'Nana Rosa bakes $e buns. Then $t more. How many buns?',
          JobVis('column', {'a': e, 'b': t, 'op': '+'}),
          l(e + t, 4, [e + t - 10]),
          '${e + t}',
          'Add the ones first: ${e % 10} + ${t % 10} = ${e % 10 + t % 10}. '
              'That makes a new ten!',
          '$e + $t = ${e + t}',
        ),
        _Item(
          'F16',
          '$n buns on the shelf. Nana Rosa sells $rr. How many are left?',
          JobVis('column', {'a': n, 'b': rr, 'op': '−'}),
          l(n - rr, 4, [n - rr + 10]),
          '${n - rr}',
          '${n % 10} take away ${rr % 10}? Not enough ones. '
              'Swap a ten for 10 ones.',
          '$n − $rr = ${n - rr}',
        ),
        _Item(
          'F11',
          'Nana Rosa has $h boxes of 100 buns, $a trays of 10 buns and $o '
              'loose ${o == 1 ? 'bun' : 'buns'}. How many buns in all?',
          JobVis('pv', {'hundreds': h, 'tens': a, 'ones': o}),
          l(s, 4, [h * 100 + o * 10 + a]),
          '$s',
          'Hundreds, then tens, then ones.',
          '$h hundreds $a tens $o ones = $s',
        ),
      ];
    }
    if (g == 3) {
      List<int> pair() {
        final e = i(5, 9), t = i(10 - e, 9);
        return [
          i(1, 5) * 100 + i(2, 4) * 10 + e,
          i(1, 3) * 100 + i(1, 3) * 10 + t,
        ];
      }

      final p1 = pair(), p2 = pair();
      final t = p1[0], n = p1[1], rr = p2[0], ii = p2[1];
      final a = i(4, 8);
      final o =
          a * 10 + pk([2, 3, 4, 5, 6, 7, 8].where((x) => x != a).toList());
      final s = o ~/ 10, c = o % 10;
      final lo = '$s tens $c ones', u = '${s - 1} tens ${c + 10} ones';
      return [
        _Item(
          'F16',
          'Monday: $t buns. Tuesday: $n buns. How many in all?',
          JobVis('column', {'a': t, 'b': n, 'op': '+'}),
          l(t + n, 4, [t + n - 10]),
          '${t + n}',
          'Add the ones first: ${t % 10} + ${n % 10} = ${t % 10 + n % 10}. '
              'Carry the ten!',
          '$t + $n = ${t + n}',
        ),
        _Item(
          'F16',
          '$rr buns and $ii cakes. How many treats?',
          JobVis('column', {'a': rr, 'b': ii, 'op': '+'}),
          l(rr + ii, 4, [rr + ii - 10]),
          '${rr + ii}',
          'Ones first. Did they make a new ten?',
          '$rr + $ii = ${rr + ii}',
        ),
        _Item(
          'F11',
          '$o buns. Which way shows $o? Two can be right!',
          JobVis('pv', {'tens': s, 'ones': c}),
          wo([lo, '$c tens $s ones', u, '${s + 1} tens $c ones']),
          lo,
          'Count the tens and the ones. A ten can be swapped for 10 ones.',
          'Count the tens in $o, then the ones. Then swap one ten for 10 ones.',
          also: u,
        ),
      ];
    }
    // D-2026-12-24-09: no job uses multiplication, division or fractions.
    // The demo's X1 (trays × buns), X2 (sharing) and BM (trays of buns)
    // become the bakery's adding and taking away at 4th grade sizes, with
    // a missing number (F8).
    final t = i(1240, 4880), n = i(1150, 3870), rr = i(2400, 6800);
    final ii = i(1300, rr - 600), cakes = i(120, 480);
    return [
      _Item(
        'F16',
        'Monday: $t buns. Tuesday: $n buns. How many in all?',
        JobVis('column', {'a': t, 'b': n, 'op': '+'}),
        l(t + n, 4, [t + n - 10]),
        '${t + n}',
        'Add the ones first, then the tens, the hundreds and the thousands.',
        '$t + $n = ${t + n}',
      ),
      _Item(
        'F8',
        '__ + $ii = $rr',
        JobVis('bars', {
          'rows': [
            {'label': 'baked', 'value': ii},
            {'label': 'to bake', 'value': null},
          ],
          'total': rr,
        }),
        l(rr - ii, 4, [rr + ii]),
        '${rr - ii}',
        'What goes with $ii to make $rr? Take $ii away from $rr.',
        '$rr − $ii = ${rr - ii}',
      ),
      _Item(
        'BM',
        '$rr buns on the shelves. $cakes more come out of the oven. Then $ii '
            'are sold. How many now?',
        JobVis('bars', {
          'rows': [
            {'label': 'shelves', 'value': rr},
            {'label': 'oven', 'value': cakes},
            {'label': 'sold', 'value': ii},
          ],
        }),
        l(rr + cakes - ii, 4, [rr - cakes + ii, rr + cakes]),
        '${rr + cakes - ii}',
        'Two steps: $rr + $cakes first. Then take away $ii.',
        '$rr + $cakes = ${rr + cakes}, − $ii = ${rr + cakes - ii}',
      ),
    ];
  }

  /// The demo's `ns`: the F3 placeholder becomes a real item.
  _Item _fixUp(int cakes) {
    final text = 'Nana Rosa bakes $cakes cakes, then 2 more. How many?';
    final t = int.parse(RegExp(r'\d+').firstMatch(text)![0]!);
    return _Item(
      'F3',
      text,
      JobVis('objects', {
        'emoji': '🧁',
        'groups': [t, 2],
      }),
      l(t + 2, 3),
      '${t + 2}',
      'Say $t, then count on 2 more.',
      '$t, ${t + 1}, and one more. So $t + 2 = ${t + 2}',
    );
  }

  // ---- station ----------------------------------------------------------

  List<_Item> station(int g) {
    if (g == 1) {
      final e = i(6, 9), t = i(2, e - 2), n = i(4, 7), rr = i(1, 3);
      return [
        _Item(
          'F9',
          '$e boxes on the train. Raymond takes off $t. How many are left?',
          JobVis('objects', {
            'emoji': '📦',
            'groups': [e],
            'cross': t,
          }),
          l(e - t, 3),
          '${e - t}',
          _backHint(e, t),
          '$e − $t = ${e - t}',
        ),
        _Item(
          'F8',
          '__ + 10 = ${10 + n + 2}',
          JobVis('pv', {'tens': 1, 'ones': n + 2}),
          l(n + 2, 3),
          '${n + 2}',
          'Find the ten. What is left over?',
          '${10 + n + 2} − 10 = ${n + 2}',
        ),
        _Item(
          'F10',
          '$n cars. ${n - rr} have people. How many cars are empty?',
          JobVis('bars', {
            'rows': [
              {'label': 'cars', 'value': n},
              {'label': 'with people', 'value': n - rr},
            ],
          }),
          l(rr, 3),
          '$rr',
          'Look at the gap at the end of the short bar.',
          '$n − ${n - rr} = $rr',
        ),
      ];
    }
    if (g == 2) {
      var e = 0, t = 0;
      do {
        e = i(41, 92);
        t = i(14, 38);
      } while (!_borrows(e, t));
      final n = i(55, 96), rr = n - i(16, 34), ii = i(52, 95), a = i(17, 38);
      return [
        _Item(
          'F9',
          '$e people on the train. $t get off. How many are left?',
          JobVis('bond', {
            'whole': e,
            'parts': [t, null],
          }),
          l(e - t, 4),
          '${e - t}',
          '$e is the whole. $t is one part.',
          '$e − $t = ${e - t}',
        ),
        _Item(
          'F10',
          'Red train: $n seats. Blue train: $rr seats. How many more seats on '
              'the red train?',
          JobVis('bars', {
            'rows': [
              {'label': 'red', 'value': n},
              {'label': 'blue', 'value': rr},
            ],
          }),
          l(n - rr, 4, [n + rr]),
          '${n - rr}',
          _upHint(rr, n),
          '$n − $rr = ${n - rr}',
        ),
        _Item(
          'F8',
          '$ii = $a + __',
          JobVis('bond', {
            'whole': ii,
            'parts': [a, null],
          }),
          l(ii - a, 4),
          '${ii - a}',
          '$ii is the whole. ${_upHint(a, ii)}',
          '$ii − $a = ${ii - a}',
        ),
      ];
    }
    if (g == 3) {
      final e = i(352, 786);
      var t = i(117, 339);
      if (!_borrows(e, t)) t = t ~/ 10 * 10 + math.min(9, e % 10 + 3);
      final n = i(3, 6) * 100 + i(1, 9) * 10;
      final rr = i(1, 2) * 100 + i(1, 9) * 10;
      final ii = i(120, 180), a = ii + i(30, 70);
      return [
        _Item(
          'F16',
          '$e people on the train. $t get off. How many are left?',
          JobVis('column', {'a': e, 'b': t, 'op': '−'}),
          l(e - t, 4, [
            e - t + 10,
            (e % 10 - t % 10).abs() + (e ~/ 10 - t ~/ 10) * 10,
          ]),
          '${e - t}',
          '${e % 10} take away ${t % 10}? Not enough ones. '
              'Swap a ten for 10 ones.',
          '$e − $t = ${e - t}',
        ),
        _Item(
          'BM',
          'The train went $n m, then $rr m more. How far?',
          JobVis('bars', {
            'rows': [
              {'label': 'first', 'value': n},
              {'label': 'then', 'value': rr},
            ],
            'total': null,
          }),
          l(n + rr, 4, [n + rr - 100]),
          '${n + rr}',
          'Add the hundreds, then the tens.',
          '$n + $rr = ${n + rr}',
        ),
        _Item(
          'F10',
          'Monday: $ii riders. Tuesday: $a riders. How many more on Tuesday?',
          JobVis('bars', {
            'rows': [
              {'label': 'Tuesday', 'value': a},
              {'label': 'Monday', 'value': ii},
            ],
          }),
          l(a - ii, 4, [a + ii]),
          '${a - ii}',
          _upHint(ii, a),
          '$a − $ii = ${a - ii}',
        ),
      ];
    }
    final t = i(1240, 4880), n = i(350, 900), rr = i(600, 1400);
    // no × or ÷ (D-2026-12-24-09): seats taken away, and a missing number
    // at the end (F8)
    final seats = i(2400, 6800), taken = i(1150, seats - 400);
    final on = i(1200, 3900), more = i(350, 2400);
    return [
      _Item(
        'BM',
        '$t people on the train. $n get on. Then $rr get off. How many now?',
        JobVis('bars', {
          'rows': [
            {'label': 'start', 'value': t},
            {'label': 'on', 'value': n},
            {'label': 'off', 'value': rr},
          ],
        }),
        l(t + n - rr, 4, [t - n + rr, t + n]),
        '${t + n - rr}',
        'Two steps: $t + $n first. Then take away $rr.',
        '$t + $n = ${t + n}, − $rr = ${t + n - rr}',
      ),
      _Item(
        'F16',
        'The train has $seats seats. $taken are taken. How many are free?',
        JobVis('column', {'a': seats, 'b': taken, 'op': '−'}),
        l(seats - taken, 4, [seats + taken]),
        '${seats - taken}',
        'Take away the ones first. Not enough? Swap a ten for 10 ones.',
        '$seats − $taken = ${seats - taken}',
      ),
      _Item(
        'F8',
        '${on + more} = $on + __',
        JobVis('bars', {
          'rows': [
            {'label': 'on', 'value': on},
            {'label': 'more', 'value': null},
          ],
          'total': on + more,
        }),
        l(more, 4, [on + more]),
        '$more',
        'What goes with $on to make ${on + more}?',
        '${on + more} − $on = $more',
      ),
    ];
  }

  // ---- lane -------------------------------------------------------------

  List<_Item> lane(int g) {
    if (g == 1) {
      final e = i(11, 15), t = i(6, 9), n = i(12, 18);
      pk([-3, 2, 4]); // the demo draws and drops this
      return [
        _Item(
          'F15',
          'Which house number is missing?',
          JobVis('seq', {
            'icon': '🏠',
            'items': [e, e + 1, null, e + 3],
          }),
          l(e + 2, 3),
          '${e + 2}',
          'Count on by one.',
          '$e, ${e + 1}, then ${e + 1} + 1 = ${e + 2}',
        ),
        _Item(
          'F12',
          'The sign says "${_words(t)}". Which number is it?',
          JobVis('word', {'text': _words(t)}),
          wo([t, t + 1, t - 1].map((x) => '$x').toList()),
          '$t',
          'Read it out loud. Count to it on your fingers.',
          '${_words(t)} = $t',
        ),
        _doors(n),
      ];
    }
    if (g == 2) {
      final e = i(2, 20) * 2, t = i(3, 12) * 5;
      final n = i(2, 9) * 100 + i(1, 9) * 10 + i(1, 9);
      return [
        _Item(
          'F15',
          'The houses on this side go up by 2. Which number is missing?',
          JobVis('seq', {
            'icon': '🏠',
            'items': [e, e + 2, null, e + 6],
          }),
          l(e + 4, 4, [e + 3, e + 5]),
          '${e + 4}',
          'Count on by 2s.',
          '$e, ${e + 2}, then ${e + 2} + 2 = ${e + 4}',
        ),
        _Item(
          'F12',
          'The sign says "${_words(n)}". Which number is it?',
          JobVis('word', {'text': _words(n)}),
          wo(
            [
              n,
              n + 100,
              n ~/ 100 * 100 + n % 10 * 10 + n % 100 ~/ 10,
              n + 10,
            ].map((x) => '$x').toList(),
          ),
          '$n',
          'Hundreds first, then tens, then ones.',
          '${_words(n)} = $n',
        ),
        _Item(
          'F15',
          'These go up by 5. What comes next?',
          JobVis('seq', {
            'icon': '🏠',
            'items': [t, t + 5, t + 10, null],
          }),
          l(t + 15, 4, [t + 11, t + 20]),
          '${t + 15}',
          'Count on by 5s.',
          '$t, ${t + 5}, ${t + 10}, then ${t + 10} + 5 = ${t + 15}',
        ),
      ];
    }
    if (g == 3) {
      final e = i(12, 60) * 10, t = i(1, 6) * 100;
      final n = [i(310, 390), i(130, 199), i(401, 489)];
      final sorted = [...n]..sort();
      return [
        _Item(
          'F15',
          'These go up by 10. Which number is missing?',
          JobVis('seq', {
            'icon': '🏠',
            'items': [e, e + 10, null, e + 30],
          }),
          l(e + 20, 4, [e + 11, e + 200]),
          '${e + 20}',
          'Only the tens digit changes.',
          '$e, ${e + 10}, then ${e + 10} + 10 = ${e + 20}',
        ),
        _Item(
          'F13',
          'Which house number is the smallest?',
          JobVis('compare', {
            'items': [
              for (final x in n) {'who': 'House', 'n': x},
            ],
          }),
          n.map((x) => '$x').toList(),
          '${sorted[0]}',
          'Look at the hundreds first.',
          'The hundreds are ${n.map((x) => x ~/ 100).join(', ')}. '
              'Which number has the fewest?',
        ),
        _Item(
          'F15',
          'Counting back by 100. What comes next?',
          JobVis('seq', {
            'icon': '🏠',
            'items': [t + 400, t + 300, t + 200, null],
          }),
          l(t + 100, 4, [t + 190, t + 10]),
          '${t + 100}',
          'The hundreds go down by one.',
          '${t + 400}, ${t + 300}, ${t + 200}, then ${t + 200} − 100 = '
              '${t + 100}',
        ),
      ];
    }
    final t = i(10, 60) * 25, n = i(1200, 4800);
    final rr = [i(2100, 2900), i(2010, 2099), i(1900, 1999)];
    final rev = _reverse(n);
    return [
      _Item(
        'F15',
        'These go up by 25. Which number is missing?',
        JobVis('seq', {
          'icon': '🏠',
          'items': [t, t + 25, null, t + 75],
        }),
        l(t + 50, 4, [t + 30, t + 52]),
        '${t + 50}',
        '25, 50, 75, 100… like quarters.',
        '$t, ${t + 25}, then ${t + 25} + 25 = ${t + 50}',
      ),
      _Item(
        'F12',
        'The sign says "${_words(n)}". Which number is it?',
        JobVis('word', {'text': _words(n)}),
        wo(
          [
            n,
            n ~/ 1000 * 1000 + n % 100,
            n + 100,
            rev > 999 && rev != n ? rev : n + 1000,
          ].map((x) => '$x').toList(),
        ),
        '$n',
        'Thousands, then hundreds, then tens and ones.',
        '${_words(n)} = $n',
      ),
      _Item(
        'F13',
        'Which house number is the biggest?',
        JobVis('compare', {
          'items': [
            for (final x in rr) {'who': 'House', 'n': x},
          ],
        }),
        rr.map((x) => '$x').toList(),
        '${rr.reduce(math.max)}',
        'Look at the thousands first, then the hundreds.',
        'The thousands are ${rr.map((x) => x ~/ 1000).join(', ')}, the '
            'hundreds ${rr.map((x) => x % 1000 ~/ 100).join(', ')}. '
            'Which number has the most?',
      ),
    ];
  }

  /// The demo's `ds`: the door numbers, largest first.
  _Item _doors(int e) {
    final t = math.min(19, e + 1);
    final n = math.max(10, t - i(2, 4));
    final r2 = math.max(n - i(2, 4), 3);
    final shown = wo([t, n, r2]);
    final a = [t, n, r2].join(', ');
    final o = [r2, n, t].join(', ');
    final s = [n, t, r2].join(', ');
    return _Item(
      'F13',
      'Put the door numbers in order. Largest first!',
      JobVis('compare', {
        'items': [
          for (final x in shown) {'who': 'Door', 'n': x},
        ],
      }),
      wo([a, o, s]),
      a,
      'Find the largest number first. Which is next?',
      'Find the largest door number and put it first. Then the next one, '
          'and the smallest last.',
    );
  }

  // ---- market -----------------------------------------------------------

  List<_Item> market(int g) {
    if (g == 1) {
      final e = i(3, 5), t = i(2, 4), n = i(6, 9), rr = i(2, 4);
      return [
        _Item(
          'F5',
          '$e apples and $t pears in the cart. How many fruits?',
          JobVis('objects', {
            'emoji': '🍎',
            'groups': [e, t],
          }),
          l(e + t, 3),
          '${e + t}',
          '$e + $t. Count them all.',
          '$e + $t = ${e + t}',
        ),
        _Item(
          'F6',
          '$n carrots. Rosa sells $rr. How many are left?',
          JobVis('objects', {
            'emoji': '🥕',
            'groups': [n],
            'cross': rr,
          }),
          l(n - rr, 3),
          '${n - rr}',
          'Cover $rr. Count the rest.',
          '$n − $rr = ${n - rr}',
        ),
        const _Item(
          'F2',
          'Pick two baskets that make 10.',
          JobVis('bond', {
            'whole': 10,
            'parts': [null, null],
          }),
          ['3 and 7', '4 and 5', '2 and 6'],
          '3 and 7',
          'Add each pair. Which one makes 10?',
          'Add each pair: 3 + 7, 4 + 5, 2 + 6. Which one makes 10?',
        ),
      ];
    }
    if (g == 2) {
      var e = 0, t = 0;
      do {
        e = i(43, 92);
        t = i(15, 38);
      } while (!_borrows(e, t));
      final n = i(52, 95), rr = n - i(17, 34);
      return [
        _Item(
          'F6',
          '$e eggs in all. $t are brown. The rest are white. How many are '
              'white?',
          JobVis('bond', {
            'whole': e,
            'parts': [t, null],
          }),
          l(e - t, 4, [e + t]),
          '${e - t}',
          '$e is the whole. Take away the brown part.',
          '$e − $t = ${e - t}',
        ),
        _Item(
          'BM',
          'Rosa has $n beans. Bo has $rr. How many fewer does Bo have?',
          JobVis('bars', {
            'rows': [
              {'label': 'Rosa', 'value': n},
              {'label': 'Bo', 'value': rr},
            ],
          }),
          l(n - rr, 4, [n + rr]),
          '${n - rr}',
          'Find the gap between the bars.',
          '$n − $rr = ${n - rr}',
        ),
        _Item(
          'F14',
          'Rosa wants fewer than $n beans. Pick a number she could have.',
          JobVis('compare', {
            'items': [
              {'who': 'Less than', 'n': n},
            ],
          }),
          ['${n + 4}', '${n - 3}', '${n + 10}'],
          '${n - 3}',
          'Which number comes before $n?',
          'Fewer than $n comes before $n. Count back 3: $n − 3 = ${n - 3}',
          anyBelow: n,
        ),
      ];
    }
    if (g == 3) {
      final e = i(120, 260), t = i(40, 90), n = i(400, 700), rr = i(150, 280);
      final mid = e + (t / 2).round();
      return [
        _Item(
          'BM',
          'Rosa picks $e apples. Bo picks $t more than Rosa. How many does '
              'Bo pick?',
          JobVis('bars', {
            'rows': [
              {'label': 'Rosa', 'value': e},
              {'label': 'Bo', 'value': null, 'len': e + t},
            ],
          }),
          l(e + t, 4, [e - t]),
          '${e + t}',
          '"More than" means Bo’s bar is longer.',
          '$e + $t = ${e + t}',
        ),
        _Item(
          'F6',
          '$n grapes in the cart. $rr are green. How many are red?',
          JobVis('bars', {
            'rows': [
              {'label': 'green', 'value': rr},
              {'label': 'red', 'value': null},
            ],
            'total': n,
          }),
          l(n - rr, 4, [n + rr]),
          '${n - rr}',
          'The total is $n. Take away the green part.',
          '$n − $rr = ${n - rr}',
        ),
        _Item(
          'F14',
          'Pick a number between $e and ${e + t}.',
          JobVis('compare', {
            'items': [
              {'who': 'From', 'n': e},
              {'who': 'To', 'n': e + t},
            ],
          }),
          ['${e - 10}', '$mid', '${e + t + 10}'],
          '$mid',
          'Bigger than the first, smaller than the second.',
          'Halfway from $e to ${e + t}: $e + ${mid - e} = $mid',
        ),
      ];
    }
    // no × or ÷ (D-2026-12-24-09): "times as many" becomes "more than",
    // the egg boxes the part-whole the market asks at 3rd grade (F6)
    final t = i(1250, 3800), n = i(340, 980);
    final cart = i(2400, 6800), green = i(1150, cart - 400);
    return [
      _Item(
        'BM',
        'Bo has $t beans. Rosa has $n more than Bo. How many does Rosa have?',
        JobVis('bars', {
          'rows': [
            {'label': 'Bo', 'value': t},
            {'label': 'Rosa', 'value': null, 'len': t + n},
          ],
        }),
        l(t + n, 4, [t - n]),
        '${t + n}',
        '"More than" means Rosa’s bar is longer.',
        '$t + $n = ${t + n}',
      ),
      _Item(
        'F6',
        '$cart grapes in the cart. $green are green. How many are red?',
        JobVis('bars', {
          'rows': [
            {'label': 'green', 'value': green},
            {'label': 'red', 'value': null},
          ],
          'total': cart,
        }),
        l(cart - green, 4, [cart + green]),
        '${cart - green}',
        'The total is $cart. Take away the green part.',
        '$cart − $green = ${cart - green}',
      ),
      _Item(
        'F14',
        'Pick a number that is 100 less than ${t + n}.',
        JobVis('compare', {
          'items': [
            {'who': '100 less than', 'n': t + n},
          ],
        }),
        l(t + n - 100, 3, [t + n - 10, t + n + 100]),
        '${t + n - 100}',
        'Only the hundreds digit goes down by one.',
        '${t + n} − 100 = ${t + n - 100}',
      ),
    ];
  }

  // ---- queue ------------------------------------------------------------

  List<_Item> queue(int g) {
    final t = wo(_names);
    if (g == 1) {
      final e = t.sublist(0, 4);
      final n = i(1, 3), rr = i(0, 1), ii = i(11, 15), a = i(2, 4);
      return [
        _Item(
          'Q10',
          'Who is ${_ls(n + 1)} in the line to the ice-cream cart?',
          JobVis('queue', {'names': e}),
          wo(e),
          e[n],
          'Start at the front. Count 1st, 2nd, 3rd…',
          '${[for (var k = 0; k < n; k++) '${_ls(k + 1)} ${e[k]}'].join(', ')}, '
              'then who is ${_ls(n + 1)}?',
        ),
        _Item(
          'Q10',
          'Who is between ${e[rr]} and ${e[rr + 2]}?',
          JobVis('queue', {'names': e}),
          wo([e[rr + 1], e[rr], e[rr + 2]]),
          e[rr + 1],
          'Find ${e[rr]} and ${e[rr + 2]}. Who stands in the middle?',
          '${e[rr]}, ?, ${e[rr + 2]}',
        ),
        _Item(
          'Q4',
          'What number is $a more than $ii?',
          JobVis('compare', {
            'items': [
              {'who': 'Start', 'n': ii},
              {'who': 'More', 'n': a},
            ],
          }),
          l(ii + a, 3),
          '${ii + a}',
          _onHint(ii, a),
          '${[for (var k = 0; k < a - 1; k++) ii + k + 1].join(', ')}, and one '
              'more. So $ii + $a = ${ii + a}',
        ),
      ];
    }
    if (g == 2) {
      final e = t.sublist(0, 6);
      final n = i(2, 3), rr = i(2, 5), ii = i(20, 60), a = i(3, 9);
      final back = <String>[];
      for (final x in [
        e[6 - n],
        e[n - 1],
        e[5 - n],
        e.length > 7 - n ? e[7 - n] : e[0],
      ]) {
        if (!back.contains(x)) back.add(x);
      }
      return [
        _Item(
          'Q10',
          'Start at the back of the line, far from the cart. Who is ${_ls(n)}?',
          JobVis('queue', {'names': e}),
          wo(back),
          e[6 - n],
          'The back is the end far from the cart. Count from there: 1st, 2nd…',
          'From the back: ${e.reversed.take(n - 1).join(', ')}, then who?',
        ),
        _Item(
          'Q10',
          '${e[rr]} is ${_ls(rr + 1)} in the line. How many people are in '
              'front?',
          JobVis('queue', {'names': e, 'mark': rr}),
          l(rr, 3, [rr + 1]),
          '$rr',
          'Count the people before ${e[rr]}.',
          '${_ls(rr + 1)} counts ${e[rr]} too: ${rr + 1} − 1 = $rr',
        ),
        _Item(
          'Q4',
          'What number is $a more than $ii?',
          JobVis('compare', {
            'items': [
              {'who': 'Start', 'n': ii},
              {'who': 'More', 'n': a},
            ],
          }),
          l(ii + a, 4, [ii - a]),
          '${ii + a}',
          _onHint(ii, a),
          '$ii + $a = ${ii + a}',
        ),
      ];
    }
    if (g == 3) {
      final e = t.sublist(0, 5);
      final n = e.sublist(1);
      final sw = n[1];
      n[1] = n[2];
      n[2] = sw;
      final who = e[2], place = n.indexOf(who) + 1;
      final a = i(9, 14),
          o = i(3, 6),
          s = i(120, 380),
          c = pk([20, 30, 50, 100]);
      return [
        _Item(
          'Q10',
          '${e[0]} leaves. Then ${e[2]} and ${e[3]} swap. Where is $who now?',
          JobVis('queue', {'names': e, 'gone': 0}),
          [1, 2, 3, 4].map(_ls).toList(),
          _ls(place),
          'Cross out ${e[0]} first. Then swap the two.',
          'Without ${e[0]}: ${e.sublist(1).join(', ')}. Swap ${e[2]} and '
              '${e[3]}, then count from the front to $who.',
        ),
        _Item(
          'Q10',
          '$a people in line. Tom is ${_ls(o)} from the front. What place is '
              'he from the back?',
          JobVis('bars', {
            'rows': [
              {'label': 'in front', 'value': o - 1},
              {'label': 'Tom', 'value': 1},
              {'label': 'behind', 'value': a - o},
            ],
            'total': a,
          }),
          _places(a - o + 1, [a - o, o]),
          _ls(a - o + 1),
          '${a - o} people are behind Tom. Count Tom too.',
          '${a - o} + 1 = ${a - o + 1}',
        ),
        _Item(
          'Q4',
          '__ is $c more than $s.',
          JobVis('compare', {
            'items': [
              {'who': 'Start', 'n': s},
              {'who': 'More', 'n': c},
            ],
          }),
          l(s + c, 4, [s - c]),
          '${s + c}',
          'Add $c to $s.',
          '$s + $c = ${s + c}',
        ),
      ];
    }
    final n = i(20, 30), rr = i(6, 12), ii = i(24, 40), a = i(8, 15);
    final o = i(5, 9) * 100 + i(1, 9) * 10;
    return [
      _Item(
        'Q10',
        '$n people wait for the fair train. Kyle is ${_ls(rr)} from the front. '
            'How many people are behind Kyle?',
        JobVis('bars', {
          'rows': [
            {'label': 'in front', 'value': rr - 1},
            {'label': 'Kyle', 'value': 1},
            {'label': 'behind', 'value': null},
          ],
          'total': n,
        }),
        l(n - rr, 4, [n - rr + 1, n - rr - 1]),
        '${n - rr}',
        '${rr - 1} in front, then Kyle. Take $rr from $n.',
        '$n − $rr = ${n - rr}',
      ),
      _Item(
        'Q10',
        'In a line of $ii, Leo is ${_ls(a)} from the back. What place is he '
            'from the front?',
        JobVis('bars', {
          'rows': [
            {'label': 'in front', 'value': null},
            {'label': 'Leo', 'value': 1},
            {'label': 'behind', 'value': a - 1},
          ],
          'total': ii,
        }),
        _places(ii - a + 1, [ii - a, a]),
        _ls(ii - a + 1),
        '${a - 1} are behind Leo. How many are in front? Add 1 for Leo.',
        '$ii − $a = ${ii - a} in front. Add 1 for Leo.',
      ),
      _Item(
        'Q4',
        '__ is 250 less than $o.',
        JobVis('compare', {
          'items': [
            {'who': 'Start', 'n': o},
            {'who': 'Less', 'n': 250},
          ],
        }),
        l(o - 250, 4, [o + 250, o - 150]),
        '${o - 250}',
        'Take 200, then 50 more.',
        '$o − 250 = ${o - 250}',
      ),
    ];
  }

  /// The demo's `us`: the answer place and near places, as ordinals.
  List<String> _places(int e, List<int> extras) {
    final s = <int>{e};
    for (final x in [...extras, e + 1, e - 1, e + 2]) {
      if (x >= 1 && s.length < 4) s.add(x);
    }
    return (s.toList()..sort()).map(_ls).toList();
  }

  // ---- land -------------------------------------------------------------

  List<_Item> land(int g) {
    if (g == 4) return _fourthLand();
    if (g == 3) {
      final n = pk([600, 750, 900]);
      final rr = i(15, 32) * 10;
      // what is still to go never equals what went up, which the steps show
      var ii = 0;
      do {
        ii = i(12, 25) * 10;
      } while ((rr + ii) * 2 == n);
      // no × (D-2026-12-24-09): the trees are added, as the land asks at
      // 2nd grade (F16)
      final e = i(124, 468), t = i(117, 385);
      return [
        _Item(
          'F16',
          'Sam plants $e trees. Then he plants $t more. How many trees?',
          JobVis('column', {'a': e, 'b': t, 'op': '+'}),
          l(e + t, 4, [e + t - 10]),
          '${e + t}',
          'Add the ones first, then the tens, then the hundreds.',
          '$e + $t = ${e + t}',
        ),
        _Item(
          'BM',
          // Julia, 30 Dec: "How many more … do we need?", never "How much
          // is still to go?"
          'The new field needs $n m of fence. Sam puts up $rr m, then $ii m. '
              'How many more meters do we need?',
          JobVis('bars', {
            'rows': [
              {'label': 'first', 'value': rr},
              {'label': 'then', 'value': ii},
              {'label': 'to go', 'value': null},
            ],
            'total': n,
          }),
          l(n - rr - ii, 4, [n - rr, rr + ii]),
          '${n - rr - ii}',
          'Two steps: $rr + $ii first. Then take that from $n.',
          '$rr + $ii = ${rr + ii}. $n − ${rr + ii} = ${n - rr - ii}',
        ),
        _plank(3),
      ];
    }
    if (g == 2) {
      var e = 0, t = 0;
      do {
        e = i(24, 58);
        t = i(15, 39);
      } while (!_carries(e, t) || e + t > 95);
      final n = pk([60, 70, 80, 90]), rr = n - i(13, 38);
      return [
        _Item(
          'F16',
          'Sam has $e fence posts. A cart brings $t more. How many posts now?',
          JobVis('column', {'a': e, 'b': t, 'op': '+'}),
          l(e + t, 4, [e + t - 10]),
          '${e + t}',
          'Add the ones first. Ten ones make a new ten.',
          '${e % 10} + ${t % 10} = ${e % 10 + t % 10}, write ${(e + t) % 10}, '
              'carry 1 ten. ${e ~/ 10} + ${t ~/ 10} + 1 = ${(e + t) ~/ 10}. '
              'So $e + $t = ${e + t}',
        ),
        _Item(
          'F10',
          'The new fence needs $n planks. Sam has $rr. How many more does he '
              'need?',
          JobVis('bars', {
            'rows': [
              {'label': 'has', 'value': rr},
              {'label': 'more', 'value': null},
            ],
            'total': n,
          }),
          l(n - rr, 4, [n + rr, n - rr + 10]),
          '${n - rr}',
          _upHint(rr, n),
          '$n − $rr = ${n - rr}',
        ),
        _plank(2),
      ];
    }
    final e = i(3, 6), t = i(7, 9), n = i(11, 15), rr = i(2, 4);
    return [
      _Item(
        'F17',
        '$t fence posts and $e more. How many?',
        JobVis('frame', {'a': t, 'b': e, 'total': 20}),
        l(t + e, 3),
        '${t + e}',
        'Make a ten first: $t + ${10 - t} = 10.',
        '$t + $e = $t + ${10 - t} + ${e - (10 - t)} = 10 + ${e - (10 - t)} = '
            '${t + e}',
      ),
      _Item(
        'F7',
        'Sam has $n fence posts. He uses $rr. How many are left?',
        JobVis('objects', {
          'emoji': '🪵',
          'groups': [n],
          'cross': rr,
        }),
        l(n - rr, 3),
        '${n - rr}',
        _backHint(n, rr),
        '$n, ${[for (var k = 0; k < rr - 1; k++) n - k - 1].join(', ')}, and '
            'one more back. So $n − $rr = ${n - rr}',
      ),
      _plank(1),
    ];
  }

  /// The demo's `os`: the fourth-grade land round.
  List<_Item> _fourthLand() {
    final e = i(120, 350) * 10, t = i(80, 250) * 10;
    final n = e + t + i(5, 30) * 10;
    // no × (D-2026-12-24-09): the rows of trees are added (F16)
    final a = i(1240, 4880), b = i(1150, 3870);
    return [
      _Item(
        'BM',
        'The new field needs $n m of fence. Sam puts up $e m, then $t m. How '
            'many more meters do we need?',
        JobVis('bars', {
          'rows': [
            {'label': 'first', 'value': e},
            {'label': 'then', 'value': t},
            {'label': 'to go', 'value': null},
          ],
          'total': n,
        }),
        l(n - e - t, 4, [n - e, e + t]),
        '${n - e - t}',
        'Two steps: $e + $t first. Then take that from $n.',
        '$e + $t = ${e + t}. $n − ${e + t} = ${n - e - t}',
      ),
      _Item(
        'F16',
        'Sam plants $a trees last year and $b this year. How many trees?',
        JobVis('column', {'a': a, 'b': b, 'op': '+'}),
        l(a + b, 4, [a + b - 10]),
        '${a + b}',
        'Add the ones first, then the tens, the hundreds and the thousands.',
        '$a + $b = ${a + b}',
      ),
      _plank(4),
    ];
  }

  /// The demo's `ps`: planks, towers and ropes (Q11).
  _Item _plank(int g) {
    if (g == 1) {
      if (r.nextDouble() < .5) {
        final e = i(4, 9);
        return _Item(
          'Q11',
          'Sam lays planks along the new fence. The fence is __ planks long.',
          JobVis('planks', {'n': e}),
          l(e, 3),
          '$e',
          'Touch each plank and count.',
          'Count each plank once, from 1. The last number you say is how '
              'long.',
        );
      }
      final e = wo([3, 4, 5, 6, 7, 8]).sublist(0, 3);
      const t = ['red', 'blue', 'green'];
      final tall = e.reduce(math.max);
      final n = t[e.indexOf(tall)];
      return _Item(
        'Q11',
        'Which tower is the tallest?',
        JobVis('towers', {
          'items': [
            for (var k = 0; k < 3; k++) {'label': t[k], 'h': e[k]},
          ],
        }),
        t.map((x) => '$x tower').toList(),
        '$n tower',
        'They all start on the same line. Which goes up highest?',
        'Count the blocks of every tower. Which has the most?',
      );
    }
    _Item rope(int lo, int hi, int n1, int n2, String unit) {
      final a = i(lo, hi), o = a - i(n1, n2);
      return _Item(
        'Q11',
        'The red rope is $a $unit long. The blue rope is $o $unit. How much '
            'longer is the red rope?',
        JobVis('towers', {
          'items': [
            {'label': 'red', 'h': a},
            {'label': 'blue', 'h': o},
          ],
          'unit': unit,
        }),
        l(a - o, 4, [a + o, a - o + 10]),
        '${a - o}',
        'Line them up at the start. Count on from $o to $a.',
        '$a − $o = ${a - o}',
      );
    }

    // never centimetres (D-2026-12-24-07)
    return g == 2
        ? rope(52, 95, 17, 38, lengthUnit(g))
        : g == 3
        ? rope(420, 960, 135, 380, lengthUnit(g))
        : rope(2100, 8900, 650, 1900, lengthUnit(g));
  }
}

// Julia, 30 Dec: counting on or back one at a time is for small numbers.
// Past them the hint splits into tens and ones, the way she teaches it
// (39 − 19, 42 + 29).

/// Add [n] to [from].
String _onHint(int from, int n) => n <= 5 || from + n <= 20
    ? 'Start at $from. Count on $n.'
    : 'Add the tens of $n to $from first, then the ones.';

/// Take [n] from [from].
String _backHint(int from, int n) => n <= 5 && from <= 20
    ? 'Count back $n from $from.'
    : 'Take away the tens first, then the ones.';

/// How far from [lo] up to [hi].
String _upHint(int lo, int hi) => hi - lo <= 10 && hi <= 20
    ? 'Count on from $lo to $hi.'
    : 'Count on in tens from $lo, then in ones, to $hi.';
