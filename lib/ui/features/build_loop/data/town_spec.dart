import 'dart:math' as math;

import 'town_content.dart';
import 'town_skill.dart';

// Question spec v0.6 in the town, each part behind its own server flag.
// All off (the default) is the town as the v5 demo has it, so a server
// that sends none of these flags changes nothing.

class TownSpec {
  const TownSpec({
    this.answerCards = false,
    this.blockBars = false,
    this.methodCheck = false,
    this.variety = false,
    this.helpOrder = false,
    this.bankChecks = false,
    this.sideLessons = false,
    this.newActions = false,
    this.jobPictures = false,
    this.newActivities = false,
    this.lanterns = false,
    this.scrapbook = false,
    this.siteChecks = false,
    this.trickyOne = false,
  });

  /// From the server's flags ([on] answers one by name).
  factory TownSpec.fromFlags(bool Function(String) on) => TownSpec(
    answerCards: on('answer_cards'),
    blockBars: on('block_bars'),
    methodCheck: on('method_check'),
    variety: on('variety_rules'),
    helpOrder: on('help_order'),
    bankChecks: on('bank_checks'),
    sideLessons: on('side_lessons'),
    newActions: on('new_actions'),
    jobPictures: on('job_pictures'),
    newActivities: on('new_activities'),
    lanterns: on('lanterns'),
    scrapbook: on('scrapbook'),
    siteChecks: on('site_checks'),
    trickyOne: on('tricky_one'),
  );

  /// QST-11: band A shows 3 cards and band B 4, the wrong ones from the
  /// problem's mistakes, in random order; bands C–D get the spec's pad;
  /// in bands A–B, moving up also needs 5 right first tries in a row.
  final bool answerCards;

  /// QST-09: bands A–B draw the bars as blocks (cubes, rods of ten).
  final bool blockBars;

  /// QST-12: after "I just knew it", one tap: "Which sum did you do?".
  final bool methodCheck;

  /// QST-27: a piece that comes again comes with new numbers. (The town's
  /// builds fix each piece's story and structure, so the other variety
  /// rules, which choose among templates, don't apply to them.)
  final bool variety;

  /// QST-16: after a wrong answer, the help in 6.6.2's order (near miss,
  /// reflection, hints, worked example of a smaller twin, then a twin).
  final bool helpOrder;

  /// QST-22: every build story is checked before it is served.
  final bool bankChecks;

  /// QST-18: a renaming slip steps back to its side lesson (tap and
  /// count), then returns to the same piece. Works with [helpOrder].
  final bool sideLessons;

  /// QST-28: "True or false?" and "Which question fits this bar?" after
  /// a clean build piece, in bands C–D once its kind is secure.
  final bool newActions;

  /// QST-07/10/31: job rounds are the farm valley demo's items (formats
  /// F1–F17), each with its drawn picture and answer cards.
  final bool jobPictures;

  /// QST-19: a puzzle job with 6.8's new activity types (decoy number,
  /// a number it doesn't need, more than one right answer, three addends,
  /// missing digits, two ways, a story from a sum).
  final bool newActivities;

  /// Handoff 2 and 4: lanterns, their weekly festival and the Three
  /// Lanterns trophy sit behind a switch that starts off ("Do lanterns
  /// stay?" is open for Apoorv; the mayor card he approved has none).
  final bool lanterns;

  /// Handoff 6: My Scrapbook is not in version one's feature list ("ask
  /// before building it"), so the mayor card leaves it out unless on.
  final bool scrapbook;

  /// Site checks, a short extra question between pieces: the design docs
  /// leave them out (doc 1, open for Apoorv), so they wait behind a switch
  /// that starts off.
  final bool siteChecks;

  /// Design docs 3, 4, 6 and 9: after a building with no miss, a "Tricky
  /// one" bubble waits over it: one harder question (point 9), if the
  /// child wants it (Proposed in the docs; r53 asks at once).
  final bool trickyOne;
}

/// The "Tricky one"'s band (point 9, D-2026-12-24-10): below the school
/// [grade], one band up from [playing]; at it, the grade's own band (the
/// caller serves a harder question there), from 2nd grade up, with
/// [kindergarten] (its next grade up is band A) and 5th grade (band D);
/// null for 1st grade at its grade. Never above the grade.
String? trickyBand(String playing, String grade, {bool kindergarten = false}) {
  final p = bandOrder.indexOf(playing);
  if (p < bandOrder.indexOf(grade)) return bandOrder[p + 1];
  return grade == bandOrder.first && !kindergarten ? null : grade;
}

