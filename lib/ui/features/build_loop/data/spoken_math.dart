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
/// child in [band]: "45 minus 18 equals what?", "7 plus what number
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

/// The symbols in any line the voice reads (a worked step, a coach line)
/// said in words for [band], the rest left as it is: "3 + 1 = 4. The wall
/// is 4 m." is "3 plus 1 equals 4. The wall is 4 m.".
String spokenSymbols(String text, String band) {
  final take = band == 'A' || band == 'B'
      ? SpokenWords.takeAway
      : SpokenWords.minus;
  return text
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
