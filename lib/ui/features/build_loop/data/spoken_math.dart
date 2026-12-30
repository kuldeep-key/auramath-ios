// QST-32: how a number sentence, a blank and the unknown are said, by the
// voice and by a screen reader (6.5.4; Ashutosh, Dec 8; J12; Julia may
// change the words at her check). Never a symbol's name: no "minus sign",
// "dash", "question mark", "underscore" or "box".

/// The words, as content values (6.5.4's table).
class SpokenWords {
  const SpokenWords._();
  static const plus = 'plus';
  static const takeAway = 'take away'; // bands A–B
  static const minus = 'minus'; // bands C–D
  static const equals = 'equals';
  static const blank = 'what number';
  static const endQuestion = 'what';
  static const unknown = 'the unknown';
}

final _blank = RegExp(r'_{2,}|□');

/// [sentence] (e.g. "45 − 18 = ?", "7 + ___ = 10") as it is said for a
/// child in [band]: "What is 45 minus 18?", "7 plus what number
/// equals 10?". Two blanks in a bond ("___ + ___ = 10") are Julia's
/// "Which two numbers make 10?". Numbers stay as numbers for the voice to
/// read; any other text is left as it is.
String spokenMath(String sentence, String band) {
  final s = sentence.trim();
  final blanks = _blank.allMatches(s).length;
  final bond = RegExp(r'^(?:_{2,}|□)\s*\+\s*(?:_{2,}|□)\s*=\s*(\d[\d\s]*)$');
  final m = bond.firstMatch(s);
  if (blanks == 2 && m != null) {
    return 'Which two numbers make ${m[1]!.trim()}?';
  }
  final take = band == 'A' || band == 'B'
      ? SpokenWords.takeAway
      : SpokenWords.minus;
  // the answer asked for at the end is a question: "What is 7 plus 2?",
  // never "7 plus 2 equals what?" (Julia, 30 Dec)
  final ask = _askAtEnd.firstMatch(s);
  if (ask != null) return 'What is ${_words(ask[1]!, take)}?';
  var asked = false;
  final out = <String>[];
  for (final t in s.split(RegExp(r'\s+'))) {
    if (t == '+') {
      out.add(SpokenWords.plus);
    } else if (t == '−' || t == '-') {
      out.add(take);
    } else if (t == '=') {
      out.add(SpokenWords.equals);
    } else if (_blank.hasMatch(t) && _blank.stringMatch(t) == t) {
      out.add(SpokenWords.blank);
      asked = true;
    } else if (t == '?') {
      out.add(SpokenWords.endQuestion);
      asked = true;
    } else {
      out.add(t);
    }
  }
  final said = out.join(' ');
  return asked ? '$said?' : said;
}

/// A sum that asks for its answer at the end: "7 + 2 = ?", "9 − 4 = ___".
final _askAtEnd = RegExp(
  r'^(\d[\d,]*(?:\s+[+−-]\s+\d[\d,]*)+)\s*=\s*(?:\?|_{2,}|□)$',
);

/// "7 + 2" in words for a sum: "7 plus 2".
String _words(String sum, String take) => sum
    .split(RegExp(r'\s+'))
    .map(
      (t) => switch (t) {
        '+' => SpokenWords.plus,
        '−' || '-' => take,
        _ => t,
      },
    )
    .join(' ');

/// The symbols in any line the voice reads (a worked step, a coach line)
/// said in words for [band], the rest left as it is: "3 + 1 = 4. The wall
/// is 4 m." is "3 plus 1 equals 4. The wall is 4 m.".
String spokenSymbols(String text, String band) {
  final take = band == 'A' || band == 'B'
      ? SpokenWords.takeAway
      : SpokenWords.minus;
  return text
      // a sum asking for its answer: "What is 9 take away 4?" (Julia)
      .replaceAllMapped(
        RegExp(
          r'(?<=\s|^)(\d[\d,]*(?:\s+[+−]\s+\d[\d,]*)+)\s+=\s+(?:\?|_{2,}|□)'
          r'(?=\s|$|[.,!?])\??',
        ),
        (m) => 'What is ${_words(m[1]!, take)}?',
      )
      .replaceAllMapped(
        RegExp(r'(?<=\s|^)(\+|−|=|_{2,}|□)(?=\s|$|[.,!?])'),
        (m) => switch (m[1]) {
          '+' => SpokenWords.plus,
          '−' => take,
          '=' => SpokenWords.equals,
          _ => SpokenWords.blank,
        },
      )
      .replaceAllMapped(
        RegExp(r'(?<=\s)\?(?=\s|$)'),
        (_) => '${SpokenWords.endQuestion}?',
      );
}
