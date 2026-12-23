import 'dart:math' as math;

import '../ui/count_board.dart';

// QST-18: the side lessons a renaming slip steps back to (6.6.4), on the
// farm valley kit's tap and count picture. Each step's picture is drawn
// from the same numbers its answer is checked against (QST-31), and a
// lesson uses its own numbers, never the child's problem's, so no step
// gives that answer away. Lines are Key-drafted in Julia's way (her
// regrouping drawing; make ten with a bond split, E10), for her check.

/// The skills a side lesson teaches (6.6.4).
const takeAwayRenaming = 'taking-away-with-renaming';
const addRenaming = 'adding-with-renaming';

class SideStep {
  const SideStep(this.prompt, this.picture, this.answer);
  final String prompt;
  final CountPicture picture;
  final int answer;
}

class SideLesson {
  const SideLesson(this.skill, this.title, this.steps);
  final String skill, title;
  final List<SideStep> steps;
}

List<CountState> _row(Map<CountState, int> counts) => [
  for (final e in counts.entries) ...List.filled(e.value, e.key),
];

/// Taking away with renaming, on [a] − [b] (both two-digit, the ones of
/// [a] fewer than the ones of [b]): open a ten into ten ones, take the
/// ones, take the tens, read what is left.
SideLesson takingAway(int a, int b) {
  final at = a ~/ 10, ao = a % 10, bt = b ~/ 10, bo = b % 10;
  final ones = ao + 10, leftOnes = ones - bo, leftTens = at - 1 - bt;
  const g = CountState.given;
  return SideLesson(takeAwayRenaming, 'Taking away with renaming', [
    SideStep('$a is how many tens?', CountPicture.of(at, ao), at),
    SideStep(
      'We can’t take $bo ones from $ao. Open a ten into 10 ones. How many '
      'ones now?',
      CountPicture(
        tens: List.filled(at - 1, g),
        ones: _row({CountState.lit: 10, g: ao}),
      ),
      ones,
    ),
    SideStep(
      'Take away $bo ones. How many ones are left?',
      CountPicture(
        tens: List.filled(at - 1, g),
        ones: _row({CountState.gone: bo, g: leftOnes}),
      ),
      leftOnes,
    ),
    SideStep(
      'Take away $bt ${bt == 1 ? 'ten' : 'tens'}. How many tens are left?',
      CountPicture(
        tens: _row({CountState.gone: bt, g: leftTens}),
        ones: List.filled(leftOnes, g),
      ),
      leftTens,
    ),
    SideStep(
      '$leftTens ${leftTens == 1 ? 'ten' : 'tens'} and $leftOnes ones make '
      'what number?',
      CountPicture.of(leftTens, leftOnes, CountState.lit),
      a - b,
    ),
  ]);
}

/// Adding with renaming, on [a] + [b] (two-digit, the ones making ten or
/// more): add the ones, make a ten from them, add the tens, read it.
SideLesson addingMakeTen(int a, int b) {
  final at = a ~/ 10, ao = a % 10, bt = b ~/ 10, bo = b % 10;
  final ones = ao + bo, left = ones - 10, tens = at + bt + 1;
  const g = CountState.given, t = CountState.toTap;
  return SideLesson(addRenaming, 'Adding with renaming', [
    SideStep(
      '$ao ones and $bo ones. How many ones?',
      CountPicture(
        tens: [...List.filled(at, g), ...List.filled(bt, t)],
        ones: _row({g: ao, t: bo}),
      ),
      ones,
    ),
    SideStep(
      'Make a ten from $ones ones. How many ones are left over?',
      CountPicture(
        tens: [...List.filled(at + bt, g)],
        ones: _row({CountState.lit: 10, g: left}),
      ),
      left,
    ),
    SideStep(
      '$at tens, $bt tens and the new ten. How many tens?',
      CountPicture(
        tens: [...List.filled(at + bt, g), CountState.lit],
        ones: List.filled(left, g),
      ),
      tens,
    ),
    SideStep(
      '$tens tens and $left ones make what number?',
      CountPicture.of(tens, left, CountState.lit),
      a + b,
    ),
  ]);
}

/// A side lesson for [skill] with its own numbers (two-digit, with one
/// renaming), from [random].
SideLesson sideLessonFor(String skill, math.Random random) {
  int pick(int lo, int hi) => lo + random.nextInt(hi - lo + 1);
  if (skill == addRenaming) {
    final ao = pick(5, 9), bo = pick(10 - ao, 9);
    final at = pick(1, 5), bt = pick(1, 8 - at);
    return addingMakeTen(at * 10 + ao, bt * 10 + bo);
  }
  final ao = pick(0, 7), bo = pick(ao + 1, 9);
  final at = pick(3, 9), bt = pick(1, at - 2);
  return takingAway(at * 10 + ao, bt * 10 + bo);
}

/// Four answer cards for a side step: the answer and near numbers.
List<int> sideCards(int answer, math.Random random) {
  final out = <int>{answer};
  for (final d in [1, -1, 10, -10, 2, -2]) {
    if (out.length >= 4) break;
    if (answer + d >= 0) out.add(answer + d);
  }
  return out.toList()..shuffle(random);
}
