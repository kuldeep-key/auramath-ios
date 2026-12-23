import 'dart:math' as math;

import 'town_jobs.dart';

// QST-20 and QST-21 as rules on the town's day. Neither is wired into the
// day yet: the day's plan and the Beat Your Best round are the journey
// spec's, and the town's day (the v5 demo's jobs) doesn't meet QST-20
// today (see the test). These are the checks and the logic to build on.

/// QST-20: of a day's stops after the fixed ones (the first day's basket,
/// the board pick, the Morning Post or Beat Your Best), how many must be
/// word problems with a model: two thirds, rounded up.
int wordProblemsNeeded(int chosen) => (chosen * 2 / 3).ceil();

/// The town's jobs on [day] that count for QST-20: the fixed post round
/// left out. A build is a word problem with a model; a round is not.
({int chosen, int withModel}) dayMix(int day) {
  final jobs = jobsForDay(day).where((j) => j.id != 'post').toList();
  return (chosen: jobs.length, withModel: jobs.where((j) => j.build).length);
}

/// Whether [day]'s jobs meet QST-20 (the 15-minute first day for bands
/// B–D is excepted by the caller).
bool dayMeetsTwoThirds(int day) {
  final m = dayMix(day);
  return m.withModel >= wordProblemsNeeded(m.chosen);
}

// ── QST-21: Beat Your Best (6.9) ──

/// One answer to a fact: right first try without help, how long it took,
/// and the session (day) it was in.
typedef FactAnswer = ({bool clean, int ms, String day});

/// Response times by band under which a right answer is recall, not
/// counting (6.9: content values, never shown). Key's provisional values
/// for Julia's check.
const recallMs = {'A': 8000, 'B': 6000, 'C': 5000, 'D': 4000};

/// A fact is secure: right first try without help, within the band's
/// time, on each of its last 3 appearances, over at least 2 sessions.
/// [screenReader]: the time isn't checked (11.4).
bool factSecure(
  List<FactAnswer> answers,
  String band, {
  bool screenReader = false,
}) {
  if (answers.length < 3) return false;
  final last = answers.sublist(answers.length - 3);
  final limit = recallMs[band] ?? 5000;
  return last.every((a) => a.clean && (screenReader || a.ms <= limit)) &&
      {for (final a in last) a.day}.length >= 2;
}

/// The facts a round may use: only secure ones (QST-21), in random order.
List<String> roundFacts(
  Map<String, List<FactAnswer>> history,
  String band,
  math.Random random, {
  bool screenReader = false,
}) => [
  for (final e in history.entries)
    if (factSecure(e.value, band, screenReader: screenReader)) e.key,
]..shuffle(random);

/// A round's score: facts right first try. Wrong answers never subtract.
int roundScore(Iterable<bool> rightFirstTry) =>
    rightFirstTry.where((r) => r).length;

/// The child beat their last round: more right first try in a round of
/// the same fixed length.
bool beatLast(int score, int? last) => last == null || score > last;
