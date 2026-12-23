import 'dart:math' as math;

import 'town_content.dart';

// QST-15: every family's mistake list, as content values (6.6.1): each
// mistake's skill-map type, a plain name, the value it gives for this
// problem, and its help, a reflection question that points at the bars and
// never says the answer. The lines are Key-drafted from 6.6.1's examples,
// for Julia's check (CON-09). A near miss (swapped digits) is
// "transposition" for every family: "Check your sum again" (isNearMiss).

class Mistake {
  const Mistake(this.type, this.name, this.value, this.help);

  /// The skill map's error type (6.6.1), e.g. gave_known_amount.
  final String type;

  /// What the child did, in plain words.
  final String name;

  /// The answer this mistake gives on this problem.
  final int value;

  /// The reflection question for it.
  final String help;
}

String _the(String s) => RegExp(r'^(all|both|the) ').hasMatch(s) ? s : 'the $s';

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// The renaming slips (6.6.1), whose help is a side lesson (QST-18), not
/// a question.
const renamingSlips = {
  'sub_smaller_from_larger',
  'renaming_tens_not_reduced',
  'carry_dropped',
};

List<int> _digits(int n, int places) => [
  for (var p = 0; p < places; p++) (n ~/ math.pow(10, p).toInt()) % 10,
];

int _fromDigits(List<int> d) {
  var n = 0;
  for (var p = d.length - 1; p >= 0; p--) {
    n = n * 10 + d[p];
  }
  return n;
}

/// The slips of taking [y] from [x] where a place needs renaming: the
/// smaller digit taken from the bigger in each column, and a ten opened
/// for the ones without the tens going down. Empty when nothing renames.
List<Mistake> takeAwaySlips(int x, int y) {
  if (y >= x) return const [];
  final places = '$x'.length;
  final dx = _digits(x, places), dy = _digits(y, places);
  if (![for (var p = 0; p < places; p++) dx[p] < dy[p]].contains(true)) {
    return const [];
  }
  return [
    Mistake(
      'sub_smaller_from_larger',
      'Took the smaller digit from the bigger in each column',
      _fromDigits([for (var p = 0; p < places; p++) (dx[p] - dy[p]).abs()]),
      '',
    ),
    if (dx[0] < dy[0])
      Mistake(
        'renaming_tens_not_reduced',
        'Renamed but didn’t take one off the tens',
        x - y + 10,
        '',
      ),
  ];
}

/// The slip of adding [x] and [y] where a place makes ten or more: the
/// renamed ten dropped.
List<Mistake> addSlips(int x, int y) {
  final places = math.max('$x'.length, '$y'.length);
  final dx = _digits(x, places), dy = _digits(y, places);
  if (![for (var p = 0; p < places; p++) dx[p] + dy[p] >= 10].contains(true)) {
    return const [];
  }
  return [
    Mistake(
      'carry_dropped',
      'Dropped the renamed ten when adding',
      _fromDigits([for (var p = 0; p < places; p++) (dx[p] + dy[p]) % 10]),
      '',
    ),
  ];
}

/// [e]'s renaming slips, if its sum renames.
List<Mistake> renamingSlipsFor(Problem e) {
  final r = e.slots;
  return switch (e.family) {
    'PM' => takeAwaySlips(r['w'] ?? r['whole']!, r['a']!),
    'CMl' => takeAwaySlips(r['a']!, r['d']!),
    'CE' => takeAwaySlips(r['a']!, r['b']!),
    'CMm' => addSlips(r['a']!, r['d']!),
    'PW' => addSlips(r['a']!, r['b']!),
    _ => const [],
  };
}

