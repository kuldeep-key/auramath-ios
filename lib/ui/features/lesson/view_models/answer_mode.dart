// QST-11 — how the app asks for an answer (§6.7.1). Bands A–B get cards
// (3 in A, 4 in B), each wrong card the value of a mistake on the
// problem's list; bands C–D get our number pad. Pure logic only.
//
// Two injection points this skeleton leaves open, not faked:
//  - The wrong-card VALUES are the problem's mistake list (QST-15/QST-16),
//    which is Julia's content and not available yet. [assembleCards] takes
//    the mistakes as an argument; the serving path must supply them.
//  - "The biggest possible answer at the level" (for the pad's digit cap)
//    is level metadata the server will carry; [padMaxDigits] takes it as
//    an argument.
// Move-up ("5 right first tries in a row in bands A–B") is the server's
// move-up gate, not decided here.
//
// Band comes from the child's age per QST-25 (6→A, 7→B, 8→C, 9+→D).

/// Cards (bands A–B) or the number pad (bands C–D).
enum AnswerMode { cards, pad }

/// The answer mode for a child of [age]: cards up to band B (age 7),
/// the pad from band C (age 8). Null age falls back to cards (the
/// youngest, safest surface).
AnswerMode answerModeForAge(int? age) =>
    (age ?? 0) >= 8 ? AnswerMode.pad : AnswerMode.cards;

/// How many cards the band shows: three in band A (age 6 and below), four
/// in band B (age 7). Only meaningful when [answerModeForAge] is cards.
int cardCountForAge(int? age) => (age ?? 0) >= 7 ? 4 : 3;

/// Minimum tap target for a card, measured on the device (QST-11: band B
/// at least 2 × 2 cm; A11Y-04). Centimetres.
const double cardMinCm = 2.0;

/// Minimum key size for the number pad, measured on the device (QST-11:
/// at least 1.5 × 1.5 cm). Centimetres.
const double padKeyMinCm = 1.5;

/// The pad takes at most one more digit than the biggest possible answer
/// at the level (QST-11). [biggestAnswerAtLevel] is served level metadata
/// (injection point); a non-positive value falls back to a single digit's
/// worth plus one.
int padMaxDigits(int biggestAnswerAtLevel) =>
    (biggestAnswerAtLevel <= 0 ? 1 : biggestAnswerAtLevel.toString().length) +
    1;

/// The cards for an answer: the real [answer] plus the problem's
/// [mistakes] (QST-15/QST-16 content; each a known wrong value), de-duped
/// and trimmed to the band's count. The caller shuffles for display
/// ("random order", §6.7.1). Returns the answer alone when no mistakes are
/// supplied yet (the content injection point is empty).
List<int> assembleCards({
  required int answer,
  required List<int> mistakes,
  int? age,
}) {
  final want = cardCountForAge(age);
  final cards = <int>[answer];
  for (final m in mistakes) {
    if (cards.length >= want) break;
    if (!cards.contains(m)) cards.add(m);
  }
  return cards;
}
