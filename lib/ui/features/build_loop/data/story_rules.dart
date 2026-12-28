// QST-14: the story wording rules in 6.5.1 (and 6.5.2's units by band)
// that can be checked in code. Each broken rule is returned in words; an
// empty list is a story that passes. The approved-names list and the age
// word list's tiers are checked by the content evals on the server
// (content_eval), not here.

/// Brand, product, game and character names a story must never use.
const bannedNames = [
  'lego',
  'minecraft',
  'roblox',
  'pokemon',
  'pokémon',
  'barbie',
  'disney',
  'fortnite',
  'mario',
  'sonic',
  'elsa',
  'peppa',
  'paw patrol',
  'spiderman',
  'spider-man',
  'batman',
  'hot wheels',
  'nerf',
  'playstation',
  'xbox',
  'nintendo',
  'ikea',
  'coca-cola',
  'mcdonald',
];

/// The carrying word is "renaming" everywhere (J1, B16).
const otherCarryingWords = [
  'carry',
  'carrying',
  'carried',
  'borrow',
  'borrowing',
  'regroup',
  'regrouping',
  'trade',
  'trading',
];

/// Units each band's stories may use. 6.5.2, changed by D-2026-12-24-07:
/// 1st grade counts blocks (no m), and no grade uses centimetres; the town
/// builds in metres from 2nd grade. C adds g and $; D adds kg.
const unitsByBand = {
  'A': <String>{},
  'B': {'m'},
  'C': {'m', 'g', r'$'},
  'D': {'m', 'g', r'$', 'kg'},
};

const _bodies = [
  'boy',
  'girl',
  'man',
  'woman',
  'child',
  'kid',
  'baby',
  'mom',
  'dad',
  'friend',
  'cat',
  'dog',
  'rabbit',
  'duck',
  'pig',
  'cow',
  'sheep',
  'horse',
  'goat',
  'hen',
  'chicken',
  'fox',
  'bear',
  'elephant',
  'giraffe',
  'puppy',
  'kitten',
  'lamb',
  'bird',
];

final _units = RegExp(r'\b\d+\s*(cm|kg|g|m)\b|\$\s*\d+');

List<String> _sentences(String text) => RegExp(
  r'[^.?!]+[.?!]',
).allMatches(text).map((m) => m[0]!.trim()).where((s) => s.isNotEmpty).toList();

/// What [text], a story served in [band], breaks of 6.5.1 and 6.5.2.
List<String> storyProblems(String text, String band) {
  final out = <String>[];
  final low = text.toLowerCase();
  final sentences = _sentences(text);
  if (sentences.isEmpty || !sentences.last.endsWith('?')) {
    out.add('the question is not the last sentence');
  }
  for (final s in sentences.take(sentences.length - 1)) {
    if (s.endsWith('?')) out.add('a question before the last sentence');
    if (RegExp(r'\d+').allMatches(s).length > 1) {
      out.add('more than one fact in "$s"');
    }
  }
  if (RegExp(
    // a word, not its start: "how many more" asks about the object
    r'how many\s+(cm|m|g|kg|centimet\w*|met(er|re)s?|grams?|kilograms?|dollars?)\b',
  ).hasMatch(low)) {
    out.add('asks about the unit, not the object');
  }
  for (final b in bannedNames) {
    if (RegExp('\\b${RegExp.escape(b)}\\b').hasMatch(low)) {
      out.add('a brand or character name: $b');
    }
  }
  for (final w in otherCarryingWords) {
    if (RegExp('\\b$w\\b').hasMatch(low)) {
      out.add('"$w" for carrying (the word is "renaming")');
    }
  }
  final allowed = unitsByBand[band] ?? const <String>{};
  for (final m in _units.allMatches(text)) {
    final unit = m[1] ?? r'$';
    if (!allowed.contains(unit)) out.add('unit $unit in band $band');
  }
  if (RegExp(r'\b\d+\s*(g|kg)\b').hasMatch(text) ||
      RegExp(r'\b(weigh|weighs|heavier|lighter)\b').hasMatch(low)) {
    for (final b in _bodies) {
      if (RegExp('\\b${b}s?\\b').hasMatch(low)) {
        out.add('a weight beside a person or animal ($b)');
        break;
      }
    }
  }
  return out;
}

/// The rules a story must pass to be served (QST-22's checks at serving,
/// 8.2). Units by band and one fact per sentence aren't among them yet:
/// the town's own stories don't meet them (see the 23 Dec report).
const servingRules = [
  'the question is not the last sentence',
  'a question before the last sentence',
  'asks about the unit, not the object',
  'a brand or character name',
  'for carrying',
  'a weight beside',
];

/// Whether [text] may be served in [band].
bool servable(String text, String band) =>
    !storyProblems(text, band).any((p) => servingRules.any(p.contains));