/// [e]'s mistakes, in the priority its cards take them.
List<Mistake> mistakesFor(Problem e) {
  final r = e.slots, b = e.bars;
  switch (e.family) {
    case 'PM':
      final w = r['w'] ?? r['whole']!, pa = r['a']!;
      final miss = b['missing'] ?? b['b'] ?? 'missing part';
      final wl = b['w'] ?? b['whole'] ?? 'whole';
      final part = b['a'] ?? 'part';
      return [
        Mistake(
          'operation_reversed',
          'Added the part to the whole instead of taking it away',
          w + pa,
          'Is ${_the(miss)} bigger or smaller than ${_the(wl)}?',
        ),
        Mistake(
          'gave_known_amount',
          'Gave the whole',
          w,
          '${_cap(_the(wl))} is the whole. Which part are we finding?',
        ),
        Mistake(
          'gave_known_amount',
          'Gave the part that is known',
          pa,
          'That’s ${_the(part)}. Which part are we finding?',
        ),
      ];
    case 'CMm':
    case 'CMl':
      final pa = r['a']!, d = r['d']!;
      final plus = e.family == 'CMm';
      final u = b['b'] ?? '', ref = b['a'] ?? '';
      return [
        Mistake(
          plus ? 'operation_reversed' : 'keyword_strategy',
          'Followed the word, not the bars',
          plus ? pa - d : pa + d,
          'Which bar are we finding? Is it longer or shorter?',
        ),
        Mistake(
          'gave_known_amount',
          'Gave the amount that is known',
          pa,
          'That’s ${_the(ref)}. Which one does the question ask about?',
        ),
        Mistake(
          'difference_as_amount',
          'Gave the difference as the answer',
          d,
          'Is $d ${_the(u)}, or how much ${plus ? 'more' : 'less'} it is?',
        ),
      ];
    case 'CE':
      final pa = r['a']!, pb = r['b']!;
      final big = b['a'] ?? '', small = b['b'] ?? '';
      return [
        Mistake(
          'added_for_difference',
          'Added the two amounts to find the difference',
          pa + pb,
          'Are we finding both together, or how much more '
              '${_the(small)} needs?',
        ),
        Mistake(
          'gave_known_amount',
          'Gave the bigger amount',
          pa,
          'That’s ${_the(big)}. How much does ${_the(small)} still need?',
        ),
        Mistake(
          'gave_known_amount',
          'Gave the smaller amount',
          pb,
          'That’s ${_the(small)}. How much more does it need?',
        ),
      ];
    case 'CTm':
    case 'CTl':
      final pa = r['a']!, d = r['d']!;
      final plus = e.family == 'CTm';
      final u = plus ? pa + d : pa - d;
      final first = b['a'] ?? '', second = b['b'] ?? '';
      return [
        Mistake(
          'answered_wrong_question',
          'Gave the other amount as the total',
          u,
          'That’s ${_the(second)}. The question asks for both together.',
        ),
        if (!plus)
          Mistake(
            'operation_reversed',
            'Added the difference instead of taking it away',
            pa + d,
            'Is ${_the(second)} more or less than ${_the(first)}?',
          ),
      ];
    default: // PW: the whole from two parts
      final pa = r['a']!, pb = r['b']!;
      final wl = b['whole'] ?? 'whole';
      final big = math.max(pa, pb);
      final bigPart = (pa >= pb ? b['a'] : b['b']) ?? 'part';
      return [
        Mistake(
          'operation_reversed',
          'Took one part from the other instead of putting them together',
          (pa - pb).abs(),
          'Do the two parts together make ${_the(wl)}? Is it bigger or '
              'smaller than each part?',
        ),
        Mistake(
          'part_whole_swapped',
          'Answered with a part instead of the whole',
          big,
          'That’s ${_the(bigPart)}. ${_cap(_the(wl))} is both parts '
              'together.',
        ),
      ];
  }
}

/// The mistake [given] shows on [e], if it is on the list: its family's
/// own mistakes first, then a renaming slip.
Mistake? diagnose(Problem e, int given) {
  if (given == e.answer) return null;
  for (final m in [...mistakesFor(e), ...renamingSlipsFor(e)]) {
    if (m.value == given && m.value != e.answer) return m;
  }
  return null;
}
