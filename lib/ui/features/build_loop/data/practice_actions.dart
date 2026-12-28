import 'dart:math' as math;

import 'town_content.dart';
import 'town_mistakes.dart';

// QST-28: two of 6.8.1's new actions on the town's finished model, for
// bands C–D once a kind of question is secure. Both are practice: they
// build no piece, earn no material, are never "solved alone" and don't
// count toward moving up. Key-drafted, for Julia's check.

String _the(String s) => RegExp(r'^(all|both|the) ').hasMatch(s) ? s : 'the $s';

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// "True or false?": a sentence about the finished model, true half the
/// time; a false one says a mistake's value (6.6.1). After "False", the
/// child taps the part of the model it gets wrong: [wrongPart].
class TrueOrFalse {
  const TrueOrFalse(this.sentence, this.isTrue, this.wrongPart, this.parts);
  final String sentence;
  final bool isTrue;

  /// The bar the sentence is about (the problem's unknown).
  final String wrongPart;

  /// The bars to tap among.
  final List<String> parts;
}

TrueOrFalse? trueOrFalse(Problem e, ProblemModel d, math.Random random) {
  final wrong = [
    for (final m in mistakesFor(e))
      if (m.value != e.answer && m.value > 0) m.value,
  ];
  // the bars, not the difference's "more" or "less"
  final parts = {
    for (final k in d.plate(e.answer).keys)
      if (!k.cls.startsWith('d')) k.label,
  }.where((l) => l.isNotEmpty).toList();
  if (wrong.isEmpty || parts.length < 2 || !parts.contains(d.unknown)) {
    return null;
  }
  final isTrue = random.nextBool();
  final v = isTrue ? e.answer : wrong[random.nextInt(wrong.length)];
  return TrueOrFalse(
    '${d.frame.$1} $v ${d.frame.$2} True or false?',
    isTrue,
    d.unknown,
    parts..shuffle(random),
  );
}

/// "Which question fits this bar?": the problem's own question is right;
/// the wrong ones come from the mistake list's kinds: asking for both
/// together, and asking about the other amount. Null when three distinct
/// questions can't be made.
List<({String text, bool fits})>? whichQuestion(
  Problem e,
  ProblemModel d,
  math.Random random,
) {
  final sentences = RegExp(
    r'[^.?!]+[.?!]',
  ).allMatches(e.text).map((m) => m[0]!.trim()).toList();
  if (sentences.isEmpty || !sentences.last.endsWith('?')) return null;
  final right = sentences.last;
  final word = e.counts
      ? 'many ${e.unit}'
      : d.frame.$2.contains('long')
      ? 'long'
      : 'tall';
  final known = [
    for (final k in d.plate(e.answer).keys)
      if (k.label.isNotEmpty && k.label != d.unknown && !k.cls.startsWith('d'))
        k.label,
  ];
  final wrong = <String>{
    e.counts ? 'How $word are there in all?' : 'How $word are they together?',
    for (final k in known)
      e.counts
          ? 'How $word ${isAre(k) == 'are' ? 'do' : 'does'} ${_the(k)} have?'
          : 'How $word ${isAre(k)} ${_the(k)}?',
  }..removeWhere((q) => q.toLowerCase() == right.toLowerCase());
  if (wrong.length < 2) return null;
  final options = [
    (text: right, fits: true),
    for (final q in wrong.take(2)) (text: _cap(q), fits: false),
  ];
  return options..shuffle(random);
}

/// The one relation word "What changed?" swaps (6.8.1), by the problem's
/// family: the bigger-unknown words become "shorter", and back by what the
/// story measures ("tall", "long", "high").
const _toSmaller = {
  'taller': 'shorter',
  'longer': 'shorter',
  'higher': 'lower',
  'more': 'fewer',
};
const _toBigger = {'tall': 'taller', 'long': 'longer', 'high': 'higher'};

/// "What changed?" (QST-28, 6.8.1): [e]'s pair, the same story and numbers
/// with one word changed, so the unknown flips between bigger (CMm) and
/// smaller (CMl). Null when [e] isn't such a comparison or the pair fails
/// the checks (whole and positive).
Problem? whatChangedOf(Problem e) {
  final b = e.def.band(e.band);
  final String family, template;
  if (e.family == 'CMm') {
    final m = RegExp(
      r'\{d\}( c?m)? (taller|longer|higher|more)\b',
    ).firstMatch(b.template);
    if (m == null) return null;
    family = 'CMl';
    template = b.template.replaceRange(
      m.start,
      m.end,
      '{d}${m[1] ?? ''} ${_toSmaller[m[2]]}',
    );
  } else if (e.family == 'CMl') {
    final m = RegExp(
      r'\{d\}( c?m)? (shorter|lower|fewer)\b',
    ).firstMatch(b.template);
    final measure = RegExp(r'\b(tall|long|high)\b').firstMatch(b.template);
    if (m == null || (measure == null && m[2] != 'fewer')) return null;
    family = 'CMm';
    template = b.template.replaceRange(
      m.start,
      m.end,
      '{d}${m[1] ?? ''} ${m[2] == 'fewer' ? 'more' : _toBigger[measure![1]]}',
    );
  } else {
    return null;
  }
  if (answerFor(family, e.slots) <= 0) return null;
  final def = PieceDef({
    'id': e.def.id,
    'build': e.def.build,
    'piece': e.def.piece,
    'piece_order': e.def.order,
    'family': family,
    'unit': e.def.unit,
    'bar_orientation': e.def.upright ? 'upright' : 'flat',
    'bars': e.def.bars,
    'decide_prompt': e.def.decidePrompt,
    'real_size_m': e.def.realSize,
    'bands': {
      e.band: {
        'template': template,
        'first_play': e.slots,
        'sets': [e.slots],
        'bars': b.bars,
        'family': family,
        'unit': b.unit,
        'counts': b.counts,
      },
    },
  });
  return Problem(def, e.band, e.slots);
}