/// The worked steps after a missed "Tricky one" (doc 3): the answer is
/// never shown, so the last step, which says it, is left out, and a sum
/// ends in "?" where its answer would be.
List<String> trickySteps(List<String> steps, int answer) => [
  for (final s in steps.take(steps.length - 1))
    s.replaceAll(RegExp('= $answer\\b'), '= ?'),
];

/// The worked steps a job round shows after a second miss: never the
/// answer (points 7 and 15). The last step, which says it, is left for the
/// child to type; a one-step sum ends in "= ?" instead.
List<String> shownSteps(List<String> steps, int answer) {
  final s = trickySteps(steps, answer);
  return s.isNotEmpty
      ? s
      : [steps.first.replaceAll(RegExp('= $answer\\b'), '= ?')];
}

/// How many answer cards a band shows (6.7.1): 3 in A, 4 in B.
int cardCount(String band) => band == 'A' ? 3 : 4;

/// The answer cards by the spec (6.7.1): [answer] and, as the wrong cards,
/// the values of the problem's [mistakes] in their priority order, never
/// the answer, never twice, never below 1; shown in random order. Null
/// when the mistakes don't give enough distinct cards for [band] (the
/// spec doesn't serve such a problem; the caller keeps its own cards).
List<int>? mistakeCards(
  int answer,
  List<int> mistakes,
  String band,
  math.Random random,
) {
  final wrong = <int>[];
  for (final m in mistakes) {
    if (m >= 1 && m != answer && !wrong.contains(m)) wrong.add(m);
  }
  final n = cardCount(band);
  if (wrong.length < n - 1) return null;
  return [answer, ...wrong.take(n - 1)]..shuffle(random);
}

/// Pad keys at least 1.5 × 1.5 cm (6.7.1: about 90–96 pt on the device).
const padKeyMin = 92.0;

/// The most digits the pad takes: one more than the biggest answer's
/// (6.7.1).
int padDigitsFor(int biggest) => '${biggest.abs()}'.length + 1;

/// One card on "Which sum did you do?" (QST-12): a number sentence and
/// whether it fits the problem's model.
typedef SumCard = ({String text, bool fits});

/// The sum cards for a part-whole problem (the mayor's house), after "I
/// just knew it" (6.7.2): two in bands A–B, three in C–D, every one that
/// fits the model counting as right, and one that doesn't (the parts'
/// difference) so the check tells a method from a lucky number. In
/// [random] order. Null for a problem of another family.
List<SumCard>? partWholeSums(Problem e, math.Random random) {
  if (e.family != 'PW' || e.parts.length < 2) return null;
  final a = e.parts[0].value, b = e.parts[1].value;
  final big = math.max(a, b), small = math.min(a, b);
  final cards = <SumCard>[
    (text: '$a + $b = □', fits: true),
    if (!(e.band == 'A' || e.band == 'B')) (text: '□ − $a = $b', fits: true),
    (text: '$big − $small = □', fits: false),
  ];
  return cards..shuffle(random);
}

/// A near miss (6.6.1, "transposition"): the answer's digits swapped,
/// as 97 for 79. Wherever the pad checks a number in the town it hears
/// [nearMissLine] and is not a math mistake: no miss, no help step, not
/// logged (D-2026-12-24-06).
bool isNearMiss(int given, int answer) {
  if (given == answer || answer < 10) return false;
  return '$given' == '$answer'.split('').reversed.join();
}

/// What a near miss hears.
const nearMissLine = 'Check your sum again.';

/// QST-05: a twin of [u] (6.6.3): the same piece, so the same structure,
/// with new numbers and at most one twist. The twist tried is "the bigger
/// number second": a set whose first number is smaller than its second
/// when [u]'s was bigger (or the other way); otherwise new numbers only.
/// Null when the piece has no other set in [band].
Problem? twinOf(Problem u, String band, math.Random random) {
  final sets = u.def
      .band(band)
      .sets
      .where((s) => !_same(s, u.slots))
      .where((s) => !s.values.contains(answerFor(u.family, s)))
      .toList();
  if (sets.isEmpty) return null;
  bool bigFirst(Map<String, int> s) =>
      s['a'] != null && s['b'] != null && s['a']! > s['b']!;
  final twisted = sets.where((s) => bigFirst(s) != bigFirst(u.slots)).toList();
  final pool = twisted.isNotEmpty ? twisted : sets;
  return Problem(u.def, band, pool[random.nextInt(pool.length)]);
}

bool _same(Map<String, int> a, Map<String, int> b) =>
    a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
