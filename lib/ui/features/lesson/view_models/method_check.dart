// QST-12 — "Which sum did you do?" (the method check after a right
// "I know it"; §6.7.2, BT23). Pure logic only: the cards to show and
// whether a chosen sum fits. The sheet, the know-it flow hook and the
// cross-problem consequence are wired separately (see the injection point
// in LessonViewModel: QST-12).
//
// Authority: the forms that fit come from the engine's sentenceForms /
// sentenceRight, so "every sum the model supports counts" (§6.3.1) is the
// engine's own rule, not a copy. The card COUNT by band and the pick of a
// non-fitting distractor are KEY-DRAFT (Ashutosh Dec 8, J3), to be
// confirmed with Julia's check pack.
import 'package:auramath_engine/auramath_engine.dart';

/// One card on the method check: a number sentence [form] (engine grammar,
/// e.g. `D+box=A`) rendered for a problem as [text] (e.g. "107 + □ = 186"),
/// and whether it [fits] the problem's model.
class SumCard {
  const SumCard({required this.form, required this.text, required this.fits});

  final String form;
  final String text;
  final bool fits;
}

/// The method check's outcome, logged as `method_checked`:
/// [solvedAlone] when the chosen sum fits, [withoutMethod] when it does
/// not (the next problem of that structure then starts with the drawing —
/// a serving consequence, QST-01).
enum MethodOutcome { solvedAlone, withoutMethod }

MethodOutcome outcomeFor({required bool fits}) =>
    fits ? MethodOutcome.solvedAlone : MethodOutcome.withoutMethod;

String outcomeName(MethodOutcome o) => switch (o) {
  MethodOutcome.solvedAlone => 'solved_alone',
  MethodOutcome.withoutMethod => 'without_method',
};

/// How many sum cards the band shows: two in bands A–B, three in C–D
/// (§6.7.2). Band is taken from the child's age per QST-25 (6→A, 7→B,
/// 8→C, 9+→D); null age falls back to the smaller set.
int cardCountForAge(int? age) => (age ?? 0) >= 8 ? 3 : 2;

/// Renders an engine sentence [form] (symbols A, D, box; no spaces, e.g.
/// `D+box=A`) for [p]: A→the bigger amount, D→the difference, box→□.
String sentenceText(ComparisonProblem p, String form) {
  final buf = StringBuffer();
  for (var i = 0; i < form.length; i++) {
    final c = form[i];
    if (c == 'A') {
      buf.write('${p.aValue}');
    } else if (c == 'D') {
      buf.write('${p.diff}');
    } else if (form.startsWith('box', i)) {
      buf.write('□');
      i += 2;
    } else if (c == '+' || c == '-' || c == '=') {
      buf.write(' $c ');
    } else {
      buf.write(c);
    }
  }
  return buf.toString();
}

/// The cards for [p]'s method check, for a child of [age]: the band's
/// count, made of fitting forms plus one non-fitting distractor so the
/// check can tell method from a lucky number (§6.7.2). Deterministic
/// order; the sheet may shuffle with its own seed. Returns fewer cards
/// only if the pack offers too few forms.
List<SumCard> sumCards(Pack pack, ComparisonProblem p, {int? age}) {
  final want = cardCountForAge(age);
  final relation = p.big == BigSide.a ? 'taller' : 'shorter';
  final forms = sentenceForms(pack);
  final fitting = [for (final (f, rels) in forms) if (rels.contains(relation)) f];
  final other = [for (final (f, rels) in forms) if (!rels.contains(relation)) f];
  final cards = <SumCard>[
    // one non-fitting distractor first (a form for the other relation), so
    // there is always a "doesn't fit" card to pick (acceptance QST-12).
    if (other.isNotEmpty)
      SumCard(form: other.first, text: sentenceText(p, other.first), fits: false),
    for (final f in fitting.take(want - (other.isNotEmpty ? 1 : 0)))
      SumCard(form: f, text: sentenceText(p, f), fits: true),
  ];
  return cards;
}

/// Whether a chosen [form] fits [p] — the engine's own rule.
bool cardFits(Pack pack, ComparisonProblem p, String form) =>
    sentenceRight(pack, p, form);
