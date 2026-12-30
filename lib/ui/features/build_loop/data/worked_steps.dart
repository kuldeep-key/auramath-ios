import '../ui/count_board.dart';

// The worked steps the design docs set (doc 3, "Worked steps" and
// "Splitting a sum"; doc 1, step 5): a sum split into short steps the
// child types, never one that repeats the question's own sum. In bands
// A–B a step missed twice is split once more, or shown as blocks to tap
// and count. The rules are the design team's worked-steps-small.mjs,
// written again here and checked against every example row in doc 3.

/// A sum a step asks for: [a] + [b], or [a] − [b].
class Sum {
  const Sum(this.a, this.b, {required this.plus});
  final int a, b;
  final bool plus;
  int get value => plus ? a + b : a - b;
  String get text =>
      '${withCommas(a)} ${plus ? '+' : '−'} ${withCommas(b)} = ?';
}

/// One piece the child taps in tap and count: a rod of ten ([ten]) or a
/// cube, at [at] in its list, and what it turns into.
typedef CountTap = ({bool ten, int at, CountState to});

/// A step's blocks (doc 3's tap and count table): what shows, and the
/// pieces to tap in order (rows of ten first, then cubes; pieces that go
/// away leave from the last one backwards).
class CountTask {
  const CountTask(this.start, this.taps);
  final CountPicture start;
  final List<CountTap> taps;

  /// The picture after the first [n] taps.
  CountPicture after(int n) {
    final tens = [...start.tens], ones = [...start.ones];
    for (final t in taps.take(n)) {
      (t.ten ? tens : ones)[t.at] = t.to;
    }
    return CountPicture(tens: tens, ones: ones);
  }
}

/// [tens] rods and [ones] cubes, the first [givenTens] and [givenOnes] of
/// them given and the rest to tap, then [emptyTens] and [emptyOnes]
/// places to fill. With [leave], the pieces to tap go away.
CountTask blocks({
  int tens = 0,
  int ones = 0,
  int? givenTens,
  int? givenOnes,
  int emptyTens = 0,
  int emptyOnes = 0,
  bool leave = false,
}) {
  final gt = givenTens ?? tens, go = givenOnes ?? ones;
  List<CountState> row(int n, int given, int empty) => [
    for (var i = 0; i < n; i++) i < given ? CountState.given : CountState.toTap,
    for (var i = 0; i < empty; i++) CountState.empty,
  ];
  Iterable<CountTap> taps(bool ten, int n, int given, int empty) {
    final mine = [for (var i = given; i < n; i++) i];
    return [
      for (final i in leave ? mine.reversed : mine)
        (ten: ten, at: i, to: leave ? CountState.gone : CountState.lit),
      for (var i = n; i < n + empty; i++) (ten: ten, at: i, to: CountState.lit),
    ];
  }

  return CountTask(
    CountPicture(
      tens: row(tens, gt, emptyTens),
      ones: row(ones, go, emptyOnes),
    ),
    [...taps(true, tens, gt, emptyTens), ...taps(false, ones, go, emptyOnes)],
  );
}

/// The blocks for a sum: [a] as blocks, then the places to fill or the
/// last ones to take away; rods of ten when a full ten is added or taken.
CountTask sumBlocks(Sum s) {
  final a = s.a, b = s.b;
  final fullTen = b > 0 && b % 10 == 0;
  if (s.plus) {
    return fullTen
        ? blocks(tens: a ~/ 10, ones: a % 10, emptyTens: b ~/ 10)
        : blocks(tens: a ~/ 10, ones: a % 10, emptyOnes: b);
  }
  if (fullTen) {
    return blocks(
      tens: a ~/ 10,
      ones: a % 10,
      givenTens: a ~/ 10 - b ~/ 10,
      leave: true,
    );
  }
  // not enough loose cubes: a ten is opened, so all of [a] is cubes
  return a % 10 >= b
      ? blocks(tens: a ~/ 10, ones: a % 10, givenOnes: a % 10 - b, leave: true)
      : blocks(ones: a, givenOnes: a - b, leave: true);
}

/// One line of the worked steps: [answer] is what the child types (none:
/// "Next step"); [sum] a sum it asks, which bands A–B may split; [count]
/// its blocks; [smaller] once it came from a split (never split again).
class WorkStep {
  const WorkStep(
    this.text, {
    this.answer,
    this.sum,
    this.count,
    this.smaller = false,
  });
  final String text;
  final int? answer;
  final Sum? sum;
  final CountTask? count;
  final bool smaller;

  /// The step once typed: the number in place of its "?".
  String get done {
    final v = answer;
    if (v == null) return text;
    return text.endsWith('= ?')
        ? '${text.substring(0, text.length - 1)}${withCommas(v)}'
        : '$text ${withCommas(v)}';
  }
}

/// A number as the steps show it: a comma from 1,000 (doc 3).
String withCommas(int v) {
  final s = '${v.abs()}';
  final out = StringBuffer(v < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
    out.write(s[i]);
  }
  return '$out';
}

