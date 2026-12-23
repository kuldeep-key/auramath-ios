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
  final word = d.frame.$2.contains('long') ? 'long' : 'tall';
  final known = [
    for (final k in d.plate(e.answer).keys)
      if (k.label.isNotEmpty && k.label != d.unknown && !k.cls.startsWith('d'))
        k.label,
  ];
  final wrong = <String>{
    'How $word are they together?',
    for (final k in known) 'How $word ${isAre(k)} ${_the(k)}?',
  }..removeWhere((q) => q.toLowerCase() == right.toLowerCase());
  if (wrong.length < 2) return null;
  final options = [
    (text: right, fits: true),
    for (final q in wrong.take(2)) (text: _cap(q), fits: false),
  ];
  return options..shuffle(random);
}