String _tens(int t) => '$t ${t == 1 ? 'ten' : 'tens'}';

WorkStep _ask(String text, int answer, CountTask count, bool smaller) =>
    WorkStep(text, answer: answer, count: count, smaller: smaller);

WorkStep _sum(String lead, Sum s, bool smaller) => WorkStep(
  lead.isEmpty ? s.text : '$lead ${s.text}',
  answer: s.value,
  sum: s,
  count: sumBlocks(s),
  smaller: smaller,
);

/// "What number comes just after [from]?", [times] over.
List<WorkStep> _after(int from, int times, bool smaller) => [
  for (var k = 0; k < times; k++)
    _ask(
      'What number comes just after ${from + k}?',
      from + k + 1,
      blocks(ones: from + k, emptyOnes: 1),
      smaller,
    ),
];

/// "[t] tens and [o] ones make what number?"
WorkStep _tensAndOnes(int t, int o, bool smaller) => _ask(
  o == 0
      ? '${_tens(t)} make what number?'
      : '${_tens(t)} and $o ${o == 1 ? 'one' : 'ones'} make what number?',
  t * 10 + o,
  blocks(tens: t, ones: o, givenTens: 0, givenOnes: 0),
  smaller,
);

/// Bands A–B: [s] in smaller steps, by the first row of doc 3's tables
/// that fits (the bigger number first when adding). [gap]: a CE question,
/// where "3 or fewer are left" always applies. Empty for a sum with
/// nothing to split (adding 0, or a sum that is 0).
List<WorkStep> smallSteps(Sum s, {bool gap = false, bool smaller = false}) {
  final m = smaller;
  if (s.plus) {
    final x = s.a >= s.b ? s.a : s.b, y = s.a >= s.b ? s.b : s.a;
    if (y == 0) return const [];
    final xo = x % 10, yo = y % 10;
    if (y >= 11 && yo != 0) {
      final t = y - yo;
      return [
        _sum('Add the tens first.', Sum(x, t, plus: true), m),
        _sum('Now the ones.', Sum(x + t, yo, plus: true), m),
      ];
    }
    if (yo == 0) {
      final t = x ~/ 10, k = y ~/ 10;
      return [
        _ask(
          '$x has ${_tens(t)}. Add $k more ${k == 1 ? 'ten' : 'tens'}. '
          'How many tens now?',
          t + k,
          blocks(tens: t, givenTens: 0, emptyTens: k),
          m,
        ),
        _tensAndOnes(t + k, xo, m),
      ];
    }
    if (xo + y > 10) {
      final ten = x - xo + 10, up = ten - x;
      return [
        _ask(
          'Make a ten first. How many more from $x to $ten?',
          up,
          blocks(tens: x ~/ 10, ones: xo, emptyOnes: up),
          m,
        ),
        _ask(
          '$y is $up and how many more?',
          y - up,
          blocks(ones: y, givenOnes: up),
          m,
        ),
        _sum('', Sum(ten, y - up, plus: true), m),
      ];
    }
    if (y <= 3) return _after(x, y, m);
    if (x > 10 && xo > 0) {
      return [
        _sum('Add the ones first.', Sum(xo, y, plus: true), m),
        _sum('Now put the tens back.', Sum(x - xo, xo + y, plus: true), m),
      ];
    }
    if (xo == 0) {
      return [
        _ask(
          'How many tens are in $x?',
          x ~/ 10,
          blocks(tens: x ~/ 10, givenTens: 0),
          m,
        ),
        _tensAndOnes(x ~/ 10, y, m),
      ];
    }
    final h = y ~/ 2;
    return [
      _ask(
        'Start at $x. Count on $h. Where are you?',
        x + h,
        blocks(tens: x ~/ 10, ones: xo, emptyOnes: h),
        m,
      ),
      _ask(
        'Count on ${y - h} more from ${x + h}. Where are you now?',
        x + y,
        blocks(tens: (x + h) ~/ 10, ones: (x + h) % 10, emptyOnes: y - h),
        m,
      ),
    ];
  }
  final x = s.a, y = s.b, left = x - y;
  if (left <= 0 || y == 0) return const [];
  final xo = x % 10, yo = y % 10;
  if (left <= 3 && (gap || y > 3)) {
    return [
      ..._after(y, left, m),
      _ask(
        'You went from $y to $x. How many steps was that?',
        left,
        blocks(ones: x, givenOnes: y),
        m,
      ),
    ];
  }
  if (y >= 11 && yo != 0) {
    final t = y - yo;
    return [
      _sum('Take away the tens first.', Sum(x, t, plus: false), m),
      _sum('Now the ones.', Sum(x - t, yo, plus: false), m),
    ];
  }
  if (yo == 0 && left < 10) {
    return [
      _ask(
        '$x is ${_tens(y ~/ 10)} and how many ones?',
        left,
        blocks(tens: y ~/ 10, ones: left, givenOnes: 0),
        m,
      ),
    ];
  }
  if (yo == 0) {
    final t = x ~/ 10, k = y ~/ 10;
    return [
      _ask(
        '$x has ${_tens(t)}. Take away ${_tens(k)}. How many tens are left?',
        t - k,
        blocks(tens: t - k, givenTens: 0),
        m,
      ),
      _tensAndOnes(t - k, xo, m),
    ];
  }
  if (x > 10 && xo > 0 && y > xo) {
    return [
      _sum('Go back to the ten first.', Sum(x, xo, plus: false), m),
      _ask(
        '$y is $xo and how many more?',
        y - xo,
        blocks(ones: y, givenOnes: xo),
        m,
      ),
      _sum('', Sum(x - xo, y - xo, plus: false), m),
    ];
  }
  if (y <= 3) {
    return [
      for (var k = 0; k < y; k++)
        _ask(
          'What number comes just before ${x - k}?',
          x - k - 1,
          blocks(ones: x - k, givenOnes: x - k - 1, leave: true),
          m,
        ),
    ];
  }
  if (x > 10 && xo == 0) {
    return [
      _sum('Open one ten.', Sum(10, y, plus: false), m),
      _sum('Put the other tens back.', Sum(x - 10, 10 - y, plus: true), m),
    ];
  }
  // all the ones taken (18 − 8) would leave a step of "+ 0": counted back
  if (x > 10 && xo > y) {
    return [
      _sum('Take away the ones first.', Sum(xo, y, plus: false), m),
      _sum('Now put the tens back.', Sum(x - xo, xo - y, plus: true), m),
    ];
  }
  final h = y ~/ 2;
  return [
    _ask(
      'Start at $x. Count back $h. Where are you?',
      x - h,
      blocks(ones: x, givenOnes: x - h, leave: true),
      m,
    ),
    _ask(
      'Count back ${y - h} more from ${x - h}. Where are you now?',
      left,
      blocks(ones: x - h, givenOnes: left, leave: true),
      m,
    ),
  ];
}

/// Bands C–D (doc 3, "Splitting a sum in Grades 3 and 4"): a second
/// number of 10 or less goes through the next ten (Julia's feedback,
/// 29 Dec: no counting on or back with big numbers); else a place at a
/// time, thousands to ones, skipping a place that is 0, with "Start at …"
/// first when taking away. The second number is the smaller one when
/// adding.
List<WorkStep> placeSteps(Sum s) {
  final x = s.plus && s.b > s.a ? s.b : s.a;
  final y = s.plus && s.b > s.a ? s.a : s.b;
  final op = s.plus ? '+' : '−';
  if (y <= 10) return _nearSteps(x, y, plus: s.plus);
  final out = <WorkStep>[if (!s.plus) WorkStep('Start at ${withCommas(x)}.')];
  var at = x;
  for (final place in [1000, 100, 10, 1]) {
    final p = place == 1000
        ? y ~/ 1000 * 1000
        : y % (place * 10) ~/ place * place;
    if (p == 0) continue;
    final t = Sum(at, p, plus: s.plus);
    out.add(
      WorkStep(
        '${withCommas(at)} $op ${withCommas(p)} = ?',
        answer: t.value,
        sum: t,
      ),
    );
    at = t.value;
  }
  return out;
}

/// [x] ± a [y] of 10 or less, a ten at a time: one ten added or taken
/// whole; else to the next ten first when [y] goes past it, then the
/// rest; else the ones in one step.
List<WorkStep> _nearSteps(int x, int y, {required bool plus}) {
  WorkStep step(String lead, int a, int b) {
    final t = Sum(a, b, plus: plus);
    return WorkStep('$lead ${t.text}', answer: t.value, sum: t);
  }

  if (y == 10) {
    return [step(plus ? 'Add one ten.' : 'Take away one ten.', x, 10)];
  }
  final xo = x % 10;
  if (plus) {
    final up = 10 - xo;
    if (xo > 0 && up < y) {
      return [
        step('Make the next ten first.', x, up),
        step('Now add the rest.', x + up, y - up),
      ];
    }
    return [step('Add the ones.', x, y)];
  }
  if (xo > 0 && y > xo && x > 10) {
    return [
      step('Go back to the ten first.', x, xo),
      step('Now take away the rest.', x - xo, y - xo),
    ];
  }
  return [step('Take away the ones.', x, y)];
}

/// The words Bramble says with each tap while counting aloud (doc 9,
/// "Counting aloud"): from 1, rows first and then cubes from 1 again,
/// "and…?" in place of each group's last number; a group of one says
/// nothing; and none at all if a number said would be [answer]. Empty
/// words say nothing.
List<String> countWords(CountTask t, int answer) {
  final tens = t.taps.where((p) => p.ten).length;
  final ones = t.taps.length - tens;
  final said = [
    for (var k = 1; k < tens; k++) k,
    for (var k = 1; k < ones; k++) k,
  ];
  if (said.contains(answer)) return List.filled(t.taps.length, '');
  List<String> group(int g) =>
      g <= 1 ? List.filled(g, '') : [for (var k = 1; k < g; k++) '$k', 'and…?'];
  return [...group(tens), ...group(ones)];
}
